@tool
extends EditorScript
## Packs every Doom-format sprite set described by a doomsprites.cfg under
## res://Assets/Sprites into sheets (see DoomSpritePacker and Docs/VisualStyle.md).
##
## Open this script in the script editor, then use File > Run (Ctrl+Shift+X). When
## the new sheets have been imported, run Classes/Editor/BuildSpriteFrames.gd to
## turn them into SpriteFrames.
##
## The Output panel ends with a list of every folder and its result.

# Preloaded by path, as in BuildSpriteFrames.gd: a new class_name isn't known until
# the editor rescans.
const Packer = preload("res://Classes/DoomSpritePacker.gd")
const SPRITES_ROOT: String = "res://Assets/Sprites"


func _run() -> void:
	pack_all(SPRITES_ROOT)
	EditorInterface.get_resource_filesystem().scan()


## Packs every folder under root that holds a doomsprites.cfg. Returns each folder
## mapped to "" if it was packed, or the reason it wasn't.
static func pack_all(root: String) -> Dictionary[String, String]:
	var results: Dictionary[String, String] = {}
	for folder: String in find_config_folders(root):
		var err: Error = Packer.pack(folder)
		results[folder] = "" if err == OK else "%s, see the error above" % error_string(err)
	if results.is_empty():
		push_error("PackDoomSprites: no %s found under %s" % [Packer.CONFIG_FILE, root])
		return results
	var packed: int = 0
	for folder: String in results:
		if results[folder].is_empty():
			packed += 1
	print("PackDoomSprites: %d of %d sprite sets packed under %s" % [packed, results.size(), root])
	for folder: String in results:
		if results[folder].is_empty():
			print("  PACKED  %s" % folder)
		else:
			print("  FAILED  %s: %s" % [folder, results[folder]])
	return results


## Returns every folder under root (root included) that holds a doomsprites.cfg.
static func find_config_folders(root: String) -> PackedStringArray:
	var found: PackedStringArray = []
	if not DirAccess.dir_exists_absolute(root):
		return found
	if FileAccess.file_exists(root.path_join(Packer.CONFIG_FILE)):
		found.append(root)
	for dir: String in DirAccess.get_directories_at(root):
		if not dir.begins_with("."):
			found.append_array(find_config_folders(root.path_join(dir)))
	return found
