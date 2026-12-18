# Third-party assets

Assets in RetroFPS that weren't made for the project. Each entry gives the source, the licence, what the licence
requires, and which files the game uses. Update this file whenever a third-party file is added to or removed from a
scene or resource.

## Freedoom sprites

| Item | Detail |
|---|---|
| Source | The `sprites/` directory of the Freedoom project, https://github.com/freedoom/freedoom |
| Where | `Assets/freedoom/`: 1,328 PNGs named in the Doom sprite convention (`possa1.png` is POSS, frame A, rotation 1), plus Freedoom's own `README` |
| Release | **Not recorded.** The folder was imported without a version. Record it here if it's known. |
| Licence | BSD 3-clause: "Copyright © 2001-2024 Contributors to the Freedoom project". Full text in `Assets/freedoom/COPYING.adoc` |
| Contributors | `Assets/freedoom/CREDITS` |
| Licence files | `COPYING.adoc` and `CREDITS` were downloaded verbatim from Freedoom's `master` branch on 18 Dec 2026, because none came with the import |

**What the licence requires**
- Keep the copyright notice, conditions and disclaimer with the assets (`COPYING.adoc`). Don't delete or edit it.
- A distributed build of the game must reproduce the notice, conditions and disclaimer in its documentation or
  other materials, for example a credits screen or a licence file shipped with the game.
- Don't use the Freedoom name or its contributors' names to endorse or promote RetroFPS without written permission.
  Naming the source in credits and in these docs is attribution, not endorsement. Scene names such as
  `FreedoomZombie` are internal.
- Freedoom's README lists no files outside this licence, and contributions must be submitted under it. No sprite
  with an unclear licence has been found.

**Rules for the source folder**
- `Assets/freedoom/` is the untouched source. Don't edit, rename or move its PNGs.
- Working images go under `Assets/Sprites/<Category>/<Name>/`. They're packed or copied from the source (see
  `VisualStyle.md`, Doom-format sprites).

### Files in use

| Used by | Source files | Working files |
|---|---|---|
| `Scenes/Enemies/FreedoomZombie.tscn` (through `FreedoomZombieFrames.tres`) | `possa1`–`possa8`, `possb1`–`possb8`, `possc1`–`possc8`, `possd1`–`possd8` (walk, with A also used for idle)<br>`posse1`–`possf8` (shoot)<br>`possg1`–`possg8` (hurt)<br>`possh0`, `possi0`, `possj0`, `possk0`, `possl0` (death) | `Assets/Sprites/Enemies/FreedoomZombie/freedoomzombie_*.png`, packed by `doomsprites.cfg` |
| `Scenes/Pickups/HealthPickup/LargeHealthPickupSprite.tscn` | `media0` | `Assets/Sprites/Pickups/FreedoomMedikit/medikit.png` (an unchanged copy) |

### Candidates noted for later

- **V6 weapon view:** pistol `pisga0`–`pisge0` and its flash `pisfa0`. These first-person frames have **no** `grAb`
  offsets, so V6 has to set their screen alignment itself.
- **A five-view enemy:** TROO is drawn with mirrored pairs (`trooa2a8` and so on), which suits the 5-view mode.
