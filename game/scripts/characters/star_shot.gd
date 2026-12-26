class_name StarShot
extends Node3D

## StarShot
##
## The big glowing pebble of a thrown signature move (Nela's Star Shot):
## it flies in a high arc to a spot on the ground and calls `landed` with
## the spot. It only flies and draws the burst; HeroSignatureMove deals the burst. Unlike a
## PebbleShot it follows no mob.

const FLIGHT_SECONDS: float = 0.35
const ARC_HEIGHT: float = 1.6
const HAND_HEIGHT: float = 0.85
const SIZE: float = 0.22
const COLOR: Color = Color(1.0, 0.85, 0.45)

var _from: Vector3 = Vector3.ZERO
var _spot: Vector3 = Vector3.ZERO
var _landed: Callable


static func throw(thrower: Node3D, spot: Vector3, landed: Callable) -> void:
	var shot: StarShot = StarShot.new()
	shot._from = thrower.global_position + Vector3(0, HAND_HEIGHT, 0)
	shot._spot = spot
	shot._landed = landed
	thrower.get_tree().current_scene.add_child(shot)
	shot.global_position = shot._from


func _ready() -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.62, 0.56, 0.5)
	material.roughness = 0.9
	material.emission_enabled = true
	material.emission = COLOR
	material.emission_energy_multiplier = 0.35
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = SIZE
	sphere.height = SIZE * 2.0
	sphere.radial_segments = 8
	sphere.rings = 4
	sphere.material = material
	var stone: MeshInstance3D = MeshInstance3D.new()
	stone.mesh = sphere
	stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stone)
	add_child(_trail())
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = COLOR
	light.omni_range = 3.0
	add_child(light)
	var tween: Tween = create_tween()
	tween.tween_method(_fly, 0.0, 1.0, FLIGHT_SECONDS)
	tween.tween_callback(_land)


func _trail() -> CPUParticles3D:
	var trail: CPUParticles3D = CPUParticles3D.new()
	trail.amount = 70
	trail.lifetime = 0.35
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = 0.18
	trail.gravity = Vector3.ZERO
	trail.scale_amount_min = 0.08
	trail.scale_amount_max = 0.3
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, COLOR)
	ramp.set_color(1, Color(COLOR, 0.0))
	trail.color_ramp = ramp
	var quad: QuadMesh = QuadMesh.new()
	quad.material = Fx.particle_material(true)
	trail.mesh = quad
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return trail


func _fly(t: float) -> void:
	global_position = _from.lerp(_spot, t) + Vector3(0, sin(t * PI) * ARC_HEIGHT, 0)


func _land() -> void:
	# The thrower's camp may have closed meanwhile.
	if _landed.is_valid():
		_landed.call(_spot)
	queue_free()


## The burst: gold stars, and a ring that opens to the edge of the area.
static func burst(spot: Vector3, radius: float, parent: Node) -> void:
	Fx.burst(&"build_done", spot + Vector3(0, 0.4, 0))
	var ring: MeshInstance3D = Fx.ground_ring(radius, 0.16, COLOR)
	parent.add_child(ring)
	ring.global_position = spot + Vector3(0, 0.06, 0)
	ring.scale = Vector3(0.15, 0.05, 0.15)
	var tween: Tween = ring.create_tween()
	tween.tween_property(ring, "scale", Vector3(1.0, 0.05, 1.0), 0.18).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring.material_override, "albedo_color:a", 0.0, 0.35)
	tween.tween_callback(ring.queue_free)
