class_name HealthPickUpBase
extends Area3D

@export var bonus: int = 25

var _collected: bool = false


func _enter_tree() -> void:
    SignalHub.on_player_health_changed.connect(_on_player_health_changed)


func _on_body_entered(body: Node3D) -> void:
    if body is Player:
        _try_collect(body)


# Fires whenever the player's health changes, e.g. after taking damage.
func _on_player_health_changed(_health: int) -> void:
    if _collected:
        return
    for body in get_overlapping_bodies():
        if body is Player:
            _try_collect(body)
            return


func _try_collect(player: Player) -> void:
    if _collected or player.is_full_health():
        return
    _collected = true
    hide()
    GameUtils.toggle_area3d(self, false, false)
    SignalHub.emit_on_player_health_bonus(bonus)
    queue_free()