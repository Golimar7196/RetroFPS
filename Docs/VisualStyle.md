# RetroFPS visual style (2.5D sprites)

Technical standards for world-space and first-person sprites. Started in roadmap step V1 (December 2026).

Every entry has a status:

- **Confirmed**: tested in game and approved. Follow it.
- **Provisional**: approved as a starting value but not yet confirmed by a playtest. Use it, but expect it to change.
- **Open**: not decided yet.

The V1 entries were confirmed by the V1 playtest on 15 Dec 2026 (`MediumHealthPickupSprite` in `Setup.tscn`). They
cover static world sprites. Later steps (V2 effects, V4 enemies) may extend them.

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

## Pixel density and world scale

**Confirmed (V1)**

| Setting | Value |
|---|---|
| Density | 32 texture pixels per metre |
| Pixel size | `pixel_size = 0.03125` (1/32 m per pixel) |

**Reason:** TrenchBroom textures are 128 px across 128 map units, and func_godot's `inverse_scale_factor` is 32.
That gives 4 m per 128 px, which is 32 px per metre. Sprite pixels are then the same size as wall pixels.

To work out the in-game size, divide the pixel size by 32. For example, a 56 px tall enemy is 1.75 m.

**Art implication.** Draw new art at 32 px per metre of the intended in-game size. For example, a medkit 0.6 m wide
is about 19 px wide.

The V1 test image, `HealthTest.png` (51 × 38 px), was not drawn to this density. It renders 1.59 m × 1.19 m, which
looked too big in game. The standard stays at 1/32, and pickup art should be redrawn smaller. Don't change
`pixel_size` for individual sprites to compensate for art drawn at the wrong size.

## Texture filtering and mipmaps

**Confirmed (V1):** crisp up close, no shimmer at a distance.

| Where | Setting |
|---|---|
| 3D sprites | `texture_filter = Nearest Mipmap` (value 2). This matches the func_godot world materials (`texture_filter = 2`). |
| 2D canvas (HUD, future weapon view) | Project default `rendering/textures/canvas_textures/default_texture_filter = Nearest`. Already set. |

**Import settings for 3D sprite images**, set in the Import dock, then Reimport:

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
  to be decided when the first soft-edged effect is made.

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
  128 × 128 px, which is 4 m at 1/32.

## Anchoring

**Confirmed (V1) for pickups.** The enemy anchor is still provisional.

- A pickup sprite is **centred on the node origin** (`centered = true`), matching the original 3D pickups.
- The collision sphere is also centred, and pickups are placed floating at about 0.9 m, as in `Setup.tscn`.
- The anchor for enemies (feet on the body origin) is decided in V4.

## Lighting

**Confirmed (V1) for static world sprites: unshaded** (`shaded = false`, the `Sprite3D` default).

- **Tested:** a shaded and an unshaded copy side by side in `Setup.tscn`, in light areas, dark areas and under the
  flashlight. The unshaded sprite looked better.
- **Behaviour:** unshaded sprites ignore scene lights and the flashlight, so they keep a constant brightness.
- **Dim areas:** to darken a sprite for a dim area, set its `modulate` (for example `Color(0.7, 0.7, 0.7)`). This
  matches Build-style sector shading.
- **Re-check in V4:** check enemies again, because enemies in dark areas may need to stay readable or hidden in
  different ways.
- **Scope:** this is a per-sprite setting. It doesn't change any project-wide rendering setting, and
  `force_vertex_shading` is untouched.

## Shadows

**Provisional**

- Sprites don't cast shadows.
- An optional blob shadow under enemies will be considered in V4.

## Asset organisation

**Provisional**

| What | Where |
|---|---|
| Sprite images | `Assets/Sprites/<Category>/<Name>/`, where Category is `Enemies`, `Weapons`, `Pickups`, `Projectiles` or `Effects`. |
| `SpriteFrames` resources (from V2) | Next to the scene that uses them, following the per-feature folder rule. |
| Exception for test art | The supplied test images (`HealthTest.png` and `Explosion01–14.png`) stay in `trenchbroom/sprites/`, where they were delivered. |

**Naming**

- Image files: `<name>_<anim>.png` (for example `grunt_walk.png`).
- Animation names: `idle`, `walk`, `shoot`, `melee`, `throw`, `hurt`, `death`.
- Directional animations add `_0`, `_1`… for each direction (V5).

**Sheets** (from V2)

- One PNG per animation, with the frames in a horizontal strip.
- One row per direction, with row 0 facing the viewer.
- A fixed cell size per character.
- Feet on a fixed baseline row.

## Source artwork

**Provisional**

- Editable source files (`.aseprite`, `.blend`, layered files) go in `Assets/SpriteSources/`.
- That folder has a `.gdignore`, so Godot doesn't import them.
- Only exported PNGs go under `Assets/Sprites/`.
- To update art, re-export the PNG with the **same name**. Scenes and `SpriteFrames` then pick it up without being
  edited.

## Review checklist for each new sprite

1. Size in game matches the intended size (pixels ÷ 32 = metres).
2. The anchor is correct: centred for pickups.
3. Pixels look crisp up close, with no shimmer at a distance.
4. Edges are hard, with no fringe.
5. It's unshaded, and it reads clearly in light and dark areas. Use `modulate` for dim areas.
6. Import settings are as listed under Texture filtering and mipmaps.
