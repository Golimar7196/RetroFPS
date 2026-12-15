class_name EnemyStateNodeWalking
extends EnemyStateNode

@export var to_idle: NodePath
@export var to_hurt: NodePath
@export var to_melee: NodePath
@export var to_shoot_throw: NodePath
@export var hit_threshold: int = 25

func enter_state() -> void:
	#print("enter_state():", name)
	_enemy.animation_visual.play(&"Walking")
	_enemy.play_grunt_sound()
	_enemy.grunt_timer.start()
	_enemy.set_target_to_player()
	_elapsed_time = 0.0

func update_state(delta: float) -> void:
	_elapsed_time += delta
	
	if _enemy.player_detected(): _enemy.set_target_to_player()

	if to_melee:
		if _elapsed_time > _enemy.melee_interval and _enemy.can_melee():
			transition_to_path(to_melee)
			return

	if to_shoot_throw:
		if _elapsed_time > _enemy.shoot_interval:
			transition_to_path(to_shoot_throw)
			return

	if _enemy.nav_agent.is_navigation_finished() and !_enemy.player_detected():
		transition_to_path(to_idle)
	elif _enemy.can_nav():
		var npp: Vector3 = _enemy.nav_agent.get_next_path_position()
		_enemy.velocity = _enemy.global_position.direction_to(npp) * _enemy.speed
		_enemy.safe_look_at(npp)

func exit_state() -> void:
	#print("exist_state():", name)
	_enemy.grunt_timer.stop()

func on_enemy_hit(accumulated_damage: int) -> void:
	if accumulated_damage > hit_threshold:
		transition_to_path(to_hurt)
