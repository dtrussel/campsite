class_name Dazed
extends Node3D

## Dazed
##
## Stars over a mob's head while it is stunned (the Camp Bell): only for
## looks, the stun itself is `Mob.stun()`. Lives as a child of the mob and
## frees itself when the mob comes to.

const NODE_NAME: String = "Dazed"
const COLOR: Color = Color(1.0, 0.85, 0.4)
const _TURNS_PER_SECOND: float = 0.6


static func put_on(mob: Mob) -> void:
	if mob.has_node(NODE_NAME):
		return
	var dazed: Dazed = Dazed.new()
	dazed.name = NODE_NAME
	dazed.position.y = mob.hp_bar_height + 0.1
	mob.add_child(dazed)


func _ready() -> void:
	var stars: CPUParticles3D = Fx.star_particles(COLOR, 7, 0.7, 0.3)
	stars.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	stars.emission_ring_axis = Vector3.UP
	stars.emission_ring_radius = 0.34
	stars.emission_ring_inner_radius = 0.3
	stars.emission_ring_height = 0.05
	stars.local_coords = true
	stars.scale_amount_min = 0.22
	stars.scale_amount_max = 0.34
	add_child(stars)


func _physics_process(delta: float) -> void:
	rotate_y(delta * TAU * _TURNS_PER_SECOND)
	var mob: Mob = get_parent() as Mob
	if not mob.is_stunned() or not mob.is_alive():
		queue_free()
