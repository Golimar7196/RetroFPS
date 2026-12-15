# RetroFPS visual style (2.5D sprites)

Technical standards for world-space and first-person sprites. Started in roadmap step V1 (December 2026).

**Visual target.** RetroFPS follows the visual and technical principles of the Build-engine games Duke Nukem 3D,
Blood and Shadow Warrior, with Ion Fury as a modern Build-inspired reference. The aim is to reproduce the visual
character of Build games in Godot 4.7, not the exact limits of DOS hardware.

Every entry has a status:

- **Confirmed**: tested in game or approved as a standard. Follow it.
- **Provisional**: approved as a starting value but not yet confirmed by a playtest. Use it, but expect it to change.
- **Open**: not decided yet.

The V1 entries were confirmed by the V1 playtest on 15 Dec 2026 (`MediumHealthPickupSprite` in `Setup.tscn`). The
world scale, density classes, character proportions, textures, directional views, palette and HUD sections are the
Build-inspired specification approved on 15 Dec 2026.

## Terms

These are separate things. Don't confuse them.

| Term | Meaning |
|---|---|
| Source image size | The PNG's dimensions in pixels. |
| Canvas or frame size | The fixed cell size shared by every frame of one animation set (for example 120 × 158). |
| Physical size | The size in game, in Godot units (about metres): pixels × `pixel_size`. |
| Density | Texels per Godot unit: 1 ÷ `pixel_size`. Set by the sprite's density class. |
| `pixel_size` | The `Sprite3D` / `AnimatedSprite3D` property: Godot units per texel. |
| View count | How many directions an enemy is drawn from (1, 5 or 8). |

## Approach

**Provisional**

- The world stays 3D: TrenchBroom brushes built by func_godot.
- Characters, pickups, projectiles and effects are flat sprites in the 3D world.
- The first-person weapon will be a 2D layer (roadmap V6).
- Gameplay nodes stay as they are. Only the visual child nodes change: collision, `Area3D`, `HitBox`, scripts and
  signals are untouched.
- Sprite versions are separate scenes that inherit the **base** scene, alongside the original 3D versions. A 3D
  version is retired only after its sprite replacement is approved.
- Static sprites use `Sprite3D`. Animated ones use `AnimatedSprite3D` with `SpriteFrames` (from V2).

## World scale and density classes

**Confirmed (approved specification)**

### Verified unit chain

| Step | Value | Where it's set |
|---|---|---|
| func_godot scale | `inverse_scale_factor = 32` (the default). `fg_map_settings.tres` doesn't override it. | `addons/func_godot/src/map/func_godot_map_settings.gd:14-20` |
| Map units | 1 TrenchBroom unit = 1/32 Godot unit. | Brush points × `scale_factor`, `addons/func_godot/src/core/parser.gd:359` |
| Textures | At TrenchBroom texture scale 1, one texel spans one TrenchBroom unit. | `parser.gd:400-401`, `addons/func_godot/src/util/func_godot_util.gd:288-295` |
| World density | 32 texels per Godot unit. A 128 px texture spans 4 units. | Result of the above |
| Godot units | About 1 unit = 1 metre for character proportions. This is a convention; physics doesn't enforce it (the player uses a custom gravity of -30). | `Player.tscn`, `Player.gd` |

### Formula

**`pixel_size = repeat / 2048`**, which is 1/32 × repeat/64.

- In the Build engine, a sprite texel spans `repeat / 4` Build units in each direction. World textures default to 16
  Build units per texel, which is the same as repeat 64. So a sprite's density relative to the walls is `64 / repeat`.
- The formula applies those Duke Nukem 3D **sprite-to-wall density ratios** to RetroFPS's world density of 32 texels
  per unit.
- It does **not** reproduce Duke's character-to-world proportions (see Character proportions).

### Density classes

These are density classes, not canvas sizes. Choose the canvas to suit the object, then use its class's
`pixel_size`.

| Category | Build repeat | Godot `pixel_size` | Density (texels per unit) | Duke 3D precedent (`spawn()` in jfduke3d `src/game.c`) |
|---|---:|---:|---:|---|
| World | 64 | 0.03125 | 32 | Wall and floor default (16 Build units per texel) |
| Large enemy | 80 | 0.0390625 | 25.6 | BOSS1–BOSS4 |
| Effects | 48 | 0.0234375 | 42.7 | EXPLOSION2 |
| Characters | 40 | 0.01953125 | 51.2 | LIZTROOP, PIGCOP, OCTABRAIN, COMMANDER, LIZMAN, DRONE |
| Pickups | 32 | 0.015625 | 64 | FIRSTAID, ATOMICHEALTH, weapon pickups |
| Small details | 16 | 0.0078125 | 128 | AMMO, BLOOD |

- **Size in game** = pixels × `pixel_size`. For example, a 64 px pickup is 64 × 0.015625 = 1.0 unit.
- **Pixels needed** = intended size ÷ `pixel_size`. For example, a 0.5 m medkit at Pickup density is 32 px.
- **Rule:** each sprite uses its class's `pixel_size`. Don't change `pixel_size` to make an individual piece of art
  fit. Redraw the art instead. Any exception must be listed under Test artwork exceptions.

## Character proportions

**Confirmed (approved specification)**

- RetroFPS keeps its realistic Godot proportions. The player's eye height stays at about 1.7 m.
- Don't change the player's scale, camera, collision or gameplay to imitate Duke's smaller proportions. Duke's eye
  height (`PHEIGHT = 38<<8`, 608 Build units) is only about 1.2 m when Build walls are matched to ours.
- A human-sized enemy (about 1.8 m) is therefore about **90–92 px tall** at Character density (1.8 ÷ 0.01953125 ≈ 92).
  This value is derived from the density class. It's not a historical Build sprite size.
- Choose the canvas and frame dimensions for each character to suit its physical size, density class and
  animations (for example, room for an extended weapon or a death pose).

## World textures

**Confirmed (approved specification)**

- World textures are 32 texels per Godot unit, applied at scale 1 in TrenchBroom.
- Power-of-two dimensions are recommended (for example 32, 64, 128, 256). Choose the size for the surface it covers
  and the detail it needs. There's no single standard size.
- The existing 128 × 128 world textures (4 × 4 units) are valid.
- Import world textures with the same settings as sprites (see below).
- **Known issue** (to fix in a separate approved task; not fixed yet):
  - `trenchbroom/textures/128_brown_1.png.import` uses `compress/mode=2` (VRAM compressed, which is lossy);
  - `128_brown_2` and `128_brown_3` are lossless but have mipmaps off and `detect_3d/compress_to=1`, so they switch
    to VRAM compression when first used in 3D.

## Texture filtering and mipmaps

**Confirmed (V1):** crisp up close, no shimmer at a distance.

| Where | Setting |
|---|---|
| 3D sprites | `texture_filter = Nearest Mipmap` (value 2). This matches the func_godot world materials (`texture_filter = 2`). |
| 2D canvas (HUD, future weapon view) | Project default `rendering/textures/canvas_textures/default_texture_filter = Nearest`. Already set. |

**Import settings for 3D sprite images and world textures**, set in the Import dock, then Reimport. The world
textures don't all follow this yet (see the known issue under World textures).

| Setting | Value |
|---|---|
| Compress → Mode | **Lossless** |
| Mipmaps → Generate | **On** |
| Detect 3D → Compress To | **Disabled**. Otherwise Godot switches the texture to lossy VRAM compression the first time it's used in 3D, which blurs pixel art. |
| Fix Alpha Border | On (the default) |

## Billboard orientation

**Y-Billboard: Confirmed (V1).** The sprite stays upright when the player looks up or down. **Enabled: Provisional
(V2).**

| Mode | Use for | Behaviour |
|---|---|---|
| `billboard = Y-Billboard` (`BILLBOARD_FIXED_Y`, value 2) | Upright objects: pickups, enemies | Turns to face the camera around the vertical axis only, so it doesn't lean when the player looks up or down. |
| `billboard = Enabled` (value 1) | Explosions, particles, rolling objects (from V2) | Faces the camera fully. |

## Transparency

**Confirmed (V1) for solid sprites.** The blend mode for effects is still open.

- Solid sprites use `alpha_cut = Discard` (value 1).
- Pixels are either fully drawn or fully discarded, so sprites write depth and need no sorting.
- Art should use only fully opaque or fully transparent pixels. Partly transparent edges are cut at
  `alpha_scissor_threshold` (0.5).
- `HealthTest.png` has 0 partly transparent pixels.
- **Effects with hard pixels** (for example the V2 explosion, whose 14 frames have 0 partly transparent pixels) also
  use `alpha_cut = Discard`. **Provisional (V2).**
- **Effects with soft or glowing edges** need blended or additive transparency. That blend mode is still **Open**,
  to be decided when the first soft-edged effect is made. Build's translucency was a fixed blend at about 33% or 66%,
  so prefer those levels when it's decided.

## Animated sprites

**Provisional (V2)**

- Animated sprites use `AnimatedSprite3D` with a `SpriteFrames` resource.
- When only one scene uses the frames, the `SpriteFrames` is embedded in that scene, as in
  `RocketImpactSprite.tscn`. When several scenes share it, it's saved as its own `.tres` next to the main scene.
- Frames can come from separate PNGs (`<Name>01.png`, `<Name>02.png`…) or from one horizontal strip. In the editor,
  add strips with "Add frames from sprite sheet".
- Set the frame rate and looping per animation in the SpriteFrames panel.
  - One-shot animations (explosions, attacks, death) don't loop. Code listens for `animation_finished`.
  - Idle and walk animations loop.
- Pooled effects: `pool_activate()` calls `stop()` then `play()`, so a reused effect restarts from frame 0. The
  effect hides itself on `animation_finished`.
- The V2 explosion runs 14 frames at 20 fps (0.7 s, the same as the 3D `RocketImpact` particle lifetime). It's
  128 × 128 px test art shown at the World class `pixel_size` (4 m). It's a documented exception: see Test artwork
  exceptions.

## Directional sprites

**Confirmed direction (approved specification). Implemented in roadmap V5.**

| Views | Use for | How the 8 directions are covered |
|---|---|---|
| 1 | Suitable pickups and environmental objects; death sequences where appropriate | The same image from every angle |
| 5 (default for enemies) | Enemies with one axis of symmetry | 5 drawn views; the other 3 directions are mirrored copies |
| 8 | Enemies whose asymmetry makes mirroring unsuitable (for example a weapon held in one hand) | 8 drawn views, no mirroring |

- View order for 5 views: 0 front, 1 front-¾, 2 side, 3 back-¾, 4 back. Views 3, 2 and 1 are mirrored to fill the
  remaining directions.
- Precedent: the EDuke32 `action` command's view types 1, 5 ("8 angles constructed from 5 art tiles, three of which
  are mirrored") and 8. Which Duke 3D enemies use which view type hasn't been verified.
- Keep the frame size and foot alignment consistent within an animation set, across all views.
- Choose frame counts per character and animation. No historical frame counts are claimed as a Build standard.

## Anchoring

**Confirmed: pickups (V1) and enemies (V4).**

- A pickup sprite is **centred on the node origin** (`centered = true`), matching the original 3D pickups.
- The collision sphere is also centred, and pickups are placed floating at about 0.9 m, as in `Setup.tscn`.
- **Enemies: feet on the body origin** (confirmed by the V4 playtest).
  - Use one canvas size for every frame of an enemy.
  - Put the feet on the bottom pixel row of every frame.
  - Centre the body (not the whole image) horizontally.
  - Set `centered = true` and `offset.y` to half the canvas height in pixels. For example, `GruntSprite` uses
    `offset = (0, 79)` for a 158 px canvas.
  - Make the sprite a direct child of the enemy root and set it as `visuals`, so it stays as the corpse.

## Test artwork exceptions

The existing test artwork is kept unchanged as documented exceptions. It doesn't need to be resized or replaced.
Future production artwork follows the density classes.

| Art | Used in | Current `pixel_size` | Size in game now | At its density class |
|---|---|---|---|---|
| `trenchbroom/sprites/HealthTest.png` (51 × 38) | `MediumHealthPickupSprite.tscn` | 0.03125 | 1.59 × 1.19 m | Pickups: 0.80 × 0.59 m |
| `trenchbroom/sprites/Explosion01–14.png` (128 × 128) | `RocketImpactSprite.tscn` | 0.03125 | 4.0 m | Effects: 3.0 m |
| `trenchbroom/sprites/TestEnemy01–18.png` (120 × 158, figure about 156 px) | `GruntSprite.tscn` | 0.0115 | figure 1.8 m | Characters: figure about 3.05 m |

`GruntSprite`'s 0.0115 was chosen to fit the test art to 1.8 m. It's about 87 texels per unit (equivalent to
repeat 23.6), finer than any density class.

### GruntSprite animation (V4)

Frame 01 is idle, 01–08 walk, 09–11 shoot, 12 hurt and 13–18 death (18 is the corpse).

| Animation | Frames | Loop | fps |
|---|---|---|---|
| idle | 01 | yes | 1 |
| walk | 01–08 | yes | 8 |
| shoot | 09–11 | no | 8 |
| hurt | 12 | no | 3 |
| death | 13–18 (18 held ×21) | no | 10 |

**The death animation must outlast the death sounds.** When the death animation ends, `disable_all()` frees the
enemy's `SoundEffects` node. The death sound plus the body-fall sound last about 2.5 s for the Grunt, so frame 18
has `duration = 21` (2.1 s), which makes the animation about 2.6 s. Do the same for every sprite enemy until the
known issue in `Architecture.md` is fixed.

The enemy's `*_speed_scale` exports multiply these rates. One-shot animations need to last longer than the attack
state's `debounce`, or the attack ends before its action happens.

## Lighting

**Confirmed (V1) for static world sprites: unshaded** (`shaded = false`, the `Sprite3D` default).

- **Tested:** a shaded and an unshaded copy side by side in `Setup.tscn`, in light areas, dark areas and under the
  flashlight. The unshaded sprite looked better.
- **Behaviour:** unshaded sprites ignore scene lights and the flashlight, so they keep a constant brightness.
- **Dim areas:** to darken a sprite for a dim area, set its `modulate` (for example `Color(0.7, 0.7, 0.7)`). This
  matches Build-style sector shading.
- **Enemies (V4):** the `GruntSprite` was checked in light and dark areas during the V4 playtest, and unshaded was
  kept.
- **Scope:** this is a per-sprite setting. It doesn't change any project-wide rendering setting, and
  `force_vertex_shading` is untouched.

## Palette

**Direction approved. The palette itself is Open.**

- Long-term target: a custom RetroFPS 256-colour palette. Build games used 256 colours at 6 bits per channel, with
  32 shade levels.
- For now the palette restriction is an **art-production rule** only. There's no palette-quantising post-processing
  shader.
- The existing Quake palette (`trenchbroom/textures/palette.lmp`) stays unchanged for now.
- **Future work:** create the RetroFPS palette once representative artwork exists.

## HUD and weapon view

**Confirmed (approved specification)**

- Virtual canvas: **384 × 216**, scaled by exactly 5 to 1920 × 1080.
- This is a modern 16:9 adaptation of the Build look, not a reproduction of the original 320 × 200 display.
- For a more historical layout, a centred status bar 320 px wide may be used.
- This replaces the earlier 480 × 270 assumption for the V6 weapon view.

## Shadows

**Provisional**

- Sprites don't cast shadows. Set `cast_shadow = Off` on animated enemy sprites, as `GruntSprite` does.
- An optional blob shadow under enemies is still to be decided. It wasn't part of the V4 test.

## Asset organisation

**Provisional**

| What | Where |
|---|---|
| Sprite images | `Assets/Sprites/<Category>/<Name>/`, where Category is `Enemies`, `Weapons`, `Pickups`, `Projectiles` or `Effects`. |
| `SpriteFrames` resources (from V2) | Next to the scene that uses them, following the per-feature folder rule. |
| Exception for test art | The supplied test images (`HealthTest.png`, `Explosion01–14.png` and `TestEnemy01–18.png`) stay in `trenchbroom/sprites/`, where they were delivered. |

**Naming**

- Image files: `<name>_<anim>.png` (for example `grunt_walk.png`).
- Animation names: `idle`, `walk`, `shoot`, `melee`, `throw`, `hurt`, `death`.
- Directional animations add `_0`, `_1`… for each direction (V5).

**Sheets** (from V2)

- One PNG per animation, with the frames in a horizontal strip.
- One row per direction, with row 0 facing the viewer.
- A fixed cell size per character.
- Feet on a fixed baseline row.
- Transparent backgrounds and hard-edged, nearest-neighbour-friendly pixels (see Transparency).

## Source artwork

**Provisional**

- Editable source files (`.aseprite`, `.blend`, layered files) go in `Assets/SpriteSources/`.
- That folder has a `.gdignore`, so Godot doesn't import them.
- Only exported PNGs go under `Assets/Sprites/`.
- To update art, re-export the PNG with the **same name**. Scenes and `SpriteFrames` then pick it up without being
  edited.

## Review checklist for each new sprite

1. It uses the right density class, and its size in game (pixels × the class's `pixel_size`) matches the intended
   size.
2. The anchor is correct: centred for pickups, feet on the origin for enemies.
3. Pixels look crisp up close, with no shimmer at a distance.
4. Edges are hard, with no fringe.
5. It's unshaded, and it reads clearly in light and dark areas. Use `modulate` for dim areas.
6. Import settings are as listed under Texture filtering and mipmaps.
7. If it doesn't follow its density class, it's listed under Test artwork exceptions.
