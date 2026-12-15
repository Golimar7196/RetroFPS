class_name EnemyStateNodeDeath
extends EnemyStateNode

func enter_state() -> void:
    _enemy.animation_visual.play(&"Death")
    _enemy.grunt_timer.stop()
    _enemy.play_death_sound()
    GameUtils.toggle_area3d(_enemy.hit_box, false, false)
    print("Entered state node ", name)

func animation_finished(anim_name: String) -> void:
    if anim_name == "Death":
        _enemy.call_deferred("disable_all")