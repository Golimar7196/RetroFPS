class_name EnemyVisualAnimationTree
extends EnemyVisual
## EnemyVisual for the 3D enemies. Wraps the enemy's existing AnimationTree
## without changing it.
##
## The tree's root state machine holds Idle, Walking, Hurt, Death and an "Attack"
## sub-state machine that holds Melee, Shoot and Throw. Attack animations travel
## to "Attack" first, then to the animation inside it.

const ROOT_PLAYBACK: String = "parameters/playback"
const ATTACK_STATE: StringName = &"Attack"
const ATTACK_PLAYBACK: String = "parameters/Attack/playback"
const SPEED_SCALE_PARAM: String = "parameters/%s/Speed/scale"
const ATTACK_SPEED_SCALE_PARAM: String = "parameters/Attack/%s/Speed/scale"

@export var animation_tree: AnimationTree

var _root_sm: AnimationNodeStateMachine
var _attack_sm: AnimationNodeStateMachine
var _tree_sm: AnimationNodeStateMachinePlayback
var _tree_sm_attack: AnimationNodeStateMachinePlayback


func _ready() -> void:
	if not animation_tree:
		push_error("%s: animation_tree is not assigned" % get_path())
		return
	_root_sm = animation_tree.tree_root as AnimationNodeStateMachine
	if _root_sm and _root_sm.has_node(ATTACK_STATE):
		_attack_sm = _root_sm.get_node(ATTACK_STATE) as AnimationNodeStateMachine
	_tree_sm = animation_tree[ROOT_PLAYBACK]
	_tree_sm_attack = animation_tree[ATTACK_PLAYBACK]
	animation_tree.animation_finished.connect(_on_animation_tree_animation_finished)


func play(anim: StringName, restart_if_current: bool = false) -> void:
	if _is_attack(anim):
		current_animation = anim
		_tree_sm.travel(ATTACK_STATE)
		if restart_if_current and _tree_sm_attack.get_current_node() == anim:
			_tree_sm_attack.start(anim)
		else:
			_tree_sm_attack.travel(anim)
	elif _root_sm and _root_sm.has_node(anim) and anim != ATTACK_STATE:
		current_animation = anim
		_tree_sm.travel(anim)
	else:
		push_warning("%s: unknown animation '%s'" % [get_path(), anim])


func set_speed_scale(anim: StringName, speed_scale: float) -> void:
	var param: String = (ATTACK_SPEED_SCALE_PARAM if _is_attack(anim) else SPEED_SCALE_PARAM) % anim
	if animation_tree.get(param) == null:
		push_warning("%s: no speed scale parameter '%s'" % [get_path(), param])
		return
	animation_tree.set(param, speed_scale)


func _is_attack(anim: StringName) -> bool:
	return _attack_sm != null and _attack_sm.has_node(anim)


func _on_animation_tree_animation_finished(anim_name: StringName) -> void:
	animation_finished.emit(anim_name)
