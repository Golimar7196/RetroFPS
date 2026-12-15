# RetroFPS

A reduced-feature, Quake-inspired FPS built in **Godot 4.7 (4.7.2 stable) with GDScript**. It started from a
tutorial but is now the **foundation for future games**: preserve and extend its architecture, don't treat it as
throwaway code.

Architecture reference (read before structural work): @Docs/Architecture.md

## Engine version

- Target **Godot 4.7** only. When you look up documentation, use `https://docs.godotengine.org/en/4.7/`.
  Do **not** use `/en/stable/`, which now points to 4.8 and may describe APIs this engine does not have.
- Don't use Godot 3 APIs (`yield`, `connect("sig", obj, "method")`, `instance()`, `export var`, `onready var`,
  `KinematicBody`, `Spatial` and so on). Use Godot 4 equivalents (`await`, `signal.connect(callable)`, `instantiate()`,
  `@export`, `@onready`, `CharacterBody3D`, `Node3D`).

## Project layout

| Folder | Contents |
|---|---|
| `Assets/` | Imported art, models (.glb), sounds, fonts, textures. Treat it as source assets. |
| `Classes/` | Plain `class_name` helpers that aren't nodes (`GameUtils`, `ScenePool`). |
| `Globals/` | Autoload scripts (`SignalHub`, `ObjectPool`). |
| `Scenes/<Feature>/` | One folder per feature, holding its `.tscn` and `.gd` side by side. |
| `Resources/` | Shared `.tres` resources. |
| `Data/` | Reserved for data files (currently empty). |
| `Docs/` | Project documentation. Has `.gdignore`, so Godot doesn't import it. |

The run scene is `Scenes/Setup/Setup.tscn`, the current test level. `Scenes/Main/Main.tscn` is a placeholder.

## Required workflow

1. Investigate the request. Read the relevant scripts **and** the scenes that use them (`.tscn` files wire up
   signals, exports and NodePaths that the scripts rely on).
2. Explain the proposed solution, list every file to be created or changed, and present the plan.
3. **Wait for approval before changing anything.** Plan mode and the project permissions enforce this.
4. Implement only what was approved. If the plan needs to change, stop and ask.
5. Validate (see below) and report the results honestly, including anything that couldn't be checked.

Don't commit, push or otherwise alter Git history. The user commits with GitHub Desktop.

## Validation

- A PostToolUse hook validates the whole project after every edit to a `.gd`, `.tscn`, `.tres` or
  `project.godot` file. If it reports errors, fix them before you continue.
- Run a full check on demand with `/godot-validate`, or with
  `powershell -NoProfile -ExecutionPolicy Bypass -File .claude/tools/validate.ps1`.
- The validator catches parse, type and compile errors (including errors in dependent scripts) and broken scene or
  resource dependencies. It **doesn't** catch runtime errors, bad NodePaths, missing signal connections, or calls to
  non-existent methods on autoloads (autoloads are loosely typed). For those, tell the user what to playtest.

## Editing rules

- Change `.tscn` and `.tres` files by hand only for small, well-understood edits. Prefer telling the user what to do
  in the editor. Never invent or change `uid://` values. See `.claude/rules/scenes-resources.md`.
- Never edit `.godot/`, `*.import` or `*.uid` files.
- GDScript conventions: `.claude/rules/gdscript.md`.
- Don't reformat or restyle code you weren't asked to change.
