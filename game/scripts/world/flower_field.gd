class_name FlowerField
extends RefCounted

## FlowerField
##
## The meadow flowers, in clusters over a few leaves: white daisies,
## yellow buttercups and purple lupines. They stand in drifts of one
## colour, thickest round the camp and in the Fairy Ring, and more
## daisies and buttercups grow in beds round the yard and at the foot of
## its bushes. Three PlantFields: Daisies, Buttercups and Lupines; Low
## draws half of the first two.

const DRIFTS: int = 70
## Where its random numbers start: the drifts have stood there since
## before the flowers had this shape.
const DRIFTS_STATE: int = 8566093123150836312
## By the family each drift rolls: two in three are yellow.
const KINDS: PackedStringArray = ["Buttercups", "Buttercups", "Daisies"]
## Dark, reddish and bluish drifts.
const LUPINE_SHADES: Array[Color] = [Color(0.94, 0.9, 1.0), Color(1.15, 0.92, 0.95), Color(0.85, 0.9, 1.0)]
## Metres between two clusters, or they grow through each other.
const APART: float = 0.24
## More beds round the yard, at the lamps and the mouths of the lanes:
## where, and whether they are white.
const CAMP_BEDS: Array = [[Vector2(2.5, 6.1), true], [Vector2(4.1, 5.6), false], [Vector2(-1.9, 6.4), true], [Vector2(6.4, -1.3), true],
	[Vector2(7.6, 0.6), false], [Vector2(8.6, -1.0), true], [Vector2(-6.4, -1.5), true], [Vector2(-7.0, 1.3), false], [Vector2(-1.4, -6.6), true],
	[Vector2(1.6, -6.4), true]]

var _taken: Callable
var _covered: Callable
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _spots: Dictionary = {}  # kind -> Array[Transform3D]
var _colours: Dictionary = {}  # kind -> Array[Color]


## `taken` tells whether something stands within a margin of a spot:
## func(spot: Vector2, margin: float) -> bool. `covered` tells whether one
## of the yard's small things lies on it: nothing grows there, and what
## grows elsewhere does not move for it.
func _init(taken: Callable, covered: Callable) -> void:
	_taken = taken
	_covered = covered
	for kind in ["Daisies", "Buttercups", "Lupines"]:
		_spots[kind] = [] as Array[Transform3D]
		_colours[kind] = [] as Array[Color]


## `beds`: spots at the foot of the bushes, each with whether it is white;
## `wild_beds`: the same out in the groves.
func build(world: Node3D, beds: Array, wild_beds: Array) -> void:
	_rng.state = DRIFTS_STATE
	for i in DRIFTS:
		_grow_drift(i)
	for bed: Array in beds:
		_grow("Daisies" if bed[1] else "Buttercups", bed[0], _rng.randf_range(0.8, 1.05), _rng.randf() * TAU)
	for bed: Array in CAMP_BEDS:
		for i in 5:
			var p: Vector2 = bed[0] + Vector2(_rng.randfn(0.0, 0.45), _rng.randfn(0.0, 0.35))
			_grow("Daisies" if bed[1] else "Buttercups", p, _rng.randf_range(0.8, 1.05), _rng.randf() * TAU)
	for bed: Array in wild_beds:
		_grow("Daisies" if bed[1] else "Buttercups", bed[0], _rng.randf_range(0.8, 1.05), _rng.randf() * TAU)
	var meshes: Dictionary = {
		"Daisies": _cluster(5, 0.1, 0.31, 8, Color(1.0, 0.98, 0.93), Color(1.0, 0.66, 0.14)),
		"Buttercups": _cluster(5, 0.076, 0.24, 5, Color(1.0, 0.8, 0.18), Color(0.95, 0.5, 0.08)),
		"Lupines": _spikes(),
	}
	for kind: String in meshes:
		if kind != "Lupines":
			_mix(_spots[kind])
		var field: PlantField = PlantField.new(kind, meshes[kind], _spots[kind], _colours[kind], 0.05, 0.0)
		if kind != "Lupines":
			field.add_to_group(GraphicsQuality.GRASS)
		world.add_child(field)


## In no order, so that Low, which draws the first half, thins every drift
## and bed alike. (All of a kind have one colour.)
func _mix(spots: Array[Transform3D]) -> void:
	for i in range(spots.size() - 1, 0, -1):
		var other: int = _rng.randi() % (i + 1)
		var spot: Transform3D = spots[i]
		spots[i] = spots[other]
		spots[other] = spot


func _grow_drift(i: int) -> void:
	var centre: Vector2 = _drift_centre(i)
	var is_lupine: bool = _rng.randf() < 0.3
	var family: int = _rng.randi() % 3
	for k in _rng.randi_range(6, 13):
		var p: Vector2 = centre + Vector2(_rng.randfn(0.0, 0.9), _rng.randfn(0.0, 0.9))
		if p.length() < WorldLayout.CAMP_RADIUS + 0.3 or _taken.call(p, 0.3) or WorldLayout.on_path(p, 0.2) \
				or WorldLayout.in_pond(p, 0.6) or WorldLayout.zone_at(p) == WorldLayout.Zone.PINE_GROVE:
			continue
		var size: float = _rng.randf_range(0.8, 1.25)
		var turn: float = _rng.randf() * TAU
		_rng.randf()  # was the shade of each; the drifts stay where they are
		if is_lupine:
			# They are tall, or nothing: in the lanes daisies stand in for them.
			var is_low: bool = WorldLayout.is_fought_on(p)
			_grow("Daisies" if is_low else "Lupines", p, size, turn, family)
		else:
			_grow(KINDS[family], p, size, turn)


## Two in five ring the camp yard, two in five fill the Fairy Ring, the
## rest are spread over the meadow and the woodlot.
func _drift_centre(i: int) -> Vector2:
	if i % 5 == 1 or i % 5 == 3:
		var hollow: Array = WorldLayout.GROVES[3]
		return hollow[1] + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, hollow[2])
	var angle: float = _rng.randf() * TAU
	var radius: float = _rng.randf_range(WorldLayout.CAMP_RADIUS + 0.8, 10.0) if i % 5 == 0 else _rng.randf_range(9.0, 19.0)
	return Vector2.from_angle(angle) * radius


func _grow(kind: String, p: Vector2, size: float, turn: float, shade: int = 0) -> void:
	if WorldLayout.dirt_edge(p) < 0.12 or WorldLayout.on_trail(p) or _taken.call(p, 0.3) or _covered.call(p):
		return
	var at: Vector3 = Vector3(p.x, 0.0, p.y)
	for other: Transform3D in _spots[kind]:
		if other.origin.distance_to(at) < APART:
			return
	_spots[kind].append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at))
	_colours[kind].append(LUPINE_SHADES[shade] if kind == "Lupines" else Color.WHITE)


## `heads` flowers in a loose dome, faces turned a little outward, over a
## few broad leaves.
func _cluster(heads: int, radius: float, height: float, petals: int, petal: Color, heart: Color) -> ArrayMesh:
	var mesh: PlantMesh = PlantMesh.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var reach: float = radius * 2.7 * sqrt(heads / 4.0)
	for i in heads:
		var angle: float = i * 2.4
		var out: Vector3 = Vector3(cos(angle), 0, sin(angle))
		var far: float = reach * sqrt((i + 0.3) / heads)
		var head: Vector3 = out * far + Vector3(0, height * (1.0 - 0.35 * far / reach) * rng.randf_range(0.85, 1.0), 0)
		mesh.blossom(head, (Vector3.UP + out * 0.35).normalized(), radius * rng.randf_range(0.85, 1.12), petals, petal, heart, 0.8, i)
		_stem(mesh, out * far * 0.5, head)
	_leaves(mesh, 4, reach)
	return mesh.commit()


func _stem(mesh: PlantMesh, root: Vector3, head: Vector3) -> void:
	for v: Vector3 in [root - Vector3(0.012, 0, 0), root + Vector3(0.012, 0, 0), head]:
		mesh.vertex(v, Vector3.UP, Color(0.3, 0.5, 0.17), 0.8 if v == head else 0.0)


func _leaves(mesh: PlantMesh, count: int, reach: float) -> void:
	for i in count:
		var angle: float = TAU * i / count + 0.5
		var out: Vector3 = Vector3(cos(angle), 0, sin(angle))
		mesh.leaflet(out * reach * 0.2, (out + Vector3(0, 0.7, 0)).normalized(), Vector3(-out.z, 0, out.x), reach * 0.95,
			reach * 0.5, Color(0.14, 0.31, 0.13), Color(0.32, 0.54, 0.18), Vector3.UP, 0.2, 0.0)


## Three lupine spikes: rounded florets stacked in tiers that narrow to
## the tip, over broad leaves (about 0.6 m tall).
func _spikes() -> ArrayMesh:
	var mesh: PlantMesh = PlantMesh.new()
	const SIDES: int = 5
	const TIERS: int = 5
	for spike: Array in [[Vector3(0, 0, 0), 1.0], [Vector3(0.17, 0, 0.07), 0.8], [Vector3(-0.1, 0, 0.15), 0.66]]:
		var root: Vector3 = spike[0]
		var size: float = spike[1]
		_stem(mesh, root * 0.6, root + Vector3(0, 0.3 * size, 0))
		for t in TIERS:
			var low: float = (0.18 + 0.085 * t) * size
			var wide: float = [0.085, 0.09, 0.078, 0.062, 0.042][t] * size
			var colour: Color = Color(0.45, 0.28, 0.72).lerp(Color(0.86, 0.68, 0.97), t / (TIERS - 1.0))
			for k in SIDES:
				var from: float = TAU * k / SIDES + t * 0.63
				var to: float = TAU * (k + 1) / SIDES + t * 0.63
				var a: Vector3 = Vector3(cos(from), 0, sin(from))
				var b: Vector3 = Vector3(cos(to), 0, sin(to))
				var shade: Color = colour * (1.08 if k % 2 == 0 else 0.9)
				var normal: Vector3 = (a + b + Vector3.UP * 1.5).normalized()
				mesh.vertex(root + a * wide + Vector3(0, low, 0), normal, shade * 0.8, 0.8)
				mesh.vertex(root + b * wide + Vector3(0, low, 0), normal, shade * 0.8, 0.8)
				mesh.vertex(root + Vector3(0, low + 0.12 * size, 0), normal, shade * 1.1, 0.9)
	_leaves(mesh, 6, 0.22)
	return mesh.commit()
