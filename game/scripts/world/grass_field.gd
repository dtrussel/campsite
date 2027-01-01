class_name GrassField
extends RefCounted

## GrassField
##
## The camp's grass, on top of the painted one: clumps of broad blades in
## drifts over the meadows and all along the dirt's edge, leaning over it,
## and a few darker clumps where the drifts are thickest. It keeps off the
## yard (but for a few tufts at the props' feet), the paths, the water and
## whatever stands on the map, and thins out
## on the pines' needles and the mob lanes. Two PlantFields: Grass and
## DarkGrass. With its own random numbers, so that no change here moves
## anything else.

const MEADOW: int = 1000
const EDGE: int = 800
const DARK: int = 260
## Metres from the campfire, along x and z, and where most of it stands.
const EXTENT: float = 24.0
const CAMP_EXTENT: float = 11.0
## The band of dirt edge that its clumps stand in.
const EDGE_BAND: Vector2 = Vector2(-0.02, 0.3)
const LIGHT_GREENS: Array[Color] = [Color(0.86, 0.9, 0.8), Color(1.0, 1.0, 1.0), Color(1.1, 1.05, 0.95)]
const DARK_GREENS: Array[Color] = [Color(0.95, 1.0, 0.95), Color(1.1, 1.1, 1.0)]

var _campsite: CampsiteDefinition
var _taken: Callable
var _covered: Callable
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _drifts: FastNoiseLite = FastNoiseLite.new()
var _spots: Array[Transform3D] = []
var _colours: Array[Color] = []


## `taken` tells whether something stands within a margin of a spot:
## func(spot: Vector2, margin: float) -> bool. `covered` tells whether one
## of the yard's small things lies on it: nothing grows there, and what
## grows elsewhere does not move for it.
func _init(campsite: CampsiteDefinition, taken: Callable, covered: Callable) -> void:
	_campsite = campsite
	_taken = taken
	_covered = covered
	_rng.seed = 4104
	_drifts.seed = 9
	_drifts.frequency = 0.16
	_drifts.fractal_octaves = 2


## `nooks`: spots in the yard, on bare dirt, that nobody treads on.
func build(world: Node3D, nooks: Array[Vector2] = []) -> void:
	# Turn about, so that Low, which draws the first half, thins both alike.
	for i in maxi(MEADOW, EDGE):
		if i < MEADOW:
			_grow_in_drift(0.0, LIGHT_GREENS, 0.7, 1.15)
		if i < EDGE:
			_grow_on_edge()
	for nook in nooks:
		_grow(nook, LIGHT_GREENS, 0.55, 0.8)
	_plant(world, "Grass", _clump(8, 0.27, 0.11, 0.8, Color(0.18, 0.36, 0.14), Color(0.52, 0.65, 0.2)), 0.3)
	for i in DARK:
		_grow_in_drift(0.16, DARK_GREENS, 0.8, 1.2)
	_plant(world, "DarkGrass", _clump(7, 0.28, 0.1, 0.9, Color(0.17, 0.33, 0.14), Color(0.31, 0.51, 0.18)), 0.0)


func _plant(world: Node3D, kind: String, mesh: ArrayMesh, gold: float) -> void:
	var field: PlantField = PlantField.new(_campsite, kind, mesh, _spots, _colours, 0.05, gold)
	field.add_to_group(GraphicsQuality.GRASS)
	world.add_child(field)
	_spots = []
	_colours = []


## One clump on a meadow, where the slow noise of the drifts is over `level`.
func _grow_in_drift(level: float, greens: Array[Color], small: float, big: float) -> void:
	for attempt in 30:
		var reach: float = EXTENT if _rng.randf() < 0.67 else CAMP_EXTENT
		var p: Vector2 = Vector2(_rng.randf_range(-reach, reach), _rng.randf_range(-reach, reach))
		if _drifts.get_noise_2dv(p) + _rng.randf_range(-0.1, 0.1) < level or _campsite.dirt_edge(p) < 0.12:
			continue
		if _is_taken(p, 0.0):
			continue
		var is_thin: bool = _campsite.on_needles(p) \
			or (_campsite.in_lane(p, -2.0) and p.length() > 10.0)
		if is_thin and _rng.randf() < 0.7:
			continue
		_grow(p, greens, small, big)
		return


## One small clump at the edge of the yard, a path or the road.
func _grow_on_edge() -> void:
	for attempt in 60:
		var p: Vector2 = _beside_dirt()
		var edge: float = _campsite.dirt_edge(p)
		if edge < EDGE_BAND.x or edge > EDGE_BAND.y or _is_taken(p, -0.3):
			continue
		_grow(p, LIGHT_GREENS, 0.5, 0.8)
		return


## Somewhere near an edge: a quarter of them round the yard, the rest along
## the paths and the road, by their length.
func _beside_dirt() -> Vector2:
	if _rng.randf() < 0.25:
		return Vector2.from_angle(_rng.randf() * TAU) * (CampsiteDefinition.CLEARING_RADIUS + _rng.randf_range(-0.7, 1.0))
	var stretches: Array = []
	var total: float = 0.0
	for path in _campsite.paths:
		for i in path.points.size() - 1:
			total += path.points[i].distance_to(path.points[i + 1])
			stretches.append([total, path.points[i], path.points[i + 1], path.half_width])
	var along: float = _rng.randf() * total
	for stretch in stretches:
		if along <= stretch[0]:
			var from: Vector2 = stretch[1]
			var to: Vector2 = stretch[2]
			var aside: float = (float(stretch[3]) + _rng.randf_range(-0.3, 0.6)) * (1.0 if _rng.randf() < 0.5 else -1.0)
			return from.lerp(to, _rng.randf()) + (to - from).normalized().orthogonal() * aside
	return Vector2.ZERO


func _is_taken(p: Vector2, margin: float) -> bool:
	return _campsite.in_water(p, 0.5) or _taken.call(p, margin)


func _grow(p: Vector2, greens: Array[Color], small: float, big: float) -> void:
	var size: float = _rng.randf_range(small, big)
	var basis: Basis = Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size)
	var green: Color = greens[_rng.randi() % greens.size()]
	if not _covered.call(p):
		_spots.append(Transform3D(basis, Vector3(p.x, 0.0, p.y)))
		_colours.append(green)


## A clump of broad folded blades, fanning out.
func _clump(blades: int, height: float, width: float, spread: float, foot: Color, tip: Color) -> ArrayMesh:
	var mesh: PlantMesh = PlantMesh.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 31
	for i in blades:
		var angle: float = TAU * i / blades + rng.randf_range(-0.35, 0.35)
		var out: Vector3 = Vector3(cos(angle), 0, sin(angle))
		var lean: float = spread * rng.randf_range(0.45, 1.1)
		mesh.leaf(out * 0.03, (Vector3.UP + out * lean).normalized(), Vector3(-out.z, 0, out.x), height * rng.randf_range(0.75, 1.2),
			width * rng.randf_range(0.85, 1.15), 0.12 * lean, foot, tip * rng.randf_range(0.9, 1.05), Vector3.UP, Vector2(0.0, 1.0),
			1.0, 0.1, 0.38)
	return mesh.commit()
