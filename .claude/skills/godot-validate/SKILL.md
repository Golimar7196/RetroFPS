---
name: godot-validate
description: Validate the RetroFPS Godot project headlessly (all GDScript compiles, all scenes and resources load, all dependencies resolve) and report the results. Use before declaring Godot work complete, or when the user asks to validate or check the project.
argument-hint: "[res://path ...]  (optional: specific files; default is the whole project)"
allowed-tools: Bash(powershell -NoProfile -ExecutionPolicy Bypass -File .claude/tools/validate.ps1*) PowerShell(powershell -NoProfile -ExecutionPolicy Bypass -File .claude/tools/validate.ps1*)
---

# Validate the Godot project

1. From the project root, run:

   ```
   powershell -NoProfile -ExecutionPolicy Bypass -File .claude/tools/validate.ps1 $ARGUMENTS
   ```

   With no arguments, it checks every `.gd`, `.tscn` and `.tres` file (about 100 files, roughly 2 seconds).

2. Interpret the exit code:
   - **0**: all checks passed.
   - **1**: validation failures. Each `VALIDATION FAILED: <path> - <reason>` line names a broken file. The
     `SCRIPT ERROR` / `ERROR` lines above it give the cause and the `at: file:line` location.
   - **3**: the validator couldn't run (usually `GODOT_BIN` is missing from `.claude/settings.local.json`).
     Report this as "not validated". Never report it as passing.

3. Report to the user:
   - Files checked, passed and failed, with each error's file, line and message.
   - Any `VALIDATION WARNING` lines (stale UIDs).
   - **Not covered by this check:** runtime errors, NodePath and signal-connection mistakes, calls to methods that
     don't exist on autoloads, and gameplay behaviour. Name the specific things the user should playtest for the
     change at hand.

Don't fix anything as part of this skill unless the user has already approved those fixes.
