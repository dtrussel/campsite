class_name CampYard
extends RefCounted

## CampYard
##
## The small things that make a yard a home, and the like out in the
## groves. A campsite's own script extends this one (HollowWoodYard,
## LakeshoreYard) and says in _lay_out() what lies where. All are below the
## knee and none has a collider, and the floor south of the fire stays free
## to fight on. The models are in one file with one texture
## (art/props/yard.py); every kind is one YardThings.
## tools/validate_project.gd holds it to these rules.

const MODELS: PackedScene = preload("res://assets/custom/yard.glb")
const FLAT: PackedStringArray = ["FlagstoneA", "FlagstoneB", "Pebbles", "CuttingBoard"]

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
	_lay_out(models)
	_shade()
	for kind: String in _spots:
		var spots: Array[Transform3D] = []
		spots.assign(_spots[kind])
		var shades: Array[Color] = []
		shades.assign(_shades[kind])
		world.add_child(YardThings.new(kind, models.get_node(kind) as MeshInstance3D, spots, shades, not FLAT.has(kind)))
	models.free()


## What lies where; a campsite's own.
func _lay_out(_models: Node) -> void:
	pass


## Gives each thing that has none its own shade.
func _shade() -> void:
	for kind: String in _spots:
		var shades: Array = _shades.get_or_add(kind, [])
		while shades.size() < _spots[kind].size():
			shades.append(Color.WHITE * _rng.randf_range(0.9, 1.08))


## Lays out `plan`: kind -> each one's place (x, z), degrees it is turned,
## and height off the ground, for what lies on something else.
func _lay_all(models: Node, plan: Dictionary) -> void:
	for kind: String in plan:
		for place: Array in plan[kind]:
			_lay(models, kind, Vector2(place[0], place[1]), deg_to_rad(place[2]), 1.0, place[3])


func _lay(models: Node, kind: String, p: Vector2, turn: float, size: float, height: float = 0.0) -> void:
	var box: AABB = (models.get_node(kind) as MeshInstance3D).mesh.get_aabb()
	_spots.get_or_add(kind, []).append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(p.x, height, p.y)))
	_room.append([p, maxf(box.size.x, box.size.z) * 0.5 * size])


## `count` of them, kicked to the edge of the dirt.
func _strew_pebbles(models: Node, count: int) -> void:
	for i in count * 20:
		if _spots.get("Pebbles", []).size() == count:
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
