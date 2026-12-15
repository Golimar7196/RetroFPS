---
paths:
  - "**/*.gd"
---

# GDScript rules (Godot 4.7)

Source: the official GDScript style guide, https://docs.godotengine.org/en/4.7/tutorials/scripting/gdscript/gdscript_styleguide.html

## Formatting
- **Indentation:** match the file you're editing. 14 existing scripts use 4 spaces and the rest use tabs, and mixing
  the two in one file is a parse error. **New files use tabs** (the style guide and `.vscode/settings.json` both say
  so). Don't convert an existing file's indentation unless asked.
- Keep lines under 100 characters. Use double quotes and one statement per line.

## Naming
- Classes, `class_name`, node names and enum names: PascalCase. Enum members: in new code, follow the existing
  enum's style. Current enums use PascalCase members (e.g. `WeaponType.RocketLauncher`), not CONSTANT_CASE.
- Functions and variables: snake_case. Private members start with `_`. Constants: CONSTANT_CASE.
- Script files: the project uses **PascalCase file names that match the class** (`WeaponBase.gd`,
  `EnemyStateNodeIdle.gd`). Keep that convention; it's a deliberate deviation from the snake_case style-guide
  default.
- SignalHub signals: `on_<event>`, plus an `emit_on_<event>()` wrapper. Node-local signals use the past tense
  (`died`, `hit`).

## Typing and structure
- Use static types everywhere: typed vars, parameters, return types (`-> void`) and typed arrays and dictionaries
  (`Array[WeaponBase]`, `Dictionary[String, EnemyStateNode]`).
- Give `@onready` node references an explicit type: `@onready var hit_box: HitBox = $HitBox`.
- Code order: `@tool`, `class_name`, `extends`, `##` docs, signals, enums, constants, `@export`, vars, `@onready`,
  `_init`/`_enter_tree`/`_ready`/`_process`/`_physics_process`, other virtual methods, then public and private
  methods.
- Give reusable types a `class_name`, and keep it the same as the file name.

## Godot 4 idioms
- Connect signals with callables (`sig.connect(_on_x)`). Wait with `await`. Create nodes with
  `PackedScene.instantiate()`.
- Use `@export_group` to organise inspector properties, as the existing scripts do.
- Prefer `preload("uid://…")` for new constant resource references. Never invent a UID: copy it from the
  resource's `.uid` file or its `[gd_resource uid=…]` header.
- Use `call_deferred` / `set_deferred` when you change physics state or the tree during physics callbacks.
- Use `push_error()` / `push_warning()` for errors. Don't leave debug `print()` calls in new code.

## Architecture
Follow `Docs/Architecture.md`. Cross-scene events go through SignalHub. Pooled effects implement
`pool_is_ready()` and `pool_activate()`. Enemy behaviour goes in `EnemyStateNode` subclasses. Weapon firing goes in
`FireBehaviour` subclasses.
