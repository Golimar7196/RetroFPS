extends CharacterBody3D


class_name Player


const GROUP_NAME: String = "Player"


@export var speed = 5.0
@export var jump_speed = 15
@export var sensitivity: float = 0.0012
#@export var gravity: float = -30.0
@export var stop_weight: int = 6

@export_group("Movement")
@export var look_sensitivity: float = 0.006
@export var controller_look_sensitivity: float = 0.05
@export var walk_speed: float = 7.0
@export var run_speed: float = 8.5
@export var ground_acceleration: float = 14.0
@export var ground_deceleration: float = 10.0
@export var ground_friction: float = 6.0


@export_group("Air Control")
@export var jump_velocity: float = 6.0
@export var auto_bhop: bool = true
@export var gravity: float = 12.0
@export var air_cap: float = 0.85
@export var air_acceleration: float = 800.0
@export var air_move_speed: float = 500.0

const CONCRETE_FOOTSTEPS_LOOP = preload("res://Assets/Sounds/SoundEffects/concrete-footsteps-6752.wav")
const CONCRETE_FOOTSTEPS_STOP = preload("res://Assets/Sounds/SoundEffects/concrete-footsteps-stop.wav")
const JUMP_SOUND = preload("res://Assets/Sounds/SoundEffects/667297_jump_05.wav")
const _469567__PLAYER_DIE = preload("res://Assets/Sounds/SoundEffects/469567__PlayerDie.wav")

const HEADBOB_MOVE_AMOUNT: float = 0.06
const HEADBOB_FREQUENCY: float = 2.4
const MAX_STEP_HEIGHT: float = 0.5



@onready var walking_sound: AudioStreamPlayer3D = $WalkingSound
@onready var landing_sound: AudioStreamPlayer3D = $LandingSound
@onready var pains: AudioStreamPlayer3D = $Pains
@onready var hit_box: HitBox = $HitBox
@onready var camera: Camera3D = $Head/CameraSmooth/Camera
@onready var pistol: WeaponBase = $Head/CameraSmooth/Camera/GunHolder/Pistol
@onready var rocket_launcher: WeaponBase = $Head/CameraSmooth/Camera/GunHolder/RocketLauncher
@onready var nail_gun: WeaponBase = $Head/CameraSmooth/Camera/GunHolder/NailGun
@onready var grenade_launcher: WeaponBase = $Head/CameraSmooth/Camera/GunHolder/GrenadeLauncher

var _was_moving: bool = false
var _was_on_floor: bool = false
var _look_delta: Vector2 = Vector2.ZERO
var _current_weapon: WeaponBase = null
var _collected_weapons: Array[WeaponBase] = []
var _current_weapon_index: int = 0

var wish_dir: Vector3 = Vector3.ZERO
var headbob_time: float = 0.0
var _snapped_to_stairs_last_frame : bool = false
var _last_frame_was_on_floor = -INF

#region Setup

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		#_look_delta = event.relative
	elif event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseMotion:
			rotate_y(-event.relative.x * look_sensitivity)
			%Camera.rotate_x(-event.relative.y * look_sensitivity)
			%Camera.rotation.x = clamp(%Camera.rotation.x, deg_to_rad(-90), deg_to_rad(90))

	if event.is_action_pressed("shoot") and _current_weapon:
		_current_weapon.fire()

	if event.is_action_pressed("next_weapon"):
		switch_weapon(1)
	
	if event.is_action_pressed("prev_weapon"):
		switch_weapon(-1)

	if event.is_action_pressed("interact"):
		pass

func _ready() -> void:
	for child in %WorldModel.find_children("*", "VisualInstance3D"):
		child.set_layer_mask_value(1, false)
		child.set_layer_mask_value(2, true)

	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	_collected_weapons.append(pistol)

	await get_tree().process_frame
	set_current_weapon(0)
	SignalHub.emit_on_player_health_changed(hit_box.get_health())


func _enter_tree() -> void:
	add_to_group(GROUP_NAME)
	SignalHub.on_player_shot.connect(on_player_shot)
	SignalHub.on_player_health_bonus.connect(on_player_health_bonus)

#endregion


#region Movement
func _physics_process(delta: float) -> void:
	if is_on_floor(): _last_frame_was_on_floor = Engine.get_physics_frames()


	var input_dir = Input.get_vector("left", "right", "forward", "back").normalized()
	wish_dir = self.global_transform.basis * Vector3(input_dir.x, 0., input_dir.y)

	if is_on_floor() or _snapped_to_stairs_last_frame:
		if Input.is_action_just_pressed("jump") or (auto_bhop and Input.is_action_pressed("jump")):
			self.velocity.y = jump_velocity
		_handle_ground_physics(delta)
	else:
		_handle_air_physics(delta)

	if not _snap_up_stairs_check(delta):
		move_and_slide()
		_snap_down_to_stairs_check()

	_slide_camera_smooth_back_to_origin(delta)

	#handle_rotation()
	#handle_gravity_and_jump(delta)
	#handle_movement(delta)
	handle_sounds()


func handle_rotation() -> void:
	rotate_y(-_look_delta.x * sensitivity)
	camera.rotate_x(-_look_delta.y * sensitivity)
	camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-50), deg_to_rad(60))
	_look_delta = Vector2.ZERO


func handle_movement(delta: float) -> void:

	var input_dir: Vector2 = Input.get_vector("left", "right", "forward", "back")
	var direction: Vector3 = (
		transform.basis * Vector3(input_dir.x, 0, input_dir.y)
	).normalized()

	if direction != Vector3.ZERO:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = lerp(velocity.x, 0.0, delta * stop_weight)
		velocity.z = lerp(velocity.z, 0.0, delta * stop_weight)

	move_and_slide()

func handle_gravity_and_jump(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_speed


#endregion


#region Sounds

func handle_sounds() -> void:
	var is_moving = is_on_floor() and velocity.length() > 0.5
	play_sounds(is_moving)

	_was_moving = is_moving
	_was_on_floor = is_on_floor()

func play_sounds(is_moving: bool) -> void:
	if !_was_on_floor and is_on_floor():
		landing_sound.play()
		if is_moving:
			play_footsteps()
	elif _was_on_floor and !is_on_floor():
		play_jump_sound()
	elif is_moving != _was_moving:
		if is_moving:
			play_footsteps()
		else:
			play_stop_sound()

func play_footsteps() -> void:
	walking_sound.stream = CONCRETE_FOOTSTEPS_LOOP
	walking_sound.play()


func play_stop_sound():
	walking_sound.stop()
	walking_sound.stream = CONCRETE_FOOTSTEPS_STOP
	walking_sound.play()


func play_jump_sound():
	walking_sound.stop()
	walking_sound.stream = JUMP_SOUND
	walking_sound.play()
#endregion

#region Weapons

func set_current_weapon(index: int) -> void:
	if _collected_weapons.is_empty():
		return

	if _current_weapon: _current_weapon.switch_out()

	_current_weapon_index = index % _collected_weapons.size()
	if _current_weapon_index < 0:
		_current_weapon_index = _collected_weapons.size() - 1
	_current_weapon = _collected_weapons[_current_weapon_index]
	
	_current_weapon.switch_in()

func switch_weapon(switch_direction: int) -> void:
	if _collected_weapons.is_empty():
		return

	set_current_weapon(_current_weapon_index + switch_direction)

func activate_weapon(wt: WeaponBase.WeaponType) -> void:
	for w in _collected_weapons:
		if w.weapon_type == wt: return

	match wt:
		WeaponBase.WeaponType.Pistol:
			_collected_weapons.append(pistol)
		WeaponBase.WeaponType.NailGun:
			_collected_weapons.append(nail_gun)
		WeaponBase.WeaponType.Grenade:
			_collected_weapons.append(grenade_launcher)
		WeaponBase.WeaponType.RocketLauncher:
			_collected_weapons.append(rocket_launcher)

	set_current_weapon(_collected_weapons.size() - 1)

func add_to_ammo(wt: WeaponBase.WeaponType, amount: int) -> bool:
	for w in _collected_weapons:
		if w.weapon_type == wt:
			print("adding ammo ", amount)
			w.add_ammo(amount)
			return true
	return false

#endregion

#region Hits

func on_player_health_bonus(amount: int) -> void:
	#print("on_player_health_bonus ", amount)
	#print("on_player_health_bonus health: ", hit_box.get_health())
	hit_box.give_bonus(amount)
	SignalHub.emit_on_player_health_changed(hit_box.get_health())
	SignalHub.emit_on_play_sound(GameUtils.SoundType.HealthBoost)
	#print("on_player_health_bonus after health: ", hit_box.get_health())

func on_player_shot(dmg: int, accuracy: float) -> void:
	#print("on_player_shot %d %f" % [dmg, accuracy])
	if randf() < accuracy:
		hit_box.take_hit(dmg)

func _on_hit_box_hit(damage_taken: int) -> void:
	#print("Player _on_hit_box_hit:", damage_taken)
	pains.play()
	SignalHub.emit_on_player_health_changed(hit_box.get_health())
	#print("_on_hit_box_hit hit_box.get_health():", hit_box.get_health())

func _on_hit_box_died() -> void:
	#print("Player _on_hit_box_died hit_box.get_health():", hit_box.get_health())
	pains.stop()
	pains.stream = _469567__PLAYER_DIE
	pains.play()
	walking_sound.stop()
	set_physics_process(false)

func is_full_health() -> bool:
	return hit_box.is_full_health()

#endregion

#region Experimental

func _process(delta: float) -> void:
	_handle_controller_look(delta)

var _saved_camera_global_pos = null
func _save_camera_pos_for_smoothing():
	if _saved_camera_global_pos == null:
		_saved_camera_global_pos = %CameraSmooth.global_position

func _slide_camera_smooth_back_to_origin(delta: float) -> void:
	if _saved_camera_global_pos == null: return
	%CameraSmooth.global_position.y = _saved_camera_global_pos.y
	%CameraSmooth.position.y = clampf(%CameraSmooth.position.y, -0.7, 0.7)
	var move_amount = max(self.velocity.length() * delta, walk_speed/2 * delta)
	%CameraSmooth.position.y = move_toward(%CameraSmooth.position.y, 0.0, move_amount)
	_saved_camera_global_pos = %CameraSmooth.global_position
	if %CameraSmooth.position.y == 0:
		_saved_camera_global_pos = null

func _snap_down_to_stairs_check() -> void:
	var did_snap: bool = false
	var floor_below: bool = %StairsBelowRay.is_colliding() and not is_surface_too_steep(%StairsBelowRay.get_collision_normal())
	var was_on_floor_last_frame = Engine.get_physics_frames() - _last_frame_was_on_floor == 1
	if not is_on_floor() and velocity.y  <= 0 and (was_on_floor_last_frame or _snapped_to_stairs_last_frame) and floor_below:
		var body_test_result = PhysicsTestMotionResult3D.new()
		if _run_body_test_motion(self.global_transform, Vector3(0, -MAX_STEP_HEIGHT, 0), body_test_result):
			_save_camera_pos_for_smoothing()
			var translate_y = body_test_result.get_travel().y
			self.position.y += translate_y
			apply_floor_snap()
			did_snap = true
	_snapped_to_stairs_last_frame = did_snap

func _snap_up_stairs_check(delta: float) -> bool:
	if not is_on_floor() and not _snapped_to_stairs_last_frame: return false
	var expected_move_motion = self.velocity * Vector3(1,0,1) * delta
	var step_pos_with_clearance = self.global_transform.translated(expected_move_motion + Vector3(0, MAX_STEP_HEIGHT * 2, 0))
	var down_check_result = PhysicsTestMotionResult3D.new()
	if (_run_body_test_motion(step_pos_with_clearance, Vector3(0, -MAX_STEP_HEIGHT * 2,0), down_check_result)
	and (down_check_result.get_collider().is_class("StaticBody3D") or down_check_result.get_collider().is_class("CSGShape3D"))):
		var step_height = ((step_pos_with_clearance.origin + down_check_result.get_travel()) - self.global_position).y
		if step_height > MAX_STEP_HEIGHT or step_height <= 0.01 or (down_check_result.get_collision_point() - self.global_position).y > MAX_STEP_HEIGHT: return false
		%StairsAheadRay.global_position = down_check_result.get_collision_point() + Vector3(0, MAX_STEP_HEIGHT, 0) + expected_move_motion.normalized() * 0.1
		%StairsAheadRay.force_raycast_update()
		if %StairsAheadRay.is_colliding() and not is_surface_too_steep($StairsAheadRay.get_collision_normal()):
			_save_camera_pos_for_smoothing()
			self.global_position = step_pos_with_clearance.origin + down_check_result.get_travel()
			apply_floor_snap()
			_snapped_to_stairs_last_frame = true
			return true
	return false		


func get_move_speed() -> float:
	return run_speed if Input.is_action_pressed("sprint") else walk_speed

func _handle_ground_physics(delta: float) -> void:
	var curr_speed_in_wish_dir = self.velocity.dot(wish_dir)
	var add_speed_till_cap = get_move_speed() - curr_speed_in_wish_dir
	if add_speed_till_cap > 0:
		var accel_speed = ground_acceleration * get_move_speed() * delta
		accel_speed = min(accel_speed, add_speed_till_cap)
		self.velocity += wish_dir * accel_speed

	var control = max(self.velocity.length(), ground_deceleration)
	var drop = control * ground_friction * delta
	var new_speed = max(self.velocity.length() - drop, 0.0)
	if self.velocity.length() > 0:
		new_speed /= self.velocity.length()
	self.velocity *= new_speed

	_headbob_effect(delta)

func is_surface_too_steep(normal: Vector3) -> bool:
	return normal.angle_to(Vector3.UP) > self.floor_max_angle

func _run_body_test_motion(from: Transform3D, motion: Vector3, result = null) -> bool:
	if not result: result = PhysicsTestMotionResult3D.new()
	var params = PhysicsTestMotionParameters3D.new()
	params.from = from
	params.motion = motion
	return PhysicsServer3D.body_test_motion(self.get_rid(), params, result)


func _handle_air_physics(delta: float) -> void:
	self.velocity.y -= gravity * delta
	
	var curr_speed_in_wish_dir = self.velocity.dot(wish_dir)
	var capped_speed = min((air_move_speed * wish_dir).length(), air_cap)
	var add_speed_till_cap = capped_speed - curr_speed_in_wish_dir
	if add_speed_till_cap > 0:
		var accel_speed = air_acceleration * air_move_speed * delta
		accel_speed = min(accel_speed, add_speed_till_cap)
		self.velocity += wish_dir * accel_speed

	if is_on_wall():
		if is_surface_too_steep(get_wall_normal()):
			self.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
		else:
			self.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
		clip_velocity(get_wall_normal(), 1, delta)

func _headbob_effect(delta: float) -> void:
	headbob_time += delta * self.velocity.length()
	%Camera.transform.origin = Vector3(
		cos(headbob_time * HEADBOB_FREQUENCY * 0.5) * HEADBOB_MOVE_AMOUNT,
		sin(headbob_time * HEADBOB_FREQUENCY) * HEADBOB_MOVE_AMOUNT,
		0
	)

var _cur_controller_look = Vector2()

func _handle_controller_look(delta: float) -> void:
	var target_look = Input.get_vector("look_left", "look_right", "look_up", "look_down").normalized()

	if target_look.length() < _cur_controller_look.length():
		_cur_controller_look = target_look
	else:
		_cur_controller_look = _cur_controller_look.lerp(target_look, 5.0 * delta)

	rotate_y(-_cur_controller_look.x * controller_look_sensitivity)
	%Camera.rotate_x(-_cur_controller_look.y * controller_look_sensitivity)
	%Camera.rotation.x = clamp(%Camera.rotation.x, deg_to_rad(-90), deg_to_rad(90))

func clip_velocity(normal: Vector3, overbounce: float, delta: float) -> void:
	var backoff := self.velocity.dot(normal) * overbounce
	if backoff >= 0: return

	var change := normal * backoff
	self.velocity -= change

	var adjust := self.velocity.dot(normal)
	if adjust < 0.0:
		self.velocity -= normal * adjust

#endregion
