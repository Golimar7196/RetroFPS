extends SceneTree
## Headless project validator for RetroFPS (Godot 4.7).
##
## Usage (from the project root):
##   <godot_console.exe> --headless --path . --script .claude/tools/validate_project.gd
##   <godot_console.exe> --headless --path . --script .claude/tools/validate_project.gd -- res://a.gd res://b.tscn
##
## With no arguments, validates every .gd, .tscn and .tres under res:// (hidden folders skipped).
## Checks:
##   .gd          - script parses and compiles with autoloads and class_name types registered.
##   .tscn/.tres  - resource loads, and every external dependency resolves (by UID or by path).
## Prints "VALIDATION FAILED: <path> - <reason>" per failure, then a summary line.
## Exit code: 0 when everything passes, 1 when anything fails.
##
## Known limit: Godot types autoloads loosely, so calling a method that does not exist on an
## autoload (e.g. SignalHub.no_such_method()) is only caught at runtime, not here.

const EXTENSIONS: PackedStringArray = ["gd", "tscn", "tres"]

var _failed: int = 0
var _warned: int = 0


func _initialize() -> void:
	var targets: PackedStringArray = OS.get_cmdline_user_args()
	if targets.is_empty():
		targets = _collect("res://")
	for raw_path in targets:
		var path: String = raw_path if raw_path.begins_with("res://") else ProjectSettings.localize_path(raw_path)
		match path.get_extension():
			"gd":
				_check_script(path)
			"tscn", "tres":
				_check_resource(path)
	print("VALIDATION SUMMARY: %d checked, %d failed, %d warnings" % [targets.size(), _failed, _warned])
	quit(1 if _failed > 0 else 0)


func _check_script(path: String) -> void:
	if not FileAccess.file_exists(path):
		_fail(path, "file not found")
		return
	var script: Script = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if script == null:
		_fail(path, "script failed to load (see errors above)")
	elif not script.can_instantiate() and not script.is_abstract():
		_fail(path, "script failed to compile (see errors above)")


func _check_resource(path: String) -> void:
	if not FileAccess.file_exists(path):
		_fail(path, "file not found")
		return
	for dep in ResourceLoader.get_dependencies(path):
		_check_dependency(path, dep)
	var res: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if res == null:
		_fail(path, "resource failed to load (see errors above)")
	elif res is PackedScene and not (res as PackedScene).can_instantiate():
		_fail(path, "scene cannot be instantiated")


## Dependency strings are either "res://path" or "uid://id::<type>::res://path".
func _check_dependency(owner_path: String, dep: String) -> void:
	var parts: PackedStringArray = dep.split("::")
	var dep_path: String = parts[parts.size() - 1]
	var uid_text: String = parts[0] if parts[0].begins_with("uid://") else ""
	var uid_ok: bool = false
	if uid_text != "":
		var id: int = ResourceUID.text_to_id(uid_text)
		uid_ok = id != ResourceUID.INVALID_ID and ResourceUID.has_id(id)
	var path_ok: bool = dep_path.begins_with("res://") and ResourceLoader.exists(dep_path)
	if not uid_ok and not path_ok:
		_fail(owner_path, "missing dependency %s" % dep)
	elif uid_text != "" and not uid_ok:
		_warn(owner_path, "stale UID %s (path fallback %s works)" % [uid_text, dep_path])


func _collect(dir_path: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for sub in DirAccess.get_directories_at(dir_path):
		if sub.begins_with("."):
			continue
		out.append_array(_collect(dir_path.path_join(sub)))
	for file in DirAccess.get_files_at(dir_path):
		if file.get_extension() in EXTENSIONS:
			out.append(dir_path.path_join(file))
	return out


func _fail(path: String, reason: String) -> void:
	_failed += 1
	print("VALIDATION FAILED: %s - %s" % [path, reason])


func _warn(path: String, reason: String) -> void:
	_warned += 1
	print("VALIDATION WARNING: %s - %s" % [path, reason])
