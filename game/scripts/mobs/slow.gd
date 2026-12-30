class_name Slow
extends Node3D

## Slow
##
## A spell of walking slower on one mob (Nela's Star Shot), drawn as
## a pale blue ring at its feet with stars drifting up. Lives as a child of the mob and frees
## itself when done. A new slow on a slowed mob starts it over (it never
## stacks). Slow a mob through `Mob.slow()`, which the Moon-Eater
## ignores.
##
##   Slow.put_on(mob, 0.5, 2.5)
##   Slow.factor_on(mob)          # 1.0 when it is not slowed

const NODE_NAME: String = "Slow"
const COLOR: Color = Color(0.6, 0.88, 1.0)

var _factor: float = 1.0
var _left: float = 0.0


static func put_on(mob: Mob, factor: float, seconds: float) -> void:
	if seconds <= 0.0 or not mob.is_alive():
		return
	var slow: Slow = _on(mob)
	if slow == null:
		slow = Slow.new()
		slow.name = NODE_NAME
		mob.add_child(slow)
	slow._factor = factor
	slow._left = seconds


## Times the mob's walking speed now.
static func factor_on(mob: Mob) -> float:
	var slow: Slow = _on(mob)
	return slow._factor if slow != null else 1.0


static func _on(mob: Mob) -> Slow:
	var slow: Slow = mob.get_node_or_null(NODE_NAME) as Slow
	return null if slow == null or slow.is_queued_for_deletion() else slow


func _ready() -> void:
	var ring: MeshInstance3D = Fx.ground_ring(0.6, 0.05, Color(COLOR, 0.5))
	ring.position.y = 0.06
	add_child(ring)
	var stars: CPUParticles3D = Fx.star_particles(COLOR, 12, 0.9, 0.5)
	stars.position.y = 0.2
	stars.direction = Vector3.UP
	stars.spread = 15.0
	stars.initial_velocity_min = 0.6
	stars.initial_velocity_max = 1.2
	stars.scale_amount_min = 0.1
	stars.scale_amount_max = 0.2
	add_child(stars)


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or not (get_parent() as Mob).is_alive():
		queue_free()
