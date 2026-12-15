class_name WeaponBase
extends Node3D

const WEAPON_SWAP = preload("uid://bu2bqxecagk2")
const EMPTY_WEAPON = preload("uid://dth6dckw4iej")
const SWAP_TIME: float = 0.4

enum WeaponType { Grenade, Pistol, RocketLauncher, NailGun }

@export_group("General")
@export var weapon_type: WeaponType = WeaponType.Pistol

@export_group("Behaviour")
@export var fire_behaviour: FireBehaviour
@export var fire_rate_ms: float = 500.0

@export_group("Ammo")
@export var start_ammo: int = 25
@export var max_ammo: int = 100

@onready var muzzle: Node3D = $Muzzle
@onready var fire_sound: AudioStreamPlayer3D = $FireSound
@onready var muzzle_flash: GPUParticles3D = $MuzzleFlash
@onready var activate_sound: AudioStreamPlayer3D = $ActivateSound

var _swapping: bool = false
var _current_ammo: int = 0
var _last_fire_time: float = 0.0

func _ready() -> void:
	_current_ammo = start_ammo

func fire() -> void:
	if _swapping:
		return

	if _current_ammo <= 0:
		play_empty_sound()
		return

	if Time.get_ticks_msec() - fire_rate_ms < _last_fire_time:
		return
	
	_last_fire_time = Time.get_ticks_msec()
	fire_sound.play()
	fire_behaviour.fire(self, muzzle.global_transform)
	muzzle_flash.restart()
	_current_ammo -= 1
	SignalHub.emit_on_ammo_updated(weapon_type, _current_ammo)

func switch_in() -> void:
	_swapping = true
	play_swap_sound()
	show()

	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "rotation_degrees", Vector3(360,0,0), SWAP_TIME - 0.1)
	await get_tree().create_timer(SWAP_TIME, false).timeout
	rotation_degrees = Vector3.ZERO
	_swapping = false
	SignalHub.emit_on_ammo_updated(weapon_type, _current_ammo)

func switch_out() -> void:
	hide()

func add_ammo(amount: int):
	_current_ammo += amount
	_current_ammo = clampi(_current_ammo, 0, max_ammo)
	SignalHub.emit_on_ammo_updated(weapon_type, _current_ammo)

func play_swap_sound() -> void:
	activate_sound.stream = WEAPON_SWAP
	activate_sound.play()

func play_empty_sound() -> void:
	activate_sound.stream = EMPTY_WEAPON
	activate_sound.play()
