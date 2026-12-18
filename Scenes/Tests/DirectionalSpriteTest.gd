extends Node3D
## Temporary V5 test scene: a stationary sprite enemy (GruntSprite unless
## enemy_scene is set) for inspecting its 8 viewing directions. Open this scene, or
## FreedoomDirectionalTest.tscn, and run it with F6 (Run Current Scene). Delete
## Scenes/Tests/ when it's no longer needed; nothing else depends on it.
##
## - The enemy's processing is disabled. EnemyBase._physics_process runs the state
##   machine and moves and turns the enemy, so the enemy never detects, chases,
##   turns or moves. The state machine still starts (deferred), so it enters Idle.
## - Its EnemyVisualSprite and Sprite keep processing, so the view follows the
##   camera and the animations play.
## - Its HitBox is switched off, so it can't be hurt or killed.
## - Keys 1-5 play Idle, Walking, Shoot, Hurt and Death through the visual adapter
##   only: no shooting, damage, death state or removal. Z and X turn the enemy 45
##   degrees left and right; the floor markers turn with it.
## - The floor markers name each direction by the viewer's position round the
##   enemy (see Docs/VisualStyle.md, Directional sprites): starting in front, Left
##   is where you are after moving to your own left round the enemy.

const GRUNT_SPRITE: PackedScene = preload("uid://bygdyv5jh6gow")
const PLAYER: PackedScene = preload("uid://b5ffpqm7j6bft")
const POOL_CONTAINER: PackedScene = preload("uid://c2vxr03dkocn0")

const OCTANTS: int = 8
const MARKER_RADIUS: float = 4.0
const TURN_STEP: float = PI / 4.0
const DRAWN_COLOUR: Color = Color(0.3, 0.8, 0.45)
const MIRRORED_COLOUR: Color = Color(1.0, 0.55, 0.15)
const OCTANT_NAMES: Array[String] = [
	"0 FRONT", "1 FRONT/LEFT", "2 LEFT", "3 BACK/LEFT",
	"4 BACK", "5 BACK/RIGHT", "6 RIGHT", "7 FRONT/RIGHT",
]
## The drawn view a 5-view enemy shows in each direction. Directions 5 to 7 are mirrored.
const OCTANT_VIEWS: Array[int] = [0, 1, 2, 3, 4, 3, 2, 1]
const ANIM_KEYS: Dictionary[int, StringName] = {
	KEY_1: &"Idle",
	KEY_2: &"Walking",
	KEY_3: &"Shoot",
	KEY_4: &"Hurt",
	KEY_5: &"Death",
}
const HELP: String = "1 Idle   2 Walk   3 Shoot   4 Hurt   5 Death   |   Z / X  turn enemy"

## The sprite enemy to inspect. Its EnemyVisualSprite.view_count decides which
## directions are mirrored.
@export var enemy_scene: PackedScene = GRUNT_SPRITE

var enemy: EnemyBase
var player: Player
var _ring: Node3D
var _readout: Label


func _ready() -> void:
	_add_environment()
	add_child(POOL_CONTAINER.instantiate())

	# The player must be in the tree before the enemy: the enemy's PlayerRef frees
	# the enemy if it finds no player when it's ready.
	player = PLAYER.instantiate() as Player
	# Start in front of the enemy (it faces -Z), looking at it.
	player.position = Vector3(0.0, 1.1, -6.0)
	player.rotation.y = PI
	add_child(player)

	enemy = enemy_scene.instantiate() as EnemyBase
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(enemy)
	# Children inherit the disabled mode. The visual adapter and the sprite must keep
	# processing: the adapter picks the view, the sprite advances its frames.
	enemy.animation_visual.process_mode = Node.PROCESS_MODE_ALWAYS
	enemy.visuals.process_mode = Node.PROCESS_MODE_ALWAYS
	_disable_hit_box()

	_ring = Node3D.new()
	_ring.name = "DirectionMarkers"
	add_child(_ring)
	_add_markers()
	_add_readout()


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not camera or not _readout:
		return
	var octant: int = get_octant(camera.global_position)
	var sprite: AnimatedSprite3D = enemy.visuals as AnimatedSprite3D
	var expected: String = "view %d" % get_drawn_view(octant)
	if is_mirrored(octant):
		expected += " mirrored"
	_readout.text = "Camera at: %s  (expect %s)\nShowing: %s   mirrored: %s\nEnemy turned: %d°\n%s" % [
		OCTANT_NAMES[octant], expected, sprite.animation, "YES" if sprite.flip_h else "no",
		roundi(rad_to_deg(enemy.rotation.y)), HELP]


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key or not key.pressed or key.echo:
		return
	if ANIM_KEYS.has(key.physical_keycode):
		# Restart, so a one-shot (Shoot, Hurt, Death) can be replayed.
		enemy.animation_visual.play(ANIM_KEYS[key.physical_keycode], true)
	elif key.physical_keycode == KEY_Z:
		turn_enemy(TURN_STEP)
	elif key.physical_keycode == KEY_X:
		turn_enemy(-TURN_STEP)
	else:
		return
	get_viewport().set_input_as_handled()


## Turns the enemy and its direction markers about the vertical axis.
func turn_enemy(angle: float) -> void:
	enemy.rotate_y(angle)
	_ring.rotate_y(angle)


## Returns the direction (0 Front, 1 Front/Left ... 7 Front/Right, named by the
## viewer's position) that world_pos is in, relative to the enemy's facing. Same
## maths as EnemyVisualSprite.
func get_octant(world_pos: Vector3) -> int:
	var local: Vector3 = enemy.global_transform.affine_inverse() * world_pos
	var angle: float = atan2(local.x, -local.z)
	return wrapi(roundi(angle / (TAU / OCTANTS)), 0, OCTANTS)


## Returns the drawn view the enemy should show in a direction: 0 with 1 view, the
## direction itself with 8 views, and OCTANT_VIEWS with 5 views.
func get_drawn_view(octant: int) -> int:
	match _get_view_count():
		1:
			return 0
		8:
			return octant
	return OCTANT_VIEWS[octant]


## True if the enemy should show a mirrored view in a direction (5 views only).
func is_mirrored(octant: int) -> bool:
	return _get_view_count() == 5 and octant > 4


func _get_view_count() -> int:
	var visual := enemy.animation_visual as EnemyVisualSprite
	return visual.view_count if visual else 1


func _disable_hit_box() -> void:
	var hit_box: HitBox = enemy.hit_box
	hit_box.collision_layer = 0
	hit_box.collision_mask = 0
	GameUtils.toggle_area3d(hit_box, false, false)


func _add_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.22, 0.24, 0.28)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	add_child(sun)

	var floor_body := StaticBody3D.new()
	floor_body.name = "Floor"
	floor_body.position = Vector3(0.0, -0.5, 0.0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40.0, 1.0, 40.0)
	shape.shape = box
	floor_body.add_child(shape)
	var floor_mesh := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box.size
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.35, 0.35, 0.37)
	mesh.material = material
	floor_mesh.mesh = mesh
	floor_body.add_child(floor_mesh)
	add_child(floor_body)


func _add_markers() -> void:
	for octant: int in OCTANTS:
		var angle: float = octant * TAU / OCTANTS
		var pos := Vector3(sin(angle), 0.0, -cos(angle)) * MARKER_RADIUS
		var colour: Color = MIRRORED_COLOUR if is_mirrored(octant) else DRAWN_COLOUR

		var disc := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.5
		mesh.bottom_radius = 0.5
		mesh.height = 0.04
		var material := StandardMaterial3D.new()
		material.albedo_color = colour
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material = material
		disc.mesh = mesh
		disc.position = pos + Vector3(0.0, 0.02, 0.0)
		_ring.add_child(disc)

		var label := Label3D.new()
		label.text = OCTANT_NAMES[octant]
		if is_mirrored(octant):
			label.text += "\nmirror of %d" % get_drawn_view(octant)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 48
		label.outline_size = 12
		label.modulate = colour
		label.position = pos + Vector3(0.0, 2.4, 0.0)
		_ring.add_child(label)

	# A line on the floor showing which way the enemy faces.
	var facing := MeshInstance3D.new()
	var line := BoxMesh.new()
	line.size = Vector3(0.08, 0.03, 2.0)
	var line_material := StandardMaterial3D.new()
	line_material.albedo_color = DRAWN_COLOUR
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line.material = line_material
	facing.mesh = line
	facing.position = Vector3(0.0, 0.02, -1.0)
	_ring.add_child(facing)


func _add_readout() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	_readout = Label.new()
	_readout.add_theme_font_size_override("font_size", 20)
	_readout.add_theme_constant_override("outline_size", 6)
	_readout.add_theme_color_override("font_outline_color", Color.BLACK)
	_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_readout.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_readout.set_anchors_and_offsets_preset(
			Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	layer.add_child(_readout)
	add_child(layer)
