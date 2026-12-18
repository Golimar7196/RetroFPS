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
| Canvas or frame size | The fixed cell size shared by every frame of one animation set (for example 128 × 96). |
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

**Confirmed direction (approved specification). Implemented in roadmap V5** (`EnemyVisualSprite.view_count`).
**Direction names and the mirrored side: Confirmed** (the five-view convention, 18 Dec 2026).

| Views | Use for | How the 8 directions are covered |
|---|---|---|
| 1 | Suitable pickups and environmental objects; death sequences where appropriate | The same image from every angle |
| 5 (default for enemies) | Enemies with one axis of symmetry | 5 drawn views; the other 3 directions are mirrored copies |
| 8 | Enemies whose asymmetry makes mirroring unsuitable (for example a weapon held in one hand) | 8 drawn views, no mirroring |

- View order for 5 views: 0 Front, 1 Front/Left, 2 Left, 3 Back/Left, 4 Back. Views 3, 2 and 1 are mirrored to
  fill Back/Right, Right and Front/Right.
- Precedent: the EDuke32 `action` command's view types 1, 5 ("8 angles constructed from 5 art tiles, three of which
  are mirrored") and 8. Which Duke 3D enemies use which view type hasn't been verified.
- Keep the frame size and foot alignment consistent within an animation set, across all views.
- Choose frame counts per character and animation. No historical frame counts are claimed as a Build standard.
  Within one animation, every view has the same frame count, so a view change can keep the current frame.

### How views are drawn and chosen (V5)

**Directions are named by the viewer's position round the enemy**, not by the enemy's own left and right. Start
in front of the enemy, facing it:
- **Left** is where you are after moving to your own left round the enemy. The enemy then looks turned to its
  own left, so it faces **screen-right**.
- **Right** is where you are after moving to your own right. The enemy then faces **screen-left**.

This is the five-view convention, and it's authoritative:

| Direction | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| Name | Front | Front/Left | Left | Back/Left | Back | Back/Right | Right | Front/Right |
| 5 views | view 0 | view 1 | view 2 | view 3 | view 4 | view 3 mirrored | view 2 mirrored | view 1 mirrored |
| 8 views | view 0 | view 1 | view 2 | view 3 | view 4 | view 5 | view 6 | view 7 |

**Drawing the views**
- Draw views 1, 2 and 3 (the Left directions) with the character facing screen-right.
- With 5 views, Back/Right, Right and Front/Right are views 3, 2 and 1 mirrored (`flip_h`), so they face
  screen-left. Artwork that doesn't mirror well needs 8 views.

**How the direction is chosen.** The enemy faces `-Z`. `EnemyVisualSprite` divides the circle round it into 8
directions of 45°. The Left directions (1 to 3) are on the enemy's local `+X` side. A headless check on 18 Dec 2026
confirmed that in all 8 directions the sprite faces the same way on screen as the enemy's real heading.

**Animation names.**
- Directional animations are named `<anim>_<view>` (`walk_0` … `walk_4`).
- An animation without directional versions plays under its plain name (`death`) from every angle and is never
  mirrored. Use this for death sequences and other one-view animations.

**Idle.** Idle is static and directional: one frame per view, normally the first walk frame.

**Movement.** Enemies turn only while walking (towards the next path point) and at the start of an attack
(towards the player). Idle and hurt keep their facing.

## Anchoring

**Confirmed: pickups (V1) and enemies (V4).**

- A pickup sprite is **centred on the node origin** (`centered = true`), matching the original 3D pickups.
- The collision sphere is also centred, and pickups are placed floating at about 0.9 m, as in `Setup.tscn`.
- **Enemies: feet on the body origin** (confirmed by the V4 playtest).
  - Use one canvas size for every frame of an enemy, in every view.
  - Put the feet on the bottom pixel row of every frame.
  - Centre the body's ground point (not the whole image) on the canvas's centre column. Mirroring flips around
    that column, so an off-centre body jumps sideways between mirrored views.
  - Set `centered = true` and `offset.y` to half the canvas height in pixels.
  - Make the sprite a direct child of the enemy root and set it as `visuals`, so it stays as the corpse.

### Standard human enemy canvas (V5)

Status by property, after the V5 editor playtest (18 Dec 2026):
- **Confirmed:** scale (`pixel_size`, a 1.8 m figure), floor alignment (feet on row 95, `offset (0, 48)`) and the
  mirroring centre (column 64: mirrored views don't jump sideways).
- **Provisional:** the 128 px canvas width, until the first production character is drawn to it.
- **Pending gameplay verification:** hit detection against the 1.8 m figure. The test scene switches the HitBox off,
  so check it in a level.

| Item | Value |
|---|---|
| Canvas (cell) | **128 × 96 px** |
| Figure height | About 92 px (1.8 m at Character density) |
| Ground centre | Column 64, feet on row 95 |
| `pixel_size` | 0.01953125 (Characters) |
| `offset` | `(0, 48)` |
| Size in game | Canvas 2.5 × 1.875 m. Figure 1.8 m. |

- The width leaves room for a weapon held out in the side views: up to about 61 px from the ground centre, plus a
  muzzle flash.
- A death pose lying flat can use the full width.

**Where it comes from.** These values were derived from reference sprites, measured on 18 Dec 2026. The reference
sprites are a development aid only and aren't used in the game:
- figures 105–108 px tall;
- frames cropped tight, with no shared canvas;
- the side-view weapon reaching 70 px from the ground centre;
- death frames shrinking to about 31 px tall.

Scaled to the approved 92 px figure, the weapon reach needs a symmetric canvas at least 123 px wide.

Enemies of a different size choose their own canvas by the same rules: room for the widest pose on both sides of
the centre column, feet on the bottom row.

## Test artwork exceptions

The existing test artwork is kept unchanged as documented exceptions. It doesn't need to be resized or replaced.
Future production artwork follows the density classes.

| Art | Used in | Current `pixel_size` | Size in game now | At its density class |
|---|---|---|---|---|
| `trenchbroom/sprites/HealthTest.png` (51 × 38) | `MediumHealthPickupSprite.tscn` | 0.03125 | 1.59 × 1.19 m | Pickups: 0.80 × 0.59 m |
| `trenchbroom/sprites/Explosion01–14.png` (128 × 128) | `RocketImpactSprite.tscn` | 0.03125 | 4.0 m | Effects: 3.0 m |
| Freedoom POSS frames, packed to a 96 × 64 canvas (figure about 57 px) | `FreedoomZombie.tscn` | 0.03125 | Figure 1.78 m | Characters: 1.1 m |

**Freedoom enemies use the World class** (approved 18 Dec 2026). Freedoom monster art is drawn at Doom scale, where
one texel is one map unit, so a human figure is about 56 px. At the Characters class it would be child-sized, and the
art can't be redrawn. At 0.03125 the figure is about 1.78 m, which matches the 1.8 m human spec. Freedoom pickups are
small enough to follow their class: the medikit (`media0`, 29 × 20) uses the Pickups class unchanged.

The V4 `TestEnemy01–18.png` art and its 0.0115 exception were removed in V5. `GruntSprite` now follows the
Characters class.

### GruntSprite animation (V5)

`GruntSprite` shows **TestDummy**, an original placeholder in `Assets/Sprites/Enemies/TestDummy/`. It's drawn to the
standard human canvas, and every view shows its number, so mirrored views read backwards. Replace it with production
art drawn to the same layout.

| Animation | Sheet (columns × rows) | Views | Loop | fps |
|---|---|---|---|---|
| idle | 1 × 5 | 5 | yes | 1 |
| walk | 6 × 5 | 5 | yes | 8 |
| shoot | 2 × 5 (flash on frame 2) | 5 | no | 8 |
| hurt | 1 × 5 | 5 | no | 3 |
| death | 8 × 1 (last held ×19) | 1 | no | 10 |

**The death animation must outlast the death sounds.**
- When the death animation ends, `disable_all()` frees the enemy's `SoundEffects` node.
- The death sound plus the body-fall sound last about 2.5 s for the Grunt.
- So the last death frame has `duration = 19` (`last_frame_duration` in `spriteframes.cfg`), which makes the
  animation about 2.6 s.
- Do the same for every sprite enemy until the known issue in `Architecture.md` is fixed.

The enemy's `*_speed_scale` exports multiply these rates. One-shot animations need to last longer than the attack
state's `debounce`, or the attack ends before its action happens.

### FreedoomZombie animation

`FreedoomZombie` shows Freedoom's POSS sprites (see `ThirdPartyAssets.md`). They're packed from the separate Doom
frames by `Assets/Sprites/Enemies/FreedoomZombie/doomsprites.cfg` (see Doom-format sprites), on a 96 × 64 canvas
with the feet on row 63 and the ground centre on column 48. Sprite: `pixel_size` 0.03125 (a listed exception),
`offset (0, 32)`, `view_count = 8`. It's the first enemy with 8 drawn views, so nothing is mirrored.

| Animation | Doom frames | Sheet (columns × rows) | Views | Loop | fps |
|---|---|---|---|---|---|
| idle | A | 1 × 8 | 8 | yes | 1 |
| walk | A B C D | 4 × 8 | 8 | yes | 8 |
| shoot | E F (flash on F) | 2 × 8 | 8 | no | 8 |
| hurt | G | 1 × 8 | 8 | no | 3 |
| death | H I J K L (last held ×22) | 5 × 1 | 1 | no | 10 |

Frames M to U (the gib death) aren't used, because no state asks for them.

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
| Exception for test art | The supplied test images (`HealthTest.png` and `Explosion01–14.png`) stay in `trenchbroom/sprites/`, where they were delivered. |
| `spriteframes.cfg` | Next to the sheets it describes (see Building SpriteFrames from sheets). |
| Third-party source sprites | In their own folder, untouched, with their licence (for example `Assets/freedoom/`). Only packed or copied working images go under `Assets/Sprites/`. Record each one in `ThirdPartyAssets.md`. |
| `doomsprites.cfg` | Next to the sheets it packs (see Doom-format sprites). |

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

**Building SpriteFrames from sheets** (V5)

**Confirmed** (V5: built `GruntSpriteFrames.tres` from the editor, 18 Dec 2026)

1. Put the sheets for one character in one folder, named `<name>_<anim>.png`.
2. Add a `spriteframes.cfg` beside them. It gives:
   - `cell_size`;
   - the output `.tres` path;
   - for each animation: `fps`, `loop`, and an optional `last_frame_duration`.

   See `Assets/Sprites/Enemies/TestDummy/spriteframes.cfg` for an example.
3. Open `Classes/Editor/BuildSpriteFrames.gd` in the script editor and use File > Run (Ctrl+Shift+X).

How the tool runs:
- It rebuilds **every** folder under `Assets/Sprites` that has a `spriteframes.cfg`. What's selected in the
  FileSystem dock doesn't matter, and folders without a config are ignored.
- Before building a folder, it checks the folder's config and sheets:
  - `[sheet]` has a positive `cell_size`, and an `output` that is a `res://….tres` path in an existing folder;
  - there is at least one animation;
  - each animation has exactly one sheet;
  - each sheet is imported and a whole number of cells.
- A folder that fails a check isn't rebuilt.
- The Output panel ends with one line per folder: BUILT, with its output path, or FAILED, with the reason.

What the tool produces:
- A sheet with one row becomes `<anim>`. A sheet with N rows becomes `<anim>_0` … `<anim>_(N-1)`.
- Each frame is an `AtlasTexture` with `filter_clip` on.
- Rebuilding overwrites the `.tres`, so change `spriteframes.cfg` or the sheets, not the generated resource.

This replaces the "embed SpriteFrames in the scene" rule (see Animated sprites) for sheet-based characters.

### Doom-format sprites (Freedoom)

**Provisional** (first used for `FreedoomZombie`, 18 Dec 2026)

Doom-format art, such as Freedoom's, comes as separate frames rather than sheets. `DoomSpritePacker`
(`Classes/DoomSpritePacker.gd`) packs those frames into sheets in the format above. The builder then works on them
unchanged.

**The Doom conventions**
- **Names.** A file is named `<prefix><frame><rotation>.png`. For example, `possa1` is sprite POSS, frame A,
  rotation 1. Rotation 0 means one image for every angle.
- **Paired names.** A name such as `trooa2a8` holds two lumps. The image is drawn for rotation 2 and mirrored for
  rotation 8.
- **Rotations.** Rotation 1 is the front. In Doom, rotations 2–4 show the side RetroFPS calls **Right**, so the
  sprite faces screen-left. This was checked on the art: `possa3` faces screen-left and `possa7` faces screen-right.
  So RetroFPS view `v` is Doom rotation `((8 − v) mod 8) + 1`:

  | RetroFPS view | 0 Front | 1 Front/Left | 2 Left | 3 Back/Left | 4 Back | 5 Back/Right | 6 Right | 7 Front/Right |
  |---|---|---|---|---|---|---|---|---|
  | Doom rotation | 1 | 8 | 7 | 6 | 5 | 4 | 3 | 2 |

- **Origin.** Each frame's `grAb` PNG chunk holds its origin, the point that sits on the thing's position.
- **Sink.** Freedoom's monster frames all extend 4 px below that origin: the Doom sink. The feet are on the frame's
  bottom row.

**How to add a Doom-format sprite**
1. Make a folder `Assets/Sprites/<Category>/<Name>/`. Add a `doomsprites.cfg` with these sections:
   - a `[source]` section giving the source `folder`, the 4-letter `prefix`, the sheet `name`, the `cell_size`, and
     the `origin`, which is the cell pixel where each frame's `grAb` origin lands;
   - one section per animation giving its `frames` (for example `"ABCD"`) and its `views` (1, 5 or 8).

   For the RetroFPS anchor, put `origin` on the centre column, 4 px above the bottom row. That way the sink puts the
   feet on the bottom row. See `Assets/Sprites/Enemies/FreedoomZombie/doomsprites.cfg` for an example.
2. Add a `spriteframes.cfg` with the same `cell_size` (see Building SpriteFrames from sheets).
3. Run `Classes/Editor/PackDoomSprites.gd` with File > Run. It packs every folder under `Assets/Sprites` that has a
   `doomsprites.cfg`, and reports PACKED or FAILED for each one.
4. Set the new sheets' import settings (see Texture filtering and mipmaps), then run `BuildSpriteFrames.gd`.

**What the packer checks.** It stops with an error on any of these:
- a missing frame or rotation;
- a frame without a `grAb` origin;
- a frame that doesn't fit its cell at the given origin.

It never writes into the source folder.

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
