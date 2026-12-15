---
paths:
  - "**/*.tscn"
  - "**/*.tres"
  - "project.godot"
---

# Scene, resource and project-file rules (Godot 4.7)

These files are written by the Godot editor. A careless hand edit can silently break references.

- **Prefer instructions over edits.** For structural changes (adding nodes, reparenting, inherited-scene
  overrides, AnimationTree, materials, meshes), describe the exact editor steps for the user to carry out. Edit
  the text directly only for small, well-understood changes, such as an exported value, a NodePath export, or a
  signal `[connection]` line.
- **Never invent, change or reuse a `uid://` value.** A new `[ext_resource]` must use the UID from the target's
  `.uid` file (for scripts) or from its `uid=` header (for scenes and resources).
- Keep `[ext_resource]` / `[sub_resource]` ids unique within the file, and don't change the header's
  `format=` value.
- Don't touch `unique_id=` / `parent_id_path` values on nodes, or the generated `ArrayMesh`/import data.
- Inherited scenes (enemies, weapons, health pickups) store only the overrides. Edit the **base** scene for
  shared changes and the **variant** for per-variant values.
- `project.godot`: autoloads, input map and settings are best changed through the editor (Project Settings).
  Edits here always prompt for permission. Godot itself rewrites this file, so expect harmless diffs such as the
  header comment.
- After editing, the validation hook reloads every scene and resource and checks that every dependency resolves.
  It can't check NodePaths, signal connections or runtime behaviour, so tell the user what to verify in the editor.
- Never edit `.godot/`, `*.import` or `*.uid` files.
