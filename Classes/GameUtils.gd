class_name GameUtils


enum SoundType { AmmoPickUp, HealthBoost }

enum MusicType { Room1, Room2 }


enum PoolObjectNames {
	None,
	GrenadeExplosion,
	RocketImpact,
	RocketImpactSprite,
}


static func ValidPoolObject(n: PoolObjectNames): return n != PoolObjectNames.None

static  func randomize_timer(t: Timer, base_time: float) -> void:
	t.wait_time = max(0.1, base_time * randf_range(0.7, 1.3))

static func vanish_rigidbody(rb: RigidBody3D) -> void:
	rb.collision_layer = 0
	rb.collision_mask = 0
	rb.visible = false
	rb.constant_force = Vector3.ZERO
	rb.linear_velocity = Vector3.ZERO


static func toggle_area3d(area: Area3D, monitoring: bool, monitorable: bool) -> void:
	area.set_deferred("monitoring", monitoring)
	area.set_deferred("monitorable", monitorable)
