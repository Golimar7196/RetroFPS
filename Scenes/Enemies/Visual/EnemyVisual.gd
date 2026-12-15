class_name EnemyVisual
extends Node3D
## Interface between enemy gameplay (EnemyBase, NodeStateMachine and its states)
## and whatever draws the enemy. States ask for animations by name, and listen
## for animation_finished. They never touch the visual nodes directly.
##
## Subclasses override play() and set_speed_scale(), keep current_animation up to
## date, and emit animation_finished when a non-looping animation ends. See
## EnemyVisualAnimationTree for the 3D (AnimationTree) implementation.
##
## Animation names used by the enemy states: Idle, Walking, Hurt, Death, Melee,
## Shoot, Throw.

## Emitted when an animation finishes. anim_name is the finished animation's name.
signal animation_finished(anim_name: StringName)

## The animation most recently requested through play(). Shown in the debug label,
## and used by EnemyVisualSprite as the name it reports in animation_finished.
var current_animation: StringName = &""


## Plays the named animation. When restart_if_current is true and that animation
## is already the current one, it restarts from the beginning instead of continuing.
func play(anim: StringName, restart_if_current: bool = false) -> void:
	push_error("%s does not override EnemyVisual.play() (%s, %s)" % [
		get_script().resource_path, anim, restart_if_current])


## Sets the playback speed multiplier of the named animation.
func set_speed_scale(anim: StringName, speed_scale: float) -> void:
	push_error("%s does not override EnemyVisual.set_speed_scale() (%s, %s)" % [
		get_script().resource_path, anim, speed_scale])
