class_name EnemyStateNodeHurt
extends EnemyStateNode

@export var to_idle: NodePath

func enter_state() -> void:
    _enemy.animation_visual.play(&"Hurt")
    _enemy.grunt_timer.stop()
    _enemy.play_pain_sound()
    _enemy.accumulated_damage = 0
    print("Entered State Node:", name)

func animation_finished(_anim_name: String) -> void:
    transition_to_path(to_idle)
