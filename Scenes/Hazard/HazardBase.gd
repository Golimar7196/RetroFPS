extends Node3D

const HAZARD_HIT: int = 1000

func _on_area_3d_area_entered(area: Area3D) -> void:
	if area is HitBox: area.take_hit(HAZARD_HIT)
