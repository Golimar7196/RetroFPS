class_name EnemyBase
extends CharacterBody3D

signal enemy_died
signal enemy_hit(accumulated_damage: int)

const WALKING_SPEED_SCALE_PARAM: String = "parameters/Walking/Speed/scale"
const HURT_SPEED_SCALE_PARAM: String = "parameters/Hurt/Speed/scale"
const MELEE_SPEED_SCALE_PARAM: String = "parameters/Attack/Melee/Speed/scale"
const SHOOT_SPEED_SCALE_PARAM: String = "parameters/Attack/Shoot/Speed/scale"
const THROW_SPEED_SCALE_PARAM: String = "parameters/Attack/Throw/Speed/scale"
# FALL_SOUND should really be an export variable on the EnemyStateNodeDeath?
const FALL_SOUND = preload("uid://bt2bl3eoadrna")

@export_group("Movement")
@export var speed: float = 2.2
@export var walk_speed_scale: float = 1.5
@export var throw_speed_scale: float = 1.5
@export var shoot_speed_scale: float = 1.5
@export var melee_speed_scale: float = 1.5
@export var hurt_speed_scale: float = 1.0
@export var path_offset: float = 0.5
@export var nav_minimum_dist: float = 0.5

@export_group("Shooting")
@export var fire_behaviour: FireBehaviour
@export var shoot_interval: float = 3.0
@export var shoot_accuracy: float = 0.7
@export var shoot_damage: int = 5
@export var melee_damage: int = 20
@export var melee_distance: float = 1.5
@export var melee_interval: float = 0.5

@export_group("Sounds")
@export var death_sound: AudioStream
@export var grunt_sound: AudioStream
@export var pain_sound: AudioStream
@export var shoot_sound: AudioStream

@export_group("Misc")
@export var visuals: Node3D
@export var melee_area: Area3D

@onready var animation_tree: AnimationTree = $AnimationTree
@onready var tree_sm: AnimationNodeStateMachinePlayback = animation_tree["parameters/playback"]
@onready var tree_sm_attack: AnimationNodeStateMachinePlayback = animation_tree["parameters/Attack/playback"]
@onready var nav_agent: NavigationAgent3D = $NavAgent
@onready var player_detect: RayCast3D = $PlayerDetect
@onready var hit_box: HitBox = $HitBox
@onready var sound_effects: AudioStreamPlayer3D = $SoundEffects
@onready var player_ref: PlayerRef = $PlayerRef
@onready var grunt_timer: Timer = $GruntTimer
@onready var state_machine: NodeStateMachine = $NodeStateMachine
@onready var throw_point: Marker3D = $ThrowPoint

@onready var label: Label = $CanvasLayer/Label

var accumulated_damage: int = 0:
	set(v):
		accumulated_damage = max(0, v)
	get: return accumulated_damage

func _ready() -> void:		
	#tree_sm.travel("Walking")
	nav_agent.path_height_offset = path_offset
	GameUtils.randomize_timer(grunt_timer, 3.0)
	animation_tree[WALKING_SPEED_SCALE_PARAM] = walk_speed_scale
	animation_tree[THROW_SPEED_SCALE_PARAM] = throw_speed_scale
	animation_tree[MELEE_SPEED_SCALE_PARAM] = melee_speed_scale
	animation_tree[SHOOT_SPEED_SCALE_PARAM] = shoot_speed_scale
	animation_tree[HURT_SPEED_SCALE_PARAM] = hurt_speed_scale

func can_melee() -> bool:
	return player_detected() and player_ref.player_less_than_distance(global_position, melee_distance)

func player_detected() -> bool:
	return player_detect.is_colliding() and player_detect.get_collider() is Player

func set_target_to_player() -> void:
	nav_agent.target_position = player_ref.player_pos

func can_nav() -> bool:
	return !player_ref.player_less_than_distance(global_position, nav_minimum_dist)

func safe_look_at(target: Vector3) -> void:
	target.y = global_position.y
	if (target - global_position).is_equal_approx(Vector3.ZERO):
		return
	look_at(target)
	
func turn_to_player() -> void:
	if player_detected(): safe_look_at(player_ref.player_pos)

func _physics_process(delta: float) -> void:
	player_detect.look_at(player_ref.player_pos)
	state_machine.update(delta)
	move_and_slide()

	#if player_detected():
	#	safe_look_at(player_ref.player_pos)

	var s = "player_detected:%s\n" % player_detected()
	s += "health:%d\n" % hit_box.get_health()
	s += "tree_sm:%s\n" % tree_sm.get_current_node()
	s += "tree_sm_att:%s\n" % tree_sm_attack.get_current_node()
	label.text = s


func play_effect(s: AudioStream) -> void:
	sound_effects.stop()
	sound_effects.stream = s
	sound_effects.play()


func play_death_sound() -> void:
	play_effect(death_sound)
	sound_effects.finished.connect(_death_sound_done)


func play_grunt_sound() -> void:
	play_effect(grunt_sound)


func play_pain_sound() -> void:
	play_effect(pain_sound)


func play_shoot_sound() -> void:
	play_effect(shoot_sound)

func throw_at_player() -> void:
	if player_detected():
		if fire_behaviour and fire_behaviour is ThrowableFire:
			fire_behaviour.fire(self, throw_point.global_transform)

func shoot_at_player() -> void:
	if player_detected():
		play_shoot_sound()
		SignalHub.emit_on_player_shot(shoot_damage, shoot_accuracy)

func disable_all() -> void:
	set_physics_process(false)
	for c in get_children():
		if c == visuals: continue
		remove_child(c)
		c.queue_free()
	if melee_area:
		melee_area.queue_free()

func _on_hit_box_died() -> void:
	#print("DIED")
	enemy_died.emit()

func _on_hit_box_hit(damage_taken: int) -> void:
	#print("damage_taken: ", damage_taken)
	accumulated_damage += damage_taken
	#print("accumulated_damage: ", accumulated_damage)
	enemy_hit.emit(accumulated_damage)


func _on_accumulated_damage_timer_timeout() -> void:
	accumulated_damage = 0


func _on_grunt_timer_timeout() -> void:
	if !sound_effects.playing:
		play_grunt_sound()
		GameUtils.randomize_timer(grunt_timer, 3.0)

func _death_sound_done() -> void:
	sound_effects.stream = FALL_SOUND
	sound_effects.play()

func _on_melee_hit_area_entered(area: Area3D) -> void:
	if area is HitBox: 
		area.take_hit(melee_damage)
