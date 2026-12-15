class_name EnemyStateNodeIdle
extends EnemyStateNode

@export var to_walk: NodePath

func enter_state() -> void:
    _enemy.animation_visual.play(&"Idle")
    #print("Entered State Node", name)

func update_state(_delta: float) -> void:
    _enemy.velocity = Vector3.ZERO
    if _enemy.player_detected(): transition_to_path(to_walk)

func on_enemy_hit(accumulated_damage: int) -> void:
    pass
    #print("Idle on_enemy_hit: ", accumulated_damage)