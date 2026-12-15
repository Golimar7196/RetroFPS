class_name EnemyStateNodeThrow
extends EnemyStateNodeAttackBase

func _do_action() -> void:
    _enemy.throw_at_player()

func _enter_attack_animation() -> void:
    _enemy.animation_visual.play(&"Throw")