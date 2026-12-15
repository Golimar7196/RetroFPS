extends Node3D

@onready var label3d: Label3D = $Label3D
@onready var hit_box: HitBox = $HitBox
@onready var mesh_instance: MeshInstance3D = $MeshInstance3D

func _ready() -> void:
    set_health()

func set_health() -> void:
    label3d.text = str(hit_box.get_health())

func _on_hit_box_hit(damage_taken: int) -> void:
    set_health()

func _on_hit_box_died() -> void:
    label3d.text = "Dead"
    mesh_instance.hide()
