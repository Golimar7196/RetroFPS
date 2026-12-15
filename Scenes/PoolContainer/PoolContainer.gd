extends Node3D

const SoundsDict: Dictionary [GameUtils.SoundType, AudioStream] = {
	GameUtils.SoundType.AmmoPickUp: preload("res://Assets/Sounds/SoundEffects/AmmoCollect.wav"),
	GameUtils.SoundType.HealthBoost: preload("res://Assets/Sounds/SoundEffects/523655__powerup.wav")
}

@onready var sounds: AudioStreamPlayer = $Sounds

func _ready() -> void:
	SignalHub.on_play_sound.connect(_on_play_sound)
	await get_tree().process_frame
	ObjectPool.init_pools(self)

func _on_play_sound(key: GameUtils.SoundType) -> void:
	if !SoundsDict.has(key): return
	sounds.stop()
	sounds.stream = SoundsDict[key]
	sounds.play()
