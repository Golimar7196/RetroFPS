class_name EnemyVisualSprite
extends EnemyVisual
## EnemyVisual for sprite enemies. Plays the enemy's animations on an
## AnimatedSprite3D, showing a single direction (the front).
##
## The sprite must be a direct child of the enemy and set as EnemyBase.visuals,
## so that it survives disable_all() and stays on its last frame as the corpse.

## The AnimatedSprite3D that shows the enemy.
@export var sprite: AnimatedSprite3D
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


func _ready() -> void:
	if not sprite:
		push_error("%s: sprite is not assigned" % get_path())
		return
	sprite.animation_finished.connect(_on_sprite_animation_finished)


func play(anim: StringName, restart_if_current: bool = false) -> void:
	if not sprite:
		return
	var sprite_anim: StringName = animation_names.get(anim, &"")
	if not _has_frames(sprite_anim):
		push_warning("%s: no sprite animation for '%s'" % [get_path(), anim])
		current_animation = anim
		# Freeze the old animation, so it doesn't keep playing (or finish under the new name).
		sprite.pause()
		# Report it finished, so states that wait for the end (Hurt, attacks, Death) don't hang.
		_emit_finished.call_deferred(anim)
		return
	if anim == current_animation and sprite.is_playing() and not restart_if_current:
		return
	current_animation = anim
	sprite.speed_scale = _speed_scales.get(anim, 1.0)
	sprite.stop()
	sprite.play(sprite_anim)


func set_speed_scale(anim: StringName, speed_scale: float) -> void:
	_speed_scales[anim] = speed_scale
	if sprite and anim == current_animation:
		sprite.speed_scale = speed_scale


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
