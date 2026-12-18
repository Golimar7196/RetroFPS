class_name EnemyVisualSprite
extends EnemyVisual
## EnemyVisual for sprite enemies. Plays the enemy's animations on an
## AnimatedSprite3D, drawn from 1, 5 or 8 viewing directions.
##
## The sprite must be a direct child of the enemy and set as EnemyBase.visuals,
## so that it survives disable_all() and stays on its last frame as the corpse.
##
## Directional animations are named <anim>_<view> in the SpriteFrames (walk_0 to
## walk_4). Directions are named by the viewer's position round the enemy, starting
## in front of it: 0 Front, 1 Front/Left, 2 Left, 3 Back/Left, 4 Back, 5 Back/Right,
## 6 Right, 7 Front/Right. "Left" means the viewer has moved to their own left round
## the enemy, so drawn views 1 to 3 show it facing screen-right. With 5 views,
## directions 5, 6 and 7 mirror views 3, 2 and 1. An animation with no directional
## versions (for example death) plays under its plain name from every direction.

const OCTANTS: int = 8
## Drawn view for each direction of a 5-view enemy (0 Front, then round through
## Front/Left, Left and Back/Left to Back). Directions 5 to 7 are mirrored.
const FIVE_VIEW_MAP: Array[int] = [0, 1, 2, 3, 4, 3, 2, 1]

## The AnimatedSprite3D that shows the enemy.
@export var sprite: AnimatedSprite3D
## Number of drawn viewing directions: 1 (the same image from every angle),
## 5 (three directions mirrored) or 8. With 1 view, flip_h is left as set in the
## Inspector. With 5 or 8 views, the adapter controls flip_h.
@export_enum("1:1", "5:5", "8:8") var view_count: int = 1
## Maps the states' animation names to the SpriteFrames animation names.
@export var animation_names: Dictionary[StringName, StringName] = {
	&"Idle": &"idle",
	&"Walking": &"walk",
	&"Hurt": &"hurt",
	&"Death": &"death",
	&"Melee": &"melee",
	&"Shoot": &"shoot",
	&"Throw": &"throw",
}

var _speed_scales: Dictionary[StringName, float] = {}
## The camera's octant around the enemy (see FIVE_VIEW_MAP).
var _octant: int = 0
## The SpriteFrames name of the current animation, before the view is added.
var _sprite_anim: StringName = &""


func _ready() -> void:
	if not sprite:
		push_error("%s: sprite is not assigned" % get_path())
		return
	sprite.animation_finished.connect(_on_sprite_animation_finished)


func _process(_delta: float) -> void:
	if view_count == 1 or not sprite or _sprite_anim == &"":
		return
	var octant: int = _get_octant()
	if octant != _octant:
		_octant = octant
		_apply_view()


func play(anim: StringName, restart_if_current: bool = false) -> void:
	if not sprite:
		return
	var sprite_anim: StringName = animation_names.get(anim, &"")
	if view_count > 1:
		_octant = _get_octant()
	var resolved: StringName = _resolve(sprite_anim)
	if not _has_frames(resolved):
		push_warning("%s: no sprite animation for '%s'" % [get_path(), anim])
		current_animation = anim
		_sprite_anim = &""
		# Freeze the old animation, so it doesn't keep playing (or finish under the new name).
		sprite.pause()
		# Report it finished, so states that wait for the end (Hurt, attacks, Death) don't hang.
		_emit_finished.call_deferred(anim)
		return
	if anim == current_animation and sprite.is_playing() and not restart_if_current:
		# _octant may have just changed above, so bring the view up to date.
		if view_count > 1:
			_apply_view()
		return
	current_animation = anim
	_sprite_anim = sprite_anim
	if view_count > 1:
		sprite.flip_h = _is_mirrored(resolved)
	sprite.speed_scale = _speed_scales.get(anim, 1.0)
	sprite.stop()
	sprite.play(resolved)


func set_speed_scale(anim: StringName, speed_scale: float) -> void:
	_speed_scales[anim] = speed_scale
	if sprite and anim == current_animation:
		sprite.speed_scale = speed_scale


## Returns the active camera's direction round the enemy, from 0 (Front) to 7
## (Front/Right).
func _get_octant() -> int:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not camera:
		return _octant
	var local: Vector3 = sprite.global_transform.affine_inverse() * camera.global_position
	if is_zero_approx(local.x) and is_zero_approx(local.z):
		return _octant
	# The enemy faces -Z. Positive angles (local +X) are the viewer's Left directions
	# (1 to 3): seen from in front, the viewer has moved to their own left.
	var angle: float = atan2(local.x, -local.z)
	return wrapi(roundi(angle / (TAU / OCTANTS)), 0, OCTANTS)


func _get_view() -> int:
	match view_count:
		5:
			return FIVE_VIEW_MAP[_octant]
		8:
			return _octant
	return 0


## Returns the directional animation for the current view, or sprite_anim itself
## when that animation has no directional versions.
func _resolve(sprite_anim: StringName) -> StringName:
	if view_count > 1 and sprite_anim != &"":
		var directional: StringName = StringName("%s_%d" % [sprite_anim, _get_view()])
		if _has_frames(directional):
			return directional
	return sprite_anim


func _is_mirrored(resolved: StringName) -> bool:
	return view_count == 5 and _octant > 4 and resolved != _sprite_anim


## Switches the current animation to the current view, keeping its frame and progress.
func _apply_view() -> void:
	var resolved: StringName = _resolve(_sprite_anim)
	if not _has_frames(resolved):
		# This view is missing and there is no plain animation to fall back on
		# (for example view_count is higher than the sheet's rows). Keep the old view.
		push_warning("%s: no sprite animation '%s_%d' or '%s'" % [
			get_path(), _sprite_anim, _get_view(), _sprite_anim])
		return
	sprite.flip_h = _is_mirrored(resolved)
	if resolved == sprite.animation:
		return
	var frame: int = mini(sprite.frame, sprite.sprite_frames.get_frame_count(resolved) - 1)
	var progress: float = sprite.frame_progress
	if sprite.is_playing():
		sprite.play(resolved)
	else:
		# A finished one-shot animation: change the image without playing it again.
		sprite.animation = resolved
	sprite.set_frame_and_progress(frame, progress)


func _has_frames(sprite_anim: StringName) -> bool:
	return (
		sprite_anim != &""
		and sprite.sprite_frames != null
		and sprite.sprite_frames.has_animation(sprite_anim)
		and sprite.sprite_frames.get_frame_count(sprite_anim) > 0
	)


func _emit_finished(anim: StringName) -> void:
	animation_finished.emit(anim)


func _on_sprite_animation_finished() -> void:
	animation_finished.emit(current_animation)
