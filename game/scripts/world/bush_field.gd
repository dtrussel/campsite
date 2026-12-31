class_name BushField
extends RefCounted

## BushField
##
## The bushes that are only there to look at: round mounds of leaves,
## some in white or yellow flower. They frame the camp in groups, a big
## one with small ones leaning on it and flowers at its foot, and stand
## in the groves and the forest wall. Lower, darker and plainer
## than the berry bush, and never with anything red. PlantFields: Bushes,
## FloweringBushes, and BushShadows, which casts for both. Plain ones make
## the foot of the forest wall all round the map (build_wall).

## The camp's groups: where, how big, and whether it flowers. They stand
## in the corners between the mob lanes, off the paths out to the groves.
const GROUPS: Array = [
	[Vector2(-6.5, -3.8), 1.1, true], [Vector2(-5.6, -5.0), 0.8, false],
	[Vector2(-3.6, -7.6), 1.0, false],
	[Vector2(5.8, -6.6), 0.95, true], [Vector2(8.0, -3.5), 1.1, false],
	[Vector2(-5.7, 3.7), 1.05, false], [Vector2(-3.7, 6.5), 1.1, true],
	[Vector2(5.0, 6.9), 0.9, true], [Vector2(9.2, 3.6), 1.15, false],
]
## The bushes at the foot of the forest wall: how many are tried on each
## side of the map, between which distances from its middle, and how near
## to a lane's middle.
const WALL_TRIES: int = 100
const WALL_BAND: Vector2 = Vector2(18.3, 23.0)
const WALL_LANE: float = 4.6
## They stand in clumps: metres of forest edge to each clump and gap.
const WALL_CLUMPS: float = 5.0
const TONES: Array[Color] = [Color(0.10, 0.25, 0.15), Color(0.15, 0.35, 0.15), Color(0.25, 0.46, 0.15), Color(0.39, 0.58, 0.18),
	Color(0.54, 0.69, 0.23)]
const SHADES: Array[Color] = [Color(1.0, 1.0, 1.0), Color(0.93, 0.98, 0.96), Color(1.05, 1.02, 0.94)]
const WHITE: Color = Color(1.0, 0.98, 0.93)
const YELLOW: Color = Color(1.0, 0.8, 0.2)

## Spots for flowers at the camp bushes' feet, with whether they are
## white (FlowerField.build).
var beds: Array = []

var _taken: Callable
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _plain: Array[Transform3D] = []
var _flowering: Array[Transform3D] = []


## `taken` tells whether something stands within a margin of a spot:
## func(spot: Vector2, margin: float) -> bool.
func _init(taken: Callable) -> void:
	_taken = taken
	_rng.seed = 7707


## `wild`: the bushes outside the camp in flower, and `wild_plain`: those
## that are not.
func build(world: Node3D, wild: Array[Transform3D], wild_plain: Array[Transform3D]) -> void:
	for group: Array in GROUPS:
		_grow_group(group[0], group[1], group[2])
	_flowering.append_array(wild)
	_plain.append_array(wild_plain)
	var plain: ArrayMesh = _bush(false)
	_plant(world, "Bushes", plain, _plain, 0.03, 0.12)
	_plant(world, "FloweringBushes", _bush(true), _flowering, 0.03, 0.12)
	_plant(world, "BushShadows", _shadow(plain.get_aabb()), _plain + _flowering, 0.0, 0.0).cast_only()


## The forest's edge: bushes in clumps before its trees and between them,
## largest at the back. A PlantField for each side of the map, drawn only
## when it is in the picture, so the camp pays nothing for them.
func build_wall(world: Node3D) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1207
	var mesh: ArrayMesh = _bush(false)
	var sides: Dictionary = {"North": Vector2.UP, "East": Vector2.RIGHT, "South": Vector2.DOWN, "West": Vector2.LEFT}
	for side: String in sides:
		var spots: Array[Transform3D] = []
		for i in WALL_TRIES:
			var along: float = rng.randf_range(-WALL_BAND.y, WALL_BAND.y)
			var back: float = rng.randf()
			var size: float = lerpf(0.75, 1.6, back) * rng.randf_range(0.85, 1.15)
			var turn: float = rng.randf() * TAU
			var p: Vector2 = sides[side] * lerpf(WALL_BAND.x, WALL_BAND.y, back) + (sides[side] as Vector2).orthogonal() * along
			if absf(along) < WALL_LANE or sin(along * TAU / WALL_CLUMPS + 1.3 * back) < -0.35 \
					or _taken.call(p, 0.4 * size) or WorldLayout.dirt_edge(p) < 0.5 * size:
				continue
			if spots.any(func(other: Transform3D) -> bool:
					return other.origin.distance_to(Vector3(p.x, 0, p.y)) < 0.42 * (size + other.basis.get_scale().x)):
				continue
			spots.append(standing(p, size, turn))
		var field: PlantField = _plant(world, "WallBushes" + side, mesh, spots, 0.03, 0.06)
		field.custom_aabb = AABB()  # its own: only so is it left out when it is out of sight


func _plant(world: Node3D, kind: String, mesh: ArrayMesh, spots: Array[Transform3D], wind: float, gold: float) -> PlantField:
	var colours: Array[Color] = []
	for i in spots.size():
		colours.append(SHADES[i % SHADES.size()])
	var field: PlantField = PlantField.new(kind, mesh, spots, colours, wind, gold)
	world.add_child(field)
	return field


func _grow_group(at: Vector2, size: float, flowers: bool) -> void:
	_grow(at, size, flowers)
	var turn: float = _rng.randf() * TAU
	for i in 2:
		var small: float = size * _rng.randf_range(0.5, 0.68)
		_grow(at + Vector2.from_angle(turn + i * 2.3) * 0.62 * (size + small) * 0.72, small, false)
	# On the side the camera and the sun see.
	for i in 5:
		var angle: float = PI * 0.5 + (i - 2) * 0.62 + _rng.randf_range(-0.15, 0.15)
		beds.append([at + Vector2.from_angle(angle) * (size * 0.62 + _rng.randf_range(0.1, 0.35)), i % 5 < 3 or flowers])


func _grow(p: Vector2, size: float, flowers: bool) -> void:
	if WorldLayout.dirt_edge(p) < 0.35 * size or _taken.call(p, 0.35 * size) or WorldLayout.is_fought_on(p):
		return
	(_flowering if flowers else _plain).append(standing(p, size, _rng.randf() * TAU))


static func standing(p: Vector2, size: float, turn: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(p.x, 0.0, p.y))


## A mound of leafy lobes, painted in clear steps from teal-dark at the
## ground and between the lobes to yellow-green on their crowns (about 1 m
## wide, 0.65 m tall).
func _bush(flowers: bool) -> ArrayMesh:
	var mesh: PlantMesh = PlantMesh.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 77
	_dome(mesh, 7, [Vector2(0.4, 0.0), Vector2(0.42, 0.2), Vector2(0.26, 0.44), Vector2(0.0, 0.54)], TONES[0].lerp(TONES[1], 0.5))
	var lobes: Array[Vector4] = [Vector4(0.03, 0.44, -0.02, 0.22)]  # middle and radius
	for i in 4:
		var angle: float = TAU * i / 4 + 0.5
		lobes.append(Vector4(cos(angle) * 0.25, 0.31 + 0.05 * (i % 2), sin(angle) * 0.25, 0.22))
	for i in 6:
		var angle: float = TAU * i / 6 + 0.2
		lobes.append(Vector4(cos(angle) * 0.38, 0.13, sin(angle) * 0.38, 0.19))
	for lobe in lobes:
		_cover(mesh, rng, lobe, lobes)
	if flowers:
		for i in 9:
			var angle: float = i * 2.4
			var far: float = 0.42 * sqrt((i + 0.5) / 9.0)
			var out: Vector3 = Vector3(cos(angle), 0, sin(angle))
			mesh.blossom(out * far + Vector3(0, 0.7 - far * far * 1.6, 0), (Vector3.UP + out * far * 1.8).normalized(), 0.08, 5,
				WHITE if i % 3 > 0 else YELLOW, Color(1.0, 0.66, 0.14), 0.6, i)
	return mesh.commit()


## Lays leaves over a lobe like shingles, but for those that face the
## middle of the bush or sit deep in another lobe.
func _cover(mesh: PlantMesh, rng: RandomNumberGenerator, lobe: Vector4, lobes: Array[Vector4]) -> void:
	const LEAVES: int = 20
	var middle: Vector3 = Vector3(lobe.x, lobe.y, lobe.z)
	var radius: float = lobe.w
	var outward: Vector3 = Vector3(middle.x, 0.1 + middle.y * 0.4, middle.z).normalized() if middle.y < 0.42 else Vector3.UP
	for k in LEAVES:
		var y: float = 1.0 - 2.0 * (k + 0.3) / LEAVES
		var ring: float = sqrt(1.0 - y * y)
		var out: Vector3 = Vector3(cos(k * 2.39996) * ring, y, sin(k * 2.39996) * ring)
		var spot: Vector3 = middle + out * radius * 0.92
		if out.dot(outward) < -0.05 or spot.y < 0.04 or lobes.any(func(other: Vector4) -> bool:
				return other != lobe and spot.distance_to(Vector3(other.x, other.y, other.z)) < other.w * 0.8):
			continue
		var down: Vector3 = Vector3(rng.randfn(0, 0.35), -1.0, rng.randfn(0, 0.35)) + outward * 0.3
		var along: Vector3 = ((down - out * down.dot(out)).normalized() + out * 0.22).normalized()
		# Steps by height on the lobe, a little by height in the bush.
		var light: float = clampf(0.32 + spot.y * 0.42 + y * 0.42 + rng.randf_range(-0.06, 0.06), 0.0, 0.999)
		var tone: int = int(light * TONES.size())
		mesh.leaflet(spot - along * 0.08, along, along.cross(out).normalized(), rng.randf_range(0.17, 0.21), rng.randf_range(0.16, 0.19),
			TONES[maxi(tone - 2, 0)], TONES[tone], (out + outward * 0.4 + Vector3.UP * 0.35).normalized(), spot.y,
			1.0 if tone >= 3 else 0.0)


## What casts for a bush. Two empty triangles make it as wide as the bush
## itself, `room`: a building hides both from the same distance (MakesWay).
func _shadow(room: AABB) -> ArrayMesh:
	var mesh: PlantMesh = PlantMesh.new()
	_dome(mesh, 7, [Vector2(0.4, 0.0), Vector2(0.46, 0.18), Vector2(0.3, 0.46), Vector2(0.0, 0.56)], Color.WHITE)
	for corner in [room.position, room.end]:
		for i in 3:
			mesh.vertex(Vector3(corner.x, 0.0, corner.z), Vector3.UP, Color.WHITE)
	return mesh.commit()


## A closed mound of `sides` sides through `rings` (radius, height), the
## last of them its top.
func _dome(mesh: PlantMesh, sides: int, rings: Array[Vector2], colour: Color) -> void:
	for ring in rings.size() - 1:
		var low: Vector2 = rings[ring]
		var high: Vector2 = rings[ring + 1]
		for i in sides:
			var a: Vector3 = Vector3(cos(TAU * i / sides), 0, sin(TAU * i / sides))
			var b: Vector3 = Vector3(cos(TAU * (i + 1) / sides), 0, sin(TAU * (i + 1) / sides))
			var corners: Array[Vector3] = [a * low.x + Vector3(0, low.y, 0), a * high.x + Vector3(0, high.y, 0), b * low.x + Vector3(0, low.y, 0)]
			if high.x > 0.0:
				corners.append_array([a * high.x + Vector3(0, high.y, 0), b * high.x + Vector3(0, high.y, 0), b * low.x + Vector3(0, low.y, 0)])
			for corner in corners:
				mesh.vertex(corner, (Vector3(corner.x, 0, corner.z) + Vector3.UP * 0.5).normalized(), colour, corner.y)
