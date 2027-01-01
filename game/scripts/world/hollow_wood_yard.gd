class_name HollowWoodYard
extends RefCounted

## HollowWoodYard
##
## The small things that make Hollow Wood's yard a home, each beside the prop it
## belongs to: what the kids were just busy with, and stones where feet
## have worn the ground. All are below the knee and none has a collider,
## and the floor south of the fire stays free to fight on. The models are
## in one file with one texture (art/props/yard.py); every kind is one
## YardThings. tools/validate_project.gd holds it to these rules.

const MODELS: PackedScene = preload("res://assets/custom/yard.glb")
## Kind -> each one's place (x, z), degrees it is turned, and height off
## the ground, for what lies on something else.
const PLAN: Dictionary = {
	# A story and an apple before the tent; the boots stay outside.
	"Blanket": [[-1.95, -1.5, -38.0, 0.0]],
	"Boots": [[-2.85, -1.0, 12.0, 0.0]],
	# The soapbox cart, one wheel off, with the boards and rope for it.
	"Cart": [[-4.0, 1.55, 14.0, 0.0]],
	"Board": [[-3.45, 0.5, 8.0, 0.0], [-3.4, 0.27, 2.0, 0.0], [-3.5, 0.4, -14.0, 0.05]],
	"Rope": [[-2.95, 1.35, 40.0, 0.0], [5.2, 2.75, 200.0, 0.0]],
	# Firewood, split this morning.
	"ChoppingBlock": [[3.75, -1.1, 0.0, 0.0]],
	"Kindling": [[4.25, -2.2, 15.0, 0.0]],
	# Two places by the fire, and what is still to go into the pot.
	"Supper": [[-1.3, 1.05, -20.0, 0.0], [2.3, 0.75, 30.0, 0.0]],
	"CuttingBoard": [[0.75, -1.75, 8.0, 0.0]],
	"Basket": [[2.45, -1.0, 0.0, 0.0], [2.75, -5.0, 70.0, 0.0], [3.25, -4.75, 200.0, 0.0]],
	# Washing day at the well.
	"Washtub": [[5.35, 3.75, 10.0, 0.0]],
}
## The same out in the groves: a day's work left lying in the Woodlot, and
## stepping stones to the water. Only kinds that the yard has as well.
const GROVES: Dictionary = {
	"ChoppingBlock": [[-11.35, 5.0, 60.0, 0.0]],
	"Kindling": [[-11.1, 6.35, 100.0, 0.0]],
	"Board": [[-13.3, 7.5, 68.0, 0.0], [-13.05, 7.65, 80.0, 0.05]],
	"FlagstoneA": [[9.05, -9.3, 20.0, 0.0], [9.65, -9.95, 75.0, 0.0]],
	"FlagstoneB": [[9.3, -9.65, 120.0, 0.0]],
	"Pebbles": [[8.7, -10.6, 0.0, 0.0], [10.3, -8.6, 70.0, 0.0], [11.6, -8.45, 140.0, 0.0], [15.6, -10.6, 200.0, 0.0], [8.15, -11.6, 310.0, 0.0]],
}
const FLAT: PackedStringArray = ["FlagstoneA", "FlagstoneB", "Pebbles", "CuttingBoard"]
## Paving round the well: metres from its middle, how many stones, and how
## many of them time has left.
const WELL: Vector2 = Vector2(6.8, 3.7)
const WELL_RINGS: Array = [[1.24, 11, 1.0], [1.8, 16, 0.85]]
## Stepping stones from the well to the yard, and the stall's threshold.
const STEPS: Array[Vector2] = [Vector2(4.55, 2.55), Vector2(3.95, 2.2), Vector2(2.95, -4.4), Vector2(3.6, -4.25), Vector2(4.25, -4.15)]
const PEBBLES: int = 16
## Tufts of grass that nobody treads on: at the feet of what stands in
## the yard (GrassField).
const NOOKS: Array[Vector2] = [Vector2(3.7, -2.95), Vector2(2.35, -2.75), Vector2(3.5, -2.2), Vector2(-5.15, -0.3), Vector2(-4.35, 0.35),
	Vector2(-4.95, 0.55), Vector2(-4.3, -1.6), Vector2(-3.6, -1.15), Vector2(-0.45, -3.85), Vector2(-1.35, -3.75), Vector2(-2.4, 3.2),
	Vector2(3.4, 1.5)]

var _room: Array = []  # [Vector2 middle, float reach] of every thing

var _campsite: CampsiteDefinition
var _taken: Callable
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _spots: Dictionary = {}  # kind -> Array[Transform3D]
var _shades: Dictionary = {}  # kind -> Array[Color]


## `taken` tells whether something stands within a margin of a spot:
## func(spot: Vector2, margin: float) -> bool.
func _init(campsite: CampsiteDefinition, taken: Callable) -> void:
	_campsite = campsite
	_taken = taken
	_rng.seed = 909


func build(world: Node3D) -> void:
	var models: Node = MODELS.instantiate()
	for kind: String in PLAN:
		for place: Array in PLAN[kind]:
			_lay(models, kind, Vector2(place[0], place[1]), deg_to_rad(place[2]), 1.0, place[3])
	_pave(models)
	_strew_pebbles(models)
	_shade()
	for kind: String in GROVES:
		for place: Array in GROVES[kind]:
			_lay(models, kind, Vector2(place[0], place[1]), deg_to_rad(place[2]), 1.0, place[3])
	_shade()
	for kind: String in _spots:
		var spots: Array[Transform3D] = []
		spots.assign(_spots[kind])
		var shades: Array[Color] = []
		shades.assign(_shades[kind])
		world.add_child(YardThings.new(kind, models.get_node(kind) as MeshInstance3D, spots, shades, not FLAT.has(kind)))
	models.free()


## Gives each thing that has none its own shade.
func _shade() -> void:
	for kind: String in _spots:
		var shades: Array = _shades.get_or_add(kind, [])
		while shades.size() < _spots[kind].size():
			shades.append(Color.WHITE * _rng.randf_range(0.9, 1.08))


func _lay(models: Node, kind: String, p: Vector2, turn: float, size: float, height: float = 0.0) -> void:
	var box: AABB = (models.get_node(kind) as MeshInstance3D).mesh.get_aabb()
	_spots.get_or_add(kind, []).append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(p.x, height, p.y)))
	_room.append([p, maxf(box.size.x, box.size.z) * 0.5 * size])


## Uneven rings of flagstones, their long sides along the ring.
func _pave(models: Node) -> void:
	var things: Array = _room.duplicate()
	for ring: Array in WELL_RINGS:
		for i in int(ring[1]):
			var angle: float = TAU * (i + _rng.randf_range(-0.12, 0.12)) / int(ring[1])
			var p: Vector2 = WELL + Vector2.from_angle(angle) * float(ring[0]) * _rng.randf_range(0.97, 1.05)
			var turn: float = -angle + PI * 0.5 + _rng.randf_range(-0.2, 0.2)
			var is_left: bool = _rng.randf() < float(ring[2])
			_lay_stone(models, p, turn, _rng.randf_range(0.92, 1.08), is_left and not _is_laid(p, 0.1, things))
	for p in STEPS:
		_lay_stone(models, p, _rng.randf() * TAU, _rng.randf_range(0.85, 1.0), true)


func _lay_stone(models: Node, p: Vector2, turn: float, size: float, is_left: bool) -> void:
	var kind: String = "FlagstoneA" if _rng.randf() < 0.6 else "FlagstoneB"
	if is_left and not _taken.call(p, 0.25):
		_lay(models, kind, p, turn, size)


## Kicked to the edge of the dirt.
func _strew_pebbles(models: Node) -> void:
	for i in PEBBLES * 20:
		if _spots.get("Pebbles", []).size() == PEBBLES:
			return
		var p: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(3.6, 6.2)
		var edge: float = _campsite.dirt_edge(p)
		if edge < -0.55 or edge > -0.08 or _taken.call(p, 0.1) or _is_laid(p, 0.15, _room):
			continue
		_lay(models, "Pebbles", p, _rng.randf() * TAU, _rng.randf_range(0.7, 1.1))


## Whether a thing lies at `p`, for what would grow there.
func covers(p: Vector2) -> bool:
	return _room.any(func(thing: Array) -> bool: return p.distance_to(thing[0]) < float(thing[1]))


## Whether one of `things` lies there; the corners of a big one do not count.
func _is_laid(p: Vector2, margin: float, things: Array) -> bool:
	return things.any(func(thing: Array) -> bool: return p.distance_to(thing[0]) < minf(thing[1], 0.45) + margin)
