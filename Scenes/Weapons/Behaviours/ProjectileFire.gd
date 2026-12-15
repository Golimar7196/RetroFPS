class_name ProjectileFire
extends FireBehaviour

@export_group("Scene")
@export var projectile_scene: PackedScene

@export_group("Settings")
@export var speed := 10.0

func fire(parent: Node3D, muzzle_xform: Transform3D) -> void:
    var projectile: ProjectileBase = projectile_scene.instantiate()
    projectile.global_transform = muzzle_xform
    projectile.collision_mask = damage_collision_mask
    projectile.init(damage, speed, muzzle_xform.basis.z * -1.0)
    parent.get_tree().current_scene.add_child(projectile)