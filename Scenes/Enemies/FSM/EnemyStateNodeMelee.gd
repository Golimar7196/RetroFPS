class_name EnemyStateNodeMelee
extends EnemyStateNodeAttackBase

func update_state(delta: float) -> void:
    _enemy.velocity = Vector3.ZERO

func _enter_attack_animation() -> void:
    # Restart when Melee is already current, so back-to-back swings replay.
    _enemy.animation_visual.play(&"Melee", true)
