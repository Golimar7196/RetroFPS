class_name EnemyStateNodeShoot
extends EnemyStateNodeAttackBase

func _do_action() -> void:
    _enemy.shoot_at_player()

func _enter_attack_animation() -> void:
    _enemy.animation_visual.play(&"Shoot")