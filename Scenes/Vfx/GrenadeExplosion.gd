extends Node3D

@onready var gpu_particles_3d: GPUParticles3D = $GPUParticles3D
@onready var sound: AudioStreamPlayer3D = $Sound

var _particles_done: bool = true
var _sound_done: bool = true

func _ready() -> void:
	hide()

func pool_is_ready() -> bool: 
	return _particles_done and _sound_done


func pool_activate(p_pos: Vector3) -> void:
	show()
	_particles_done = false
	_sound_done = false
	global_position = p_pos
	gpu_particles_3d.restart()
	sound.play()


func _on_gpu_particles_3d_finished() -> void:
	hide()
	_particles_done = true


func _on_sound_finished() -> void:
	hide()
	_sound_done = true
