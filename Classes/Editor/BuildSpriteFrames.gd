@tool
extends EditorScript
## Rebuilds every SpriteFrames resource described by a spriteframes.cfg under
## res://Assets/Sprites (see SpriteSheetFramesBuilder and Docs/VisualStyle.md).
##
## Open this script in the script editor, then use File > Run (Ctrl+Shift+X). It
## doesn't depend on what's selected in the FileSystem dock.
##
## Each folder's config and sheets are checked before anything is built. A folder
## that fails the check isn't rebuilt, and its reason is reported. The Output panel
## ends with a list of every folder and its result.

# Preloaded by path: a new class_name or UID isn't known until the editor rescans,
# and this tool has to work right after the builder is added.
const Builder = preload("res://Classes/SpriteSheetFramesBuilder.gd")
const SPRITES_ROOT: String = "res://Assets/Sprites"


func _run() -> void:
	build_all(SPRITES_ROOT)
	EditorInterface.get_resource_filesystem().scan()


## Checks and builds every folder under root that holds a spriteframes.cfg.
## Returns each folder mapped to "" if it was built, or the reason it wasn't.
static func build_all(root: String) -> Dictionary[String, String]:
	var results: Dictionary[String, String] = {}
	var folders: PackedStringArray = find_config_folders(root)
	if folders.is_empty():
		push_error("BuildSpriteFrames: no %s found under %s" % [Builder.CONFIG_FILE, root])
		return results
	for folder: String in folders:
		var problem: String = check_folder(folder)
		if problem.is_empty():
			var err: Error = Builder.build(folder)
			if err != OK:
				problem = "build failed (%s), see the error above" % error_string(err)
		results[folder] = problem
	_report(root, results)
	return results


## Returns every folder under root (root included) that holds a spriteframes.cfg.
static func find_config_folders(root: String) -> PackedStringArray:
	var found: PackedStringArray = []
	if not DirAccess.dir_exists_absolute(root):
		return found
	if FileAccess.file_exists(root.path_join(Builder.CONFIG_FILE)):
		found.append(root)
	for dir: String in DirAccess.get_directories_at(root):
		if not dir.begins_with("."):
			found.append_array(find_config_folders(root.path_join(dir)))
	return found


## Checks a folder's spriteframes.cfg and sheets. Returns "" if the builder can
## build it, or the reason it can't.
static func check_folder(folder: String) -> String:
	var config := ConfigFile.new()
	var err: Error = config.load(folder.path_join(Builder.CONFIG_FILE))
	if err != OK:
		return "can't read %s (%s)" % [Builder.CONFIG_FILE, error_string(err)]
	if not config.has_section(Builder.SHEET_SECTION):
		return "no [%s] section" % Builder.SHEET_SECTION

	var cell_size: Variant = config.get_value(Builder.SHEET_SECTION, "cell_size", 0)
	if not cell_size is Vector2i or cell_size.x <= 0 or cell_size.y <= 0:
		return "[%s] cell_size must be a positive Vector2i" % Builder.SHEET_SECTION
	var output: Variant = config.get_value(Builder.SHEET_SECTION, "output", 0)
	if not output is String or not output.begins_with("res://") or not output.ends_with(".tres"):
		return "[%s] output must be a res:// path ending in .tres" % Builder.SHEET_SECTION
	if not DirAccess.dir_exists_absolute(output.get_base_dir()):
		return "the output folder %s doesn't exist" % output.get_base_dir()

	var files: PackedStringArray = DirAccess.get_files_at(folder)
	var anim_count: int = 0
	for anim: String in config.get_sections():
		if anim == Builder.SHEET_SECTION:
			continue
		anim_count += 1
		var sheets: PackedStringArray = []
		for file: String in files:
			if file.ends_with("_%s.png" % anim):
				sheets.append(file)
		if sheets.size() != 1:
			return "[%s] needs exactly one *_%s.png sheet, found %d" % [anim, anim, sheets.size()]
		var texture := load(folder.path_join(sheets[0])) as Texture2D
		if not texture:
			return "can't load %s (has it been imported?)" % sheets[0]
		var size := Vector2i(texture.get_size())
		if size.x % cell_size.x != 0 or size.y % cell_size.y != 0:
			return "%s is %s, which isn't a whole number of %s cells" % [sheets[0], size, cell_size]
	if anim_count == 0:
		return "no animation sections"
	return ""


static func _report(root: String, results: Dictionary[String, String]) -> void:
	var built: int = 0
	for folder: String in results:
		if results[folder].is_empty():
			built += 1
		else:
			push_error("BuildSpriteFrames: %s was not rebuilt: %s" % [folder, results[folder]])
	print("BuildSpriteFrames: %d of %d SpriteFrames rebuilt under %s" % [
		built, results.size(), root])
	for folder: String in results:
		if results[folder].is_empty():
			var config := ConfigFile.new()
			config.load(folder.path_join(Builder.CONFIG_FILE))
			print("  BUILT   %s -> %s" % [
				folder, config.get_value(Builder.SHEET_SECTION, "output", "")])
		else:
			print("  FAILED  %s: %s" % [folder, results[folder]])
