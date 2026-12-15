extends VBoxContainer

const PISTOL = preload("uid://3gbt5q7ol8ar")
const NAIL_GUN = preload("uid://hddtp5msu6rs")
const GRENADE_LAUNCHER = preload("uid://bqo6hdt3yyfdb")
const ROCKET_LAUNCHER = preload("uid://bhjur5vxxlntm")

@export var weapon_type: WeaponBase.WeaponType = WeaponBase.WeaponType.Pistol

@onready var image: TextureRect = $Image
@onready var ammo_label: Label = $AmmoLabel

func _ready() -> void:
	match weapon_type:
		WeaponBase.WeaponType.Pistol: image.texture = PISTOL
		WeaponBase.WeaponType.NailGun: image.texture = NAIL_GUN
		WeaponBase.WeaponType.Grenade: image.texture = GRENADE_LAUNCHER
		WeaponBase.WeaponType.RocketLauncher: image.texture = ROCKET_LAUNCHER

func _enter_tree() -> void:
	SignalHub.on_ammo_updated.connect(on_ammo_updated)

func on_ammo_updated(wt: WeaponBase.WeaponType, amount: int) -> void:
	if wt == weapon_type:
		image.self_modulate = Color(1,1,1,1)
		ammo_label.text = str(amount)
		ammo_label.show()
		
