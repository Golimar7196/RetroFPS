class_name WeaponBox
extends Area3D

@export var weapon_type: WeaponBase.WeaponType = WeaponBase.WeaponType.Pistol

@onready var pistol: Node3D = $Pivot/Pistol2
@onready var nail_gun: Node3D = $Pivot/NailGun2
@onready var grenade_launcher: Node3D = $Pivot/GrenadeLauncher2
@onready var rocket_launcher: Node3D = $Pivot/RocketLauncher2
@onready var pivot: Node3D = $Pivot

func _ready() -> void:
    for c in pivot.get_children():
        c.hide()
    match weapon_type:
        WeaponBase.WeaponType.Pistol:
            pistol.show()
        WeaponBase.WeaponType.NailGun:
            nail_gun.show()
        WeaponBase.WeaponType.Grenade:
            grenade_launcher.show()
        WeaponBase.WeaponType.RocketLauncher:
            rocket_launcher.show()

func _on_body_entered(body: Node3D) -> void:
    if body is Player:
        body.activate_weapon(weapon_type)
        SignalHub.emit_on_play_sound(GameUtils.SoundType.AmmoPickUp)
        queue_free()
