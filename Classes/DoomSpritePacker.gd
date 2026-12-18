class_name DoomSpritePacker
## Packs Doom-format sprite frames (for example Freedoom's) into the sheets that
## SpriteSheetFramesBuilder reads (see Docs/VisualStyle.md, Doom-format sprites).
##
## Doom frames are separate PNGs named <prefix><frame><rotation>.png (possa1.png is
## frame A seen from rotation 1), with a grAb chunk holding the sprite's origin. A
## lump such as trooa2a8.png is drawn for rotation 2 and mirrored for rotation 8.
## Rotation 0 means the same image from every angle.
##
## The target folder holds a doomsprites.cfg:
##
##     [source]
##     folder="res://Assets/freedoom"
##     prefix="poss"
##     name="freedoomzombie"
##     cell_size=Vector2i(96, 64)
##     origin=Vector2i(48, 60)   ; where each frame's grAb origin lands in its cell
##
##     [walk]
##     frames="ABCD"
##     views=8                   ; 1, 5 or 8
##
## Each animation becomes <name>_<anim>.png in the target folder: one column per
## frame and one row per view, in RetroFPS view order (0 Front, 1 Front/Left ...).
## The source folder is only read. Run it from the editor with
## Classes/Editor/PackDoomSprites.gd, then build the SpriteFrames as usual.

const CONFIG_FILE: String = "doomsprites.cfg"
const SOURCE_SECTION: String = "source"
const ROTATIONS: int = 8


## Packs every animation described by folder/doomsprites.cfg into sheets in folder,
## replacing existing sheets. Stops at the first problem and reports it.
static func pack(folder: String) -> Error:
	var config := ConfigFile.new()
	var err: Error = config.load(folder.path_join(CONFIG_FILE))
	if err != OK:
		push_error("DoomSpritePacker: can't read %s (%s)" % [
			folder.path_join(CONFIG_FILE), error_string(err)])
		return err
	var source: String = config.get_value(SOURCE_SECTION, "folder", "")
	var prefix: String = String(config.get_value(SOURCE_SECTION, "prefix", "")).to_lower()
	var sheet_name: String = config.get_value(SOURCE_SECTION, "name", "")
	var cell_size: Vector2i = config.get_value(SOURCE_SECTION, "cell_size", Vector2i.ZERO)
	var origin: Vector2i = config.get_value(SOURCE_SECTION, "origin", Vector2i(-1, -1))
	if source.is_empty() or prefix.length() != 4 or sheet_name.is_empty() \
			or cell_size.x <= 0 or cell_size.y <= 0 or origin.x < 0 or origin.y < 0:
		push_error("DoomSpritePacker: [source] needs folder, a 4-letter prefix, name, " +
			"cell_size and origin in %s" % folder.path_join(CONFIG_FILE))
		return ERR_INVALID_DATA
	if folder.simplify_path() == source.simplify_path():
		push_error("DoomSpritePacker: won't write sheets into the source folder %s" % source)
		return ERR_INVALID_PARAMETER

	var lumps: Dictionary[String, Dictionary] = index_lumps(source, prefix)
	if lumps.is_empty():
		push_error("DoomSpritePacker: no %s*.png lumps in %s" % [prefix, source])
		return ERR_FILE_NOT_FOUND

	for anim: String in config.get_sections():
		if anim == SOURCE_SECTION:
			continue
		var frames: String = String(config.get_value(anim, "frames", "")).to_lower()
		var views: int = config.get_value(anim, "views", 1)
		if frames.is_empty() or views not in [1, 5, 8]:
			push_error("DoomSpritePacker: [%s] needs frames and views of 1, 5 or 8" % anim)
			return ERR_INVALID_DATA
		var sheet := Image.create_empty(
				frames.length() * cell_size.x, views * cell_size.y, false, Image.FORMAT_RGBA8)
		for view: int in views:
			for column: int in frames.length():
				var cell := Vector2i(column * cell_size.x, view * cell_size.y)
				err = _blit_frame(sheet, cell, cell_size, origin, lumps,
						frames[column], view, views, prefix)
				if err != OK:
					return err
		var out_path: String = folder.path_join("%s_%s.png" % [sheet_name, anim])
		err = sheet.save_png(ProjectSettings.globalize_path(out_path))
		if err != OK:
			push_error("DoomSpritePacker: can't save %s (%s)" % [out_path, error_string(err)])
			return err
	return OK


## Returns the Doom rotation (1-8) drawn for a RetroFPS view (0 Front, 1 Front/Left,
## round to 7 Front/Right; see Docs/VisualStyle.md). Doom rotation 1 is the front,
## and its rotations 2-4 show the side RetroFPS calls Right.
static func rotation_for_view(view: int) -> int:
	return ((ROTATIONS - view) % ROTATIONS) + 1


## Maps "<frame><rotation>" (for example "a1") to {path, flip} for every lump in
## source whose name starts with prefix. The second half of a paired lump name
## (a8 in trooa2a8) is the mirrored one.
static func index_lumps(source: String, prefix: String) -> Dictionary[String, Dictionary]:
	var lumps: Dictionary[String, Dictionary] = {}
	for file: String in DirAccess.get_files_at(source):
		var lower: String = file.to_lower()
		if not lower.ends_with(".png") or not lower.begins_with(prefix):
			continue
		var tail: String = lower.get_basename().substr(prefix.length())
		var path: String = source.path_join(file)
		if tail.length() >= 2:
			lumps[tail.substr(0, 2)] = {"path": path, "flip": false}
		if tail.length() == 4:
			lumps[tail.substr(2, 2)] = {"path": path, "flip": true}
	return lumps


## Returns a PNG's grAb origin (the Doom sprite offset) as a Vector2i, or null if
## it has none. Offsets can be negative (first-person weapon frames often are).
static func read_grab(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return null
	file.big_endian = true
	file.seek(8) # Skip the PNG signature.
	while file.get_position() + 8 <= file.get_length():
		var length: int = file.get_32()
		var type: String = file.get_buffer(4).get_string_from_ascii()
		if type == "grAb" and length >= 8:
			return Vector2i(_signed_32(file.get_32()), _signed_32(file.get_32()))
		if type == "IEND":
			break
		file.seek(file.get_position() + length + 4) # Chunk data, then its CRC.
	return null


static func _blit_frame(
		sheet: Image, cell: Vector2i, cell_size: Vector2i, origin: Vector2i,
		lumps: Dictionary[String, Dictionary], frame: String, view: int, views: int,
		prefix: String) -> Error:
	var key: String = frame + ("0" if views == 1 else str(rotation_for_view(view)))
	if not lumps.has(key):
		# A rotation-0 lump serves every view.
		key = frame + "0"
	if not lumps.has(key) and views == 1:
		# A one-view animation of a rotated frame uses its front view.
		key = frame + "1"
	if not lumps.has(key):
		push_error("DoomSpritePacker: no lump for %s frame %s, view %d" % [
			prefix, frame.to_upper(), view])
		return ERR_FILE_NOT_FOUND
	var path: String = lumps[key]["path"]
	var found: Variant = read_grab(path)
	if found == null:
		push_error("DoomSpritePacker: %s has no grAb origin" % path)
		return ERR_INVALID_DATA
	var grab: Vector2i = found
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	if not image:
		push_error("DoomSpritePacker: can't load %s" % path)
		return ERR_CANT_OPEN
	image.convert(Image.FORMAT_RGBA8)
	if lumps[key]["flip"]:
		# The origin is mirrored with the image, so the body stays on the cell's
		# centre column, as RetroFPS's own flip_h does. (Vanilla Doom may keep the
		# unmirrored offset; check this on the first paired-lump sprite packed.)
		image.flip_x()
		grab.x = image.get_width() - grab.x
	var dest: Vector2i = origin - grab
	var size: Vector2i = image.get_size()
	if dest.x < 0 or dest.y < 0 or dest.x + size.x > cell_size.x or dest.y + size.y > cell_size.y:
		push_error("DoomSpritePacker: %s (%s, origin %s) doesn't fit a %s cell at origin %s" % [
			path, size, grab, cell_size, origin])
		return ERR_INVALID_DATA
	sheet.blit_rect(image, Rect2i(Vector2i.ZERO, size), cell + dest)
	return OK


static func _signed_32(value: int) -> int:
	return value - 0x100000000 if value >= 0x80000000 else value
