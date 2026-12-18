class_name SpriteSheetFramesBuilder
## Builds a SpriteFrames resource from a folder of sprite sheets (see
## Docs/VisualStyle.md, Asset organisation).
##
## The folder holds one PNG per animation, named <name>_<anim>.png, with the
## frames in columns and one row per view, plus a spriteframes.cfg file:
##
##     [sheet]
##     cell_size=Vector2i(128, 96)
##     output="res://Scenes/Enemies/MyEnemyFrames.tres"
##
##     [walk]
##     fps=8.0
##     loop=true
##     last_frame_duration=1.0   ; optional, in frames
##
## A sheet with one row becomes the animation <anim>. A sheet with N rows becomes
## <anim>_0 to <anim>_(N-1), one per view, as EnemyVisualSprite expects. Run it from
## the editor with Classes/Editor/BuildSpriteFrames.gd.

const CONFIG_FILE: String = "spriteframes.cfg"
const SHEET_SECTION: String = "sheet"


## Builds the SpriteFrames described by folder/spriteframes.cfg and saves it to
## the config's output path, replacing any existing file.
static func build(folder: String) -> Error:
	var config := ConfigFile.new()
	var err: Error = config.load(folder.path_join(CONFIG_FILE))
	if err != OK:
		push_error("SpriteSheetFramesBuilder: can't read %s (%s)" % [
			folder.path_join(CONFIG_FILE), error_string(err)])
		return err
	var cell_size: Vector2i = config.get_value(SHEET_SECTION, "cell_size", Vector2i.ZERO)
	var output: String = config.get_value(SHEET_SECTION, "output", "")
	if cell_size.x <= 0 or cell_size.y <= 0 or output.is_empty():
		push_error("SpriteSheetFramesBuilder: [sheet] needs cell_size and output in %s" % folder)
		return ERR_INVALID_DATA

	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for anim: String in config.get_sections():
		if anim == SHEET_SECTION:
			continue
		err = _add_sheet(frames, folder, anim, cell_size, config)
		if err != OK:
			return err

	err = ResourceSaver.save(frames, output)
	if err != OK:
		push_error("SpriteSheetFramesBuilder: can't save %s (%s)" % [output, error_string(err)])
	return err


static func _add_sheet(
		frames: SpriteFrames, folder: String, anim: String, cell_size: Vector2i,
		config: ConfigFile) -> Error:
	var sheet_path: String = _find_sheet(folder, anim)
	if sheet_path.is_empty():
		push_error("SpriteSheetFramesBuilder: no single *_%s.png in %s" % [anim, folder])
		return ERR_FILE_NOT_FOUND
	var texture := load(sheet_path) as Texture2D
	if not texture:
		push_error("SpriteSheetFramesBuilder: can't load %s" % sheet_path)
		return ERR_CANT_OPEN
	var size := Vector2i(texture.get_size())
	if size.x % cell_size.x != 0 or size.y % cell_size.y != 0:
		push_error("SpriteSheetFramesBuilder: %s (%s) isn't a whole number of %s cells" % [
			sheet_path, size, cell_size])
		return ERR_INVALID_DATA

	@warning_ignore("integer_division")
	var columns: int = size.x / cell_size.x
	@warning_ignore("integer_division")
	var rows: int = size.y / cell_size.y
	var fps: float = config.get_value(anim, "fps", 5.0)
	var loop: bool = config.get_value(anim, "loop", false)
	var last_duration: float = config.get_value(anim, "last_frame_duration", 1.0)
	for row: int in rows:
		var anim_name := StringName(anim if rows == 1 else "%s_%d" % [anim, row])
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, fps)
		frames.set_animation_loop(anim_name, loop)
		for column: int in columns:
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(Vector2(column * cell_size.x, row * cell_size.y), Vector2(cell_size))
			# Stops neighbouring cells bleeding in at the edges.
			atlas.filter_clip = true
			var duration: float = last_duration if column == columns - 1 else 1.0
			frames.add_frame(anim_name, atlas, duration)
	return OK


## Returns the one PNG in folder whose name ends in _<anim>.png, or "" if there
## isn't exactly one.
static func _find_sheet(folder: String, anim: String) -> String:
	var found: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with("_%s.png" % anim):
			found.append(folder.path_join(file))
	return found[0] if found.size() == 1 else ""
