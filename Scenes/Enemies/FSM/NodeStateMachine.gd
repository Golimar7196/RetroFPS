class_name NodeStateMachine
extends Node

@export var enemy: EnemyBase
@export var initial_state_path: NodePath

var _states: Dictionary[String, EnemyStateNode] = {}
var _current: EnemyStateNode
var _locked: bool = false
var _death_state: EnemyStateNode

func _ready() -> void:
	register_child_states()
	call_deferred("late_setup")

func late_setup() -> void:
	start_initial_state()
	connect_signals()

func connect_signals() -> void:
	enemy.enemy_hit.connect(on_enemy_hit)
	enemy.animation_visual.animation_finished.connect(animation_finished)
	enemy.enemy_died.connect(on_enemy_died)

func register_child_states() -> void:
	_states.clear()
	for child in get_children():
		if child is EnemyStateNode:
			_states[child.name] = child
			if child is EnemyStateNodeDeath: 
					_death_state = child
					#print("Found death")
			child.set_machine(self)
			#print("register_child_states(): ", child.name)

func start_initial_state() -> void:
	if !initial_state_path.is_empty():
		var n: Node = get_node_or_null(initial_state_path)
		if n is EnemyStateNode: 
			change_to_state(n)
		else:
			push_error("initial_state_path invalid!")
	else:
		push_error("initial_state_path.is_empty()!")
	
func change_to_state(next: EnemyStateNode) -> void:
	if _current == next: return
	if _locked: return
	if _current: _current.exit_state()
	_current = next
	_current.enter_state()
	if _current == _death_state: _locked = true

func on_enemy_died() -> void:
	if _death_state: change_to_state(_death_state)

func on_enemy_hit(accumulated_damage: int) -> void:
	# below changed from enemy_hit to on_enemy_hit as was causing an issue when connecting the signals
	if _current: _current.on_enemy_hit(accumulated_damage)

func update(delta: float) -> void:
	if _current: _current.update_state(delta)

func animation_finished(anim_name: String) -> void:
	if _current: _current.animation_finished(anim_name)