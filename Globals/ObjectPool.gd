extends Node

const ROCKET_IMPACT = preload("uid://bw787tumarm76")
const GRENADE_EXPLOSION = preload("uid://bn53tms5hnajl")
const ROCKET_IMPACT_SPRITE = preload("res://Scenes/Vfx/RocketImpactSprite.tscn")

var pools: Dictionary[GameUtils.PoolObjectNames, ScenePool] = {}

func init_pools(container: Node3D) -> void:
	pools.clear()
	pools[GameUtils.PoolObjectNames.RocketImpact] = ScenePool.new(4, ROCKET_IMPACT, container, "Impact")
	pools[GameUtils.PoolObjectNames.GrenadeExplosion] = ScenePool.new(3, GRENADE_EXPLOSION, container, "GrenadeExplosion")
	pools[GameUtils.PoolObjectNames.RocketImpactSprite] = ScenePool.new(4, ROCKET_IMPACT_SPRITE, container, "ImpactSprite")

func activate(pool: GameUtils.PoolObjectNames, p_pos: Vector3) -> void:
	if pools.has(pool): pools[pool].activate_next_scene(p_pos)
	
