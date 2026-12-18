# RetroFPS architecture

Describes the codebase as of December 2026 (Godot 4.7.2). Update this file when the architecture changes.

## Overview

| System | Location | Pattern |
|---|---|---|
| Global events | `Globals/SignalHub.gd` (autoload) | Event bus |
| Effect pooling | `Globals/ObjectPool.gd` (autoload) + `Classes/ScenePool.gd` | Object pool, duck-typed contract |
| Enemy AI | `Scenes/Enemies/` + `Scenes/Enemies/FSM/` | Node-based finite state machine |
| Weapons | `Scenes/Weapons/` | Strategy pattern (`FireBehaviour` resources) |
| Damage | `Scenes/Utils/HitBox/` | Component (`HitBox` Area3D) |
| Shared helpers | `Classes/GameUtils.gd` | Static utilities and shared enums |
| Sprite frames | `Classes/SpriteSheetFramesBuilder.gd` + `Classes/Editor/BuildSpriteFrames.gd` | Editor tool: sheets → `SpriteFrames` |
| Doom-format sprites | `Classes/DoomSpritePacker.gd` + `Classes/Editor/PackDoomSprites.gd` | Editor tool: separate Doom frames (Freedoom) → sheets for the builder |

Sprite sizes, density classes, anchoring and directional views are specified in `Docs/VisualStyle.md`. Third-party
art (the Freedoom sprites in `Assets/freedoom/`) and its licence are recorded in `Docs/ThirdPartyAssets.md`.

Autoload order (`project.godot`): `SignalHub`, then `ObjectPool`.

## SignalHub: global event bus

`SignalHub` is an autoload that holds only signals, plus one `emit_on_<name>()` wrapper per signal.

- **Emitters** call the wrapper, e.g. `SignalHub.emit_on_ammo_updated(weapon_type, ammo)`. Don't call
  `SignalHub.on_x.emit()` directly.
- **Listeners** connect in `_enter_tree()` or `_ready()`, e.g. `SignalHub.on_ammo_updated.connect(on_ammo_updated)`.
- Signal names follow the form `on_<event>`, and wrappers follow `emit_on_<event>`.

| Signal | Emitted by | Listened to by |
|---|---|---|
| `on_ammo_updated(wt, amount)` | `WeaponBase` | `UiAmmoStatus` |
| `on_play_sound(key: GameUtils.SoundType)` | `AmmoBox`, `WeaponBox`, `Player` | `PoolContainer` (plays it) |
| `on_play_music(key)` | (none yet) | (none yet) |
| `on_player_health_changed(health)` | `Player` | `UiPlayerHealth`, `HealthPickUpBase` |
| `on_player_health_bonus(amount)` | `HealthPickUpBase` | `Player` |
| `on_player_shot(dmg, accuracy)` | `EnemyBase.shoot_at_player()` | `Player` (rolls `accuracy`, then damages its HitBox) |
| `on_hitscan_hit` | `HitscanFire` | `PlayerUi` (hit-marker particles) |
| `on_rune_collected` | `KeyBase` | `LevelEnd` (unlocks the exit) |

**Adding an event:** declare `signal on_<event>(typed args)` and add a matching `emit_on_<event>()` wrapper in
`SignalHub.gd`. Use SignalHub for events that cross scene boundaries. Within a single scene, use ordinary node
signals (e.g. `HitBox.hit` and `HitBox.died`).

## ObjectPool and ScenePool: reusable effects

- `GameUtils.PoolObjectNames` enumerates pooled scenes (`None`, `GrenadeExplosion`, `RocketImpact`,
  `RocketImpactSprite`). `RocketImpactSprite` (`Scenes/Vfx/RocketImpactSprite.tscn`, an `AnimatedSprite3D`) is the
  sprite version of `RocketImpact`, kept alongside it while the 2.5D visuals are trialled (see `VisualStyle.md`).
- `ObjectPool` (autoload) preloads each pooled scene and holds a `Dictionary[GameUtils.PoolObjectNames, ScenePool]`.
- `PoolContainer` (a `Node3D` instanced in each level) calls `ObjectPool.init_pools(self)` one frame after `_ready`.
  The pooled instances become its children. It also plays SignalHub sounds.
- Callers request an effect with `ObjectPool.activate(GameUtils.PoolObjectNames.X, position)`. `ProjectileBase`
  and `ThrowableBase` do this via their `impact_pool_object` export, guarded by `GameUtils.ValidPoolObject()`.
- `ScenePool` pre-instantiates N copies and activates the first idle one. If none is idle, it grows the pool.

**Pooled-scene contract (duck-typed, checked with `has_method`):**
- `pool_is_ready() -> bool`: true when the instance is idle.
- `pool_activate(p_pos: Vector3) -> void`: show, position, restart effects, and mark the instance busy.
- The instance hides itself and marks itself idle when its particles or sound finish. See `GrenadeExplosion.gd` and
  `RocketImpact.gd`.

**Adding a pooled effect:** implement the contract, add a value to `PoolObjectNames`, preload the scene in
`ObjectPool.gd`, and register it in `init_pools()` with an initial size.

Always add new values at the **end** of `PoolObjectNames`. Scenes store the export `impact_pool_object` as a number
(for example `ProjectileRocket.tscn` stores `2`), so inserting or reordering values silently changes which effect
those scenes request.

## Enemy state machine

```
EnemyBase.tscn (CharacterBody3D, EnemyBase.gd)
├── NodeStateMachine        ← drives the states; EnemyBase._physics_process calls state_machine.update(delta)
│   ├── EnemyStateNodeIdle
│   ├── EnemyStateNodeWalking
│   ├── EnemyStateNodeHurt
│   ├── EnemyStateNodeDeath
│   └── EnemyStateNodeShoot / Melee / Throw   (subclasses of EnemyStateNodeAttackBase)
├── EnemyVisual (EnemyVisualAnimationTree)  ← the only node that controls the AnimationTree; states call it
├── AnimationTree           ← unchanged; driven by EnemyVisual ("Idle", "Walking", "Attack" → Melee/Shoot/Throw, …)
├── NavAgent, PlayerDetect (RayCast3D), HitBox, PlayerRef, GruntTimer, SoundEffects, ThrowPoint, …
```

- Concrete enemies (`Grunt`, `Knight`, `Mutant`, `Zombie`) are **inherited scenes** of `EnemyBase.tscn`. They
  differ in exports (speed, damage, sounds, `fire_behaviour`) and in which attack states they include.
- `GruntSprite` (V4, directional since V5) is a sprite version of `Grunt`. It inherits `EnemyBase.tscn`, not
  `Grunt.tscn`, so it doesn't carry the 3D model. It copies Grunt's exports and Shoot state, and sets the base
  `AnimationTree` to inactive. The base `EnemyVisual` node is still there but unused, because inherited scenes can't
  delete parent nodes.
  - It shows the original 5-view placeholder art in `Assets/Sprites/Enemies/TestDummy/`, through
    `Scenes/Enemies/GruntSpriteFrames.tres`, which the builder tool generates.
  - Its HitBox `start_health` is 100, while `Grunt` uses 18.
- `FreedoomZombie` is the second sprite enemy, built the same way as `GruntSprite`: it inherits `EnemyBase.tscn`,
  copies Grunt's exports, sounds and Shoot state, and sets the `AnimationTree` to inactive.
  - It shows Freedoom's POSS sprites through `Scenes/Enemies/FreedoomZombieFrames.tres`. That file is made from
    sheets packed by `DoomSpritePacker`.
  - It has 8 drawn views (`view_count = 8`), uses `pixel_size` 0.03125 (a listed exception in `VisualStyle.md`), and
    has a HitBox `start_health` of 18.
  - No script was changed to add it.
- `NodeStateMachine` registers every child `EnemyStateNode` by node name, injects itself through `set_machine()`,
  and enters `initial_state_path` deferred. It forwards `enemy_hit`, `enemy_died` and
  `animation_visual.animation_finished` to the current state. Entering the death state locks the machine.
- **Visual adapter** (`Scenes/Enemies/Visual/`): `EnemyBase.animation_visual` is an `EnemyVisual`.
  - States request animations by name, with `animation_visual.play(&"Walking")`, and never touch the AnimationTree.
  - `EnemyBase._ready()` applies its `*_speed_scale` exports through `set_speed_scale()`.
  - Contract (`EnemyVisual.gd`): `play(anim, restart_if_current = false)`, `set_speed_scale(anim, speed_scale)`,
    `signal animation_finished(anim_name)` and `current_animation`.
  - `EnemyVisualAnimationTree` is the 3D implementation, used by every 3D enemy through `EnemyBase.tscn`:
    - `Melee`, `Shoot` and `Throw` travel to `"Attack"`, then to the attack inside it;
    - `restart_if_current` calls `start()` instead of `travel()` when that attack is already current (Melee uses this
      so back-to-back swings replay);
    - every other name travels on the root state machine;
    - unknown names and parameters cause a `push_warning`.
  - `EnemyVisualSprite` is the sprite implementation (roadmap V4, directional views in V5), used by `GruntSprite`.
    States don't change.
    - It plays an `AnimatedSprite3D` (`sprite` export). `animation_names` maps the state names to the SpriteFrames
      names (`Walking` → `walk` and so on).
    - **Directional views (V5).** `view_count` is 1, 5 or 8 (default 1, a single view):
      - In `_process` it finds the camera's direction round the enemy (8 directions of 45°; the enemy faces `-Z`).
        Directions are named by the viewer's position: 0 Front, 1 Front/Left, 2 Left, 3 Back/Left, 4 Back,
        5 Back/Right, 6 Right, 7 Front/Right.
      - It plays `<anim>_<view>` when that animation exists, otherwise the plain `<anim>` (for example `death`).
      - With 5 views, directions 5–7 show views 3–1 with `flip_h`.
      - `flip_h`: with 1 view, it's left as set in the Inspector, as in V4. With 5 or 8 views, the adapter controls
        it: mirrored directions set it and every other view clears it, so an Inspector value is overwritten.
      - A view change keeps the frame and its progress. A finished one-shot animation isn't restarted, and a view
        change never emits `animation_finished`.
      - The mapping and art conventions are in `VisualStyle.md` (Directional sprites).
    - It emits `animation_finished` with the **state** name (for example `"Death"`) when a non-looping animation
      ends.
    - Speed scales multiply the sprite's frame rate for that animation.
    - If an animation is missing or has no frames, it warns, pauses the sprite on its current frame, and reports
      the animation as finished on the next frame, so states such as Hurt and Death don't hang.
    - The sprite must be a **direct child** of the enemy and set as `visuals`. That way it survives `disable_all()`
      and stays on its last death frame as the corpse.
- **State API** (`EnemyStateNode`): `enter_state()`, `update_state(delta)`, `exit_state()`,
  `on_enemy_hit(accumulated_damage)` and `animation_finished(anim_name)`. A state has `_sm`, `_enemy` and
  `_elapsed_time`.
- **Transitions** are `@export var to_x: NodePath` on each state, configured in the scene, and taken with
  `transition_to_path(to_x)`. States never hard-code sibling names.
- `EnemyStateNodeAttackBase` is a template method: it plays the attack animation through
  `_enter_attack_animation()`, calls `_do_action()` once after `debounce` seconds, and returns to `to_walk` when the
  animation finishes.
- `EnemyBase` owns the capabilities the states call (`player_detected()`, `can_melee()`, `set_target_to_player()`,
  `shoot_at_player()`, `throw_at_player()`, the sound helpers and `disable_all()`). States decide **when**, and
  EnemyBase decides **how**.

**Adding a state:** subclass `EnemyStateNode` (or `EnemyStateNodeAttackBase` for attacks), give it `class_name`,
add exported NodePaths for its exits, then add the node under `NodeStateMachine` in the enemy scene and wire the
paths in the editor.

## Weapons: strategy pattern

- `WeaponBase` (Node3D scene) handles the shared behaviour: ammo, fire-rate limiting, swap animation, sounds,
  muzzle flash and the ammo signals. It doesn't know **how** a shot works.
- `@export var fire_behaviour: FireBehaviour` holds the strategy. It's a `Resource` subclass, stored as a
  sub-resource in each weapon scene:
  - `HitscanFire` raycasts from the muzzle and damages a `HitBox`.
  - `ProjectileFire` instantiates a `ProjectileBase` scene (nail, rocket) and adds it to the current scene.
  - `ThrowableFire` instantiates a `ThrowableBase` (a grenade, which is a RigidBody3D).
- `FireBehaviour.fire(parent: Node3D, muzzle_transform: Transform3D)` is the only entry point. Enemies reuse the
  same resources: `EnemyBase.fire_behaviour` with `ThrowableFire` powers the Throw state.
- `WeaponBase.WeaponType` (`Grenade`, `Pistol`, `RocketLauncher`, `NailGun`) is shared by `Player`, `AmmoBox`,
  `WeaponBox` and `UiAmmoStatus`.
- Concrete weapons (`Pistol`, `NailGun`, `RocketLauncher`, `GrenadeLauncher`) are inherited scenes of
  `WeaponBase.tscn`. The player holds all four under `Camera/GunHolder` and unlocks them by `WeaponType`.

**Adding a fire mode:** subclass `FireBehaviour` with `class_name` and override `fire()`. Don't add
weapon-specific branches to `WeaponBase`.

## Damage, player and pickups

- `HitBox` (`@tool` Area3D component) holds health, emits `hit(damage_taken)` and `died`, and exposes
  `take_hit()`, `give_bonus()`, `get_health()` and `is_full_health()`. Anything damageable gets a HitBox child.
- `Player` (CharacterBody3D, group `"Player"`) handles movement, mouse look, weapon inventory and sounds.
- `PlayerRef` is a helper node that finds the player through the group and exposes its position. Enemies use it.
- Pickups are `Area3D` scenes that check `body is Player`: `AmmoBox`, `WeaponBox`, `HealthPickUpBase` (with
  medium and large inherited scenes, and their sprite versions `MediumHealthPickupSprite` and
  `LargeHealthPickupSprite`, the Freedoom medikit) and `KeyBase` (the rune).
- `GameUtils` holds shared enums (`SoundType`, `MusicType`, `PoolObjectNames`) and static helpers
  (`toggle_area3d`, `vanish_rigidbody`, `randomize_timer`).

## Design principles to preserve

1. Cross-scene communication goes through **SignalHub**. Don't add direct references between unrelated scenes.
2. **Composition over inheritance for behaviour**: use strategies (`FireBehaviour`) and components (`HitBox`,
   `PlayerRef`).
3. **Inherited scenes for variants**: new enemies, weapons and pickups extend a base scene rather than copying it.
4. **Data in exports and resources**: tune values in the inspector rather than with constants in code.
5. **Pool frequently spawned effects** through `ObjectPool`.
6. Each feature folder holds its scene and script together.

## Known issues (not yet fixed)

- `Classes/ScenePool.gd`: `push_error("No %s on $s", METHOD_IS_READY, ns.name)` is malformed (`$s` and argument
  passing), so the error text is wrong. `push_error` joins its arguments rather than formatting them; use
  `"No %s on %s" % [METHOD_IS_READY, _packed_scene.resource_path]`. The same applies to the `pool_activate` check.
- `ScenePool.add_new_scene()` leaks a node when a pooled scene fails the contract check: the new instance is neither
  added to the tree nor freed, and every later `activate_next_scene()` creates another. Free the instance before
  returning, or check the contract once when the pool is created.
- `ScenePool` can hold freed nodes after a level change. `ObjectPool` is an autoload and outlives the level's
  `PoolContainer`, so its pools keep references to the freed container and instances until `init_pools()` runs again
  (one frame after the new level's `_ready`). An effect requested in that gap, or in a level with no `PoolContainer`,
  would call methods on freed nodes. Nothing changes level yet, so this doesn't happen today. Fix with
  `is_instance_valid()` guards, and clear the pools when the container leaves the tree.
- `ScenePool.add_new_scene()` doesn't type the instantiated node. A pooled scene whose root isn't a `Node3D` fails
  with an unclear runtime error when it's added to the typed `Array[Node3D]`. Both current pooled scenes are fine.
- **The player health display misses the killing blow** (`Scenes/Player/Player.gd`, found while testing V3).
  `HitBox.take_hit()` emits only `died` on a fatal hit, not `hit`. `Player._on_hit_box_died()` doesn't emit
  `on_player_health_changed`, so `UiPlayerHealth` keeps showing the last health before death. It's most noticeable
  with melee, because one swing usually finishes the player.
  - Proposed fix: in `_on_hit_box_died()`, call
    `SignalHub.emit_on_player_health_changed(maxi(hit_box.get_health(), 0))`. The `maxi` stops the display showing
    a negative number.
  - Rejected: limiting health to 0 inside `HitBox`, because that would also change enemies.
- **Short death animations cut off the death sounds** (`EnemyBase.disable_all()`, found while reviewing V4).
  `disable_all()` runs when the death animation ends and frees every child except `visuals`, including
  `SoundEffects`. The Grunt's death sound (0.74 s) plus the body-fall sound (1.74 s) need about 2.5 s. 3D death
  animations are long enough; sprite ones may not be.
  - Current workaround: hold the last death frame longer. `GruntSprite`'s last death frame has `duration = 19`, set
    by `last_frame_duration` in `Assets/Sprites/Enemies/TestDummy/spriteframes.cfg`.
  - Proposed fix: skip `sound_effects` in `disable_all()` as well as `visuals`, so the sounds finish whatever the
    animation length.
- **An enemy is silently deleted if no player exists when it becomes ready** (`Scenes/Utils/PlayerRef/PlayerRef.gd`,
  found while building the V5 test scene). `PlayerRef._ready()` looks up the `"Player"` group and, if it's empty,
  calls `get_parent().queue_free()` without a warning. `Player` joins the group in `_enter_tree()`.
  - Scenes loaded in one go are safe, because every node enters the tree before any `_ready()` runs.
  - It fails when an enemy is added in its own `add_child()` before the player: a player spawned at runtime, or a
    test scene. `DirectionalSpriteTest.gd` works around it by adding the player first.
  - Proposed fix: warn instead of freeing silently, or look the player up again until one exists.
- `HitBox.give_bonus()`: `min(_current_health, _current_health, max_health)` repeats an argument. It's harmless,
  but untidy.
- Indentation is mixed: 14 scripts use spaces (`Scenes/Enemies/FSM/*`, `Weapons/Behaviours/*` and others), and the
  rest use tabs.
- Leftover debug code: `print()` calls in the enemy states and throwables, and a debug `Label` updated every physics
  frame in `EnemyBase`.
- **Sprite effects are cut by nearby walls** (`Scenes/Vfx/RocketImpactSprite.gd`, found while testing V2). The
  explosion sprite is centred on the impact point and, being hard-edged (`alpha_cut = Discard`), writes depth like
  solid geometry. On walls and corners, the part of the 3.7 m sprite behind the surface is hidden.
  - Proposed fix (on hold, pending a look at how the Build engine handles it): a "depth pull". While the effect is
    active, move the sprite `depth_pull` metres (about 2 m) towards the camera each frame, and scale `pixel_size` by
    the same ratio. Its screen position and size stay the same; only its depth changes.
  - Trade-off: objects within ~2 m in front of the impact are drawn behind the explosion.
  - Rejected: `no_depth_test`, because explosions would show through walls; a depth-bias shader, because it depends
    on unverified material behaviour for animated sprites; and a plain offset, because the effect visibly grows and
    moves.
  - The same will apply to `GrenadeExplosion` and other sprite effects when they're converted (V7). The fix should
    be reusable.
