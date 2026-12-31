class_name GrovePlants
extends RefCounted

## GrovePlants
##
## What grows in the four groves and nowhere else: ferns in the shade,
## thickest under the pines; beds of reeds and lily pads at the pond;
## toadstools, most of them in the ring round the old stump. Four
## PlantFields: Ferns, Reeds, LilyPads and Toadstools. The meadow's
## flowers and the bushes reach into the groves too (`beds` and `bushes`),
## which ties them to the camp. It has its own random numbers and reserves
## no spots, so that no change here moves anything else.

## Ferns grow in groups, a big one with small ones beside it: how many
## groups in each grove, by its place in WorldLayout.GROVES.
const FERN_GROUPS: Dictionary = {0: 19, 1: 4, 2: 8, 3: 3}
## Beds on the pond's shore, in degrees from east to south, and how many
## clumps stand in each. The shore where the path arrives stays open.
const REED_BEDS: Array = [[-108.0, 5], [-62.0, 7], [-18.0, 5], [22.0, 6], [178.0, 3]]
const PADS: Array[Vector2] = [Vector2(1.5, -1.2), Vector2(0.4, -1.9), Vector2(2.1, 0.1), Vector2(1.0, 1.7), Vector2(-1.7, -1.1), Vector2(-0.9, 1.0)]
## The ring round the old stump: metres from its middle, and how many
## toadstools it would have if nothing stood in the way.
const RING: float = 2.65
const IN_RING: int = 15
## The brown mushrooms (scenery) that stand in the ring instead of one.
const MUSHROOMS: Vector2 = Vector2(12.2, 9.6)
## [where, size, whether it flowers]
const BUSHES: Array = [
	[Vector2(6.3, -9.6), 0.95, true], [Vector2(15.8, -10.2), 1.1, false],
	[Vector2(-13.6, 5.2), 1.05, false], [Vector2(-12.4, 10.6), 0.9, true],
	[Vector2(15.9, 10.4), 1.15, true], [Vector2(9.9, 15.4), 1.0, true], [Vector2(15.3, 15.2), 1.1, false],
]
const RED: Color = Color(0.98, 0.2, 0.12)
const CREAM: Color = Color(1.0, 0.93, 0.8)

## Spots for flowers, each with whether they are white (FlowerField.build):
## a white ring outside the toadstools', and the pond's near shore.
var beds: Array = []

var _taken: Callable
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## `taken` tells whether something stands within a margin of a spot:
## func(spot: Vector2, margin: float) -> bool.
func _init(taken: Callable) -> void:
	_taken = taken
	_rng.seed = 1111


## `toadstools`: those that stand elsewhere in the groves.
func build(world: Node3D, toadstools: Array[Transform3D]) -> void:
	_plant(world, "Ferns", _fern(), _fern_spots(), [Color(0.9, 0.97, 0.94), Color(1.0, 1.0, 1.0), Color(1.1, 1.05, 0.92)], 0.05, 0.2)
	_plant(world, "Reeds", _reed(), _reed_spots(), [Color(0.95, 1.0, 0.92), Color(1.08, 1.04, 0.95)], 0.08, 0.25)
	_plant(world, "LilyPads", _pads(), _pad_spots(), [Color.WHITE], 0.01, 0.0)
	_plant(world, "Toadstools", _toadstools(), _toadstool_spots() + toadstools, [Color.WHITE], 0.0, 0.0)
	var middle: Vector2 = WorldLayout.OLD_STUMP
	for i in 24:
		beds.append([middle + Vector2.from_angle(TAU * i / 24) * (RING + 0.55 + 0.3 * (i % 2)), true])
	for i in 9:
		beds.append([WorldLayout.POND_CENTRE + Vector2.from_angle(deg_to_rad(148.0 + 5.0 * i)) * (WorldLayout.POND_RADIUS + 1.6 + 0.35 * (i % 3)), i % 3 > 0])


func bushes(flowering: bool) -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	for bush: Array in BUSHES:
		if bush[2] == flowering:
			spots.append(BushField.standing(bush[0], bush[1], bush[0].x))
	return spots


func _plant(world: Node3D, kind: String, mesh: ArrayMesh, spots: Array[Transform3D], shades: Array[Color], wind: float, gold: float) -> void:
	var colours: Array[Color] = []
	for i in spots.size():
		colours.append(shades[i % shades.size()])
	var field: PlantField = PlantField.new(kind, mesh, spots, colours, wind, gold)
	if kind == "Ferns":
		field.add_to_group(GraphicsQuality.GRASS)  # Low thins them out; the rest are few
	if kind == "Reeds" or kind == "LilyPads":
		field.custom_aabb = AABB()  # its own: they are all at the pond, and not drawn away from it
	world.add_child(field)


## Off paths, the pond, the mob lanes and what can be gathered.
func _is_free(p: Vector2, margin: float) -> bool:
	return not (_taken.call(p, margin) or WorldLayout.on_path(p, margin) or WorldLayout.in_pond(p, 1.0 + margin) or WorldLayout.in_lane(p))


## The big ones first, so that Low, which draws the first half, keeps some
## of every group.
func _fern_spots() -> Array[Transform3D]:
	var big: Array[Transform3D] = []
	var small: Array[Transform3D] = []
	for index: int in FERN_GROUPS:
		var grove: Array = WorldLayout.GROVES[index]
		var made: int = 0
		for attempt in 400:
			if made == FERN_GROUPS[index]:
				break
			var p: Vector2 = grove[1] + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * (float(grove[2]) + 1.5)
			if p.length() < 9.0 or not _is_free(p, 0.45) or big.any(func(other: Transform3D) -> bool:
					return Vector2(other.origin.x, other.origin.z).distance_to(p) < 1.5):
				continue
			big.append(BushField.standing(p, _rng.randf_range(1.25, 1.6), _rng.randf() * TAU))
			var turn: float = _rng.randf() * TAU
			for i in 2:
				var q: Vector2 = p + Vector2.from_angle(turn + i * 1.9) * _rng.randf_range(0.62, 0.8)
				if _is_free(q, 0.3):
					small.append(BushField.standing(q, _rng.randf_range(0.7, 0.95), _rng.randf() * TAU))
			made += 1
	return big + small


func _reed_spots() -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	for bed: Array in REED_BEDS:
		for i in int(bed[1]):
			var angle: float = deg_to_rad(bed[0] + (i - (bed[1] - 1) * 0.5) * 5.5)
			var p: Vector2 = WorldLayout.POND_CENTRE + Vector2.from_angle(angle) * (WorldLayout.POND_RADIUS + (0.32 if i % 2 == 0 else -0.05))
			if not _taken.call(p, 0.2):
				spots.append(BushField.standing(p, _rng.randf_range(0.8, 1.15), _rng.randf() * TAU))
	return spots


func _pad_spots() -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	for pad in PADS:
		var spot: Transform3D = BushField.standing(WorldLayout.POND_CENTRE + pad, _rng.randf_range(0.85, 1.15), _rng.randf() * TAU)
		spot.origin.y = 0.04
		spots.append(spot)
	return spots


func _toadstool_spots() -> Array[Transform3D]:
	# Two families lean on the fallen trunk under the pines.
	var spots: Array[Transform3D] = [BushField.standing(Vector2(-11.7, -6.55), 1.15, 0.6), BushField.standing(Vector2(-13.7, -5.75), 0.85, 3.0)]
	for i in IN_RING:
		var p: Vector2 = WorldLayout.OLD_STUMP + Vector2.from_angle(TAU * i / IN_RING) * RING
		if not _taken.call(p, -0.1) and p.distance_to(MUSHROOMS) > 0.75:
			spots.append(BushField.standing(p, _rng.randf_range(0.8, 1.15), _rng.randf() * TAU))
	return spots


## Eight arching fronds, each a broad blade with a deeply notched edge:
## dark at the heart, light where they bend (about 0.4 m tall, 1 m wide).
func _fern() -> ArrayMesh:
	const STEPS: int = 5
	var mesh: PlantMesh = PlantMesh.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for i in 8:
		var angle: float = TAU * i / 8 + rng.randf_range(-0.2, 0.2)
		var out: Vector3 = Vector3(cos(angle), 0, sin(angle))
		var across: Vector3 = Vector3(-out.z, 0, out.x)
		var length: float = rng.randf_range(0.42, 0.56)
		var lift: float = rng.randf_range(0.3, 0.42)
		var rib: Callable = func(t: float) -> Vector3: return out * length * t + Vector3(0, lift * sin(t * PI * 0.72), 0)
		for k in STEPS:
			var from: float = float(k) / STEPS
			var to: float = float(k + 1) / STEPS
			var wide: float = 0.15 * [0.55, 1.0, 0.95, 0.7, 0.0][k]
			var foot: Color = Color(0.15, 0.34, 0.17).lerp(Color(0.34, 0.54, 0.2), from)
			var tip: Color = Color(0.24, 0.45, 0.18).lerp(Color(0.44, 0.62, 0.22), to)
			for side: float in ([1.0, -1.0] if k < STEPS - 1 else [1.0]):
				var shade: float = 1.08 if side > 0.0 else 0.86
				var edge: Vector3 = rib.call(minf(to + 0.14, 1.0)) + across * wide * side - Vector3(0, 0.02, 0)
				var normal: Vector3 = (Vector3.UP + out * 0.4).normalized()
				var root: Vector3 = rib.call(from) - (across * 0.05 if k == STEPS - 1 else Vector3.ZERO)
				var top: Vector3 = rib.call(to) if k < STEPS - 1 else rib.call(from) + across * 0.05
				if k == STEPS - 1:
					edge = rib.call(1.05)
				mesh.vertex(root, normal, foot * shade, from)
				mesh.vertex(top, normal, foot.lerp(tip, 0.6) * shade, to, to * 0.5)
				mesh.vertex(edge, normal, tip * shade, to, to * 0.5)
	return mesh.commit()


## A clump of broad upright leaves and three fat cattails (about 0.95 m).
func _reed() -> ArrayMesh:
	var mesh: PlantMesh = PlantMesh.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	for i in 6:
		var angle: float = TAU * i / 6 + rng.randf_range(-0.3, 0.3)
		var out: Vector3 = Vector3(cos(angle), 0, sin(angle))
		mesh.leaf(out * 0.05, (Vector3.UP + out * rng.randf_range(0.18, 0.5)).normalized(), Vector3(-out.z, 0, out.x), rng.randf_range(0.55, 0.85),
			0.1, 0.06, Color(0.13, 0.31, 0.17), Color(0.5, 0.64, 0.24), (Vector3.UP + out * 0.5).normalized(), Vector2(0.0, 0.9), 0.8, 0.1, 0.4)
	for head: Array in [[Vector3(0.05, 0.92, 0.02), 1.0], [Vector3(-0.1, 0.76, 0.05), 0.9], [Vector3(0.03, 0.66, -0.12), 0.8]]:
		var top: Vector3 = head[0]
		var size: float = head[1]
		var stem: Vector3 = Vector3(top.x * 0.4, 0, top.z * 0.4)
		for v: Vector3 in [stem - Vector3(0.014, 0, 0), stem + Vector3(0.014, 0, 0), top]:
			mesh.vertex(v, Vector3.UP, Color(0.42, 0.52, 0.2), v.y)
		_turned(mesh, top - Vector3(0, 0.24 * size, 0), 5, [Vector2(0.0, 0.0), Vector2(0.045, 0.03), Vector2(0.045, 0.19), Vector2(0.0, 0.24)],
			[Color(0.28, 0.14, 0.08), Color(0.36, 0.18, 0.09), Color(0.56, 0.31, 0.14), Color(0.7, 0.46, 0.22)], size, 0.8)
	return mesh.commit()


## Three round pads with a notch, a paler rim, and a white water lily on
## the biggest (about 1 m across).
func _pads() -> ArrayMesh:
	var mesh: PlantMesh = PlantMesh.new()
	for pad: Array in [[Vector3(0, 0, 0), 0.3, 0.4], [Vector3(0.42, 0, 0.16), 0.22, 2.6], [Vector3(-0.1, 0, 0.44), 0.17, 4.4]]:
		var sides: int = 9
		for k in sides:
			var from: float = pad[2] + (TAU - 0.6) * k / sides
			var to: float = pad[2] + (TAU - 0.6) * (k + 1) / sides
			var light: float = 1.08 if k % 2 == 0 else 0.94
			mesh.vertex(pad[0], Vector3.UP, Color(0.16, 0.38, 0.17) * light)
			mesh.vertex(pad[0] + Vector3(cos(from), 0.02, sin(from)) * pad[1], Vector3.UP, Color(0.42, 0.62, 0.22) * light)
			mesh.vertex(pad[0] + Vector3(cos(to), 0.02, sin(to)) * pad[1], Vector3.UP, Color(0.42, 0.62, 0.22) * light)
	for layer: Array in [[0.17, 0.05, 0.0], [0.12, 0.1, 0.4]]:
		mesh.blossom(Vector3(0.03, layer[1], 0.02), Vector3.UP, layer[0], 7, Color(1.0, 0.86, 0.9), Color(1.0, 0.75, 0.2), 0.0, layer[2])
	return mesh.commit()


## A family of three with fat red caps and cream spots, over a leaf or two
## (about 0.42 m tall).
func _toadstools() -> ArrayMesh:
	var mesh: PlantMesh = PlantMesh.new()
	for one: Array in [[Vector3(0, 0, 0), 1.0, 5], [Vector3(0.24, 0, 0.1), 0.62, 3], [Vector3(-0.09, 0, 0.23), 0.48, 3]]:
		var foot: Vector3 = one[0]
		var size: float = one[1]
		_turned(mesh, foot, 5, [Vector2(0.075, 0.0), Vector2(0.05, 0.27)], [CREAM * 0.62, CREAM * 0.85], size, 0.0)
		_turned(mesh, foot, 8, [Vector2(0.05, 0.25), Vector2(0.2, 0.22), Vector2(0.17, 0.34), Vector2(0.0, 0.42)],
			[CREAM * 0.5, RED * 0.62, RED, Color(1.0, 0.42, 0.22)], size, 0.0)
		for i in int(one[2]):
			var angle: float = i * 2.4 + size * 3.0
			var out: Vector3 = Vector3(cos(angle), 0, sin(angle)) * (0.03 if i == 0 else 0.128)
			var at: Vector3 = foot + (out + Vector3(0, 0.413 if i == 0 else 0.372, 0)) * size
			var up: Vector3 = (Vector3.UP + out * 7.0).normalized()
			var x: Vector3 = up.cross(Vector3(0.3, 0, 1)).normalized() * 0.044 * size
			var z: Vector3 = x.cross(up)
			for v: Vector3 in [x, z, -x, x, -x, -z]:
				mesh.vertex(at + v, up, CREAM)
	return mesh.commit()


## A shape turned round its upright axis: `outline` (radius, height) from
## the bottom up, each ring with its colour.
func _turned(mesh: PlantMesh, foot: Vector3, sides: int, outline: Array, colours: Array, size: float, sway: float) -> void:
	for ring in outline.size() - 1:
		var low: Vector2 = outline[ring]
		var high: Vector2 = outline[ring + 1]
		for k in sides:
			var a: Vector3 = Vector3(cos(TAU * k / sides), 0, sin(TAU * k / sides))
			var b: Vector3 = Vector3(cos(TAU * (k + 1) / sides), 0, sin(TAU * (k + 1) / sides))
			var slope: Vector3 = Vector3(0, low.x - high.x, 0) * 2.0
			var corners: Array = []
			if high.x > 0.0:
				corners.append_array([[a, low, ring], [a, high, ring + 1], [b, high, ring + 1]])
			else:
				corners.append_array([[a, low, ring], [a, high, ring + 1], [b, low, ring]])
			if high.x > 0.0 and low.x > 0.0:
				corners.append_array([[a, low, ring], [b, high, ring + 1], [b, low, ring]])
			for corner: Array in corners:
				var out: Vector3 = corner[0]
				var at: Vector2 = corner[1]
				mesh.vertex(foot + (out * at.x + Vector3(0, at.y, 0)) * size, (out * maxf(high.y - low.y, 0.02) + slope * 0.5).normalized(),
					colours[corner[2]] * (1.05 if k % 2 == 0 else 0.95), sway)
