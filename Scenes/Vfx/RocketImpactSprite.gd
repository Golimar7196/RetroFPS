class_name RocketImpactSprite
extends AnimatedSprite3D
## Pooled sprite version of RocketImpact. Implements the ObjectPool contract
## (pool_is_ready / pool_activate) and hides itself when its animation ends.

const ANIM_EXPLODE: StringName = &"explode"

var _done: bool = true


func _ready() -> void:
	hide()
	animation_finished.connect(_on_animation_finished)


func pool_is_ready() -> bool:
	return _done


func pool_activate(p_pos: Vector3) -> void:
	_done = false
	global_position = p_pos
	show()
	stop()
	play(ANIM_EXPLODE)


func _on_animation_finished() -> void:
	hide()
	_done = true
