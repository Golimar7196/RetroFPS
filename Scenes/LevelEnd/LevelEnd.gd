extends Node3D

@onready var label: Label = $CanvasLayer/Label

var allowed: bool = false

func _enter_tree() -> void:
	SignalHub.on_rune_collected.connect(on_rune_collected)
	
func on_rune_collected() -> void:
	allowed = true

func _on_area_3d_body_entered(body: Node3D) -> void:
	if !body is Player:
		return
	
	label.show()
	if allowed:
		label.text = "Blaster Master!"
		get_tree().paused = true
	else:
		await get_tree().create_timer(2.0).timeout
		label.hide()
