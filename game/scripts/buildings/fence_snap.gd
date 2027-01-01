class_name FenceSnap
extends RefCounted

## FenceSnap
##
## Where a building of a snap family (BuildingDefinition.snap_family)
## lines up with one that stands: end to end in the same direction, or at
## a right angle over the end, so that no gap is left. Only the ends of a
## piece draw; near its middle the cursor is free.

## Metres from the cursor to the middle of the new piece within which it
## snaps there. More than half a fence, so that the very end is near.
const REACH: float = 0.9
## Pieces that share less than this (metres) touch and do not overlap.
const TOUCH: float = 0.02
## The depth of the family's thinnest pieces (metres). All of them stand on
## the same lines, this wide, so that any can take another's place; what a
## wall is deeper reaches past its line to both sides.
const LINE_DEPTH: float = 0.3


## A piece that stands: its place, and its size with the length along x.
class Piece:
	var place: Transform3D
	var size: Vector3

	func _init(at: Transform3D, of_size: Vector3) -> void:
		place = at
		size = of_size


## Where the new piece goes, and the end it joins there.
class Spot:
	var place: Transform3D
	var end: Vector3

	func _init(at: Transform3D, joined_end: Vector3) -> void:
		place = at
		end = joined_end


## The buildings and blueprints of `family`, less `except` (one that is
## being moved).
static func standing(tree: SceneTree, family: StringName, except: Building = null) -> Array[Piece]:
	var out: Array[Piece] = []
	if family == &"":
		return out
	for node in tree.get_nodes_in_group(Building.BUILDINGS_GROUP):
		var building: Building = node as Building
		if building == null or building == except or not building.is_standing() or building.definition == null:
			continue
		if building.definition.snap_family == family:
			out.append(Piece.new(building.global_transform, building.definition.footprint_size))
	return out


## The free spot at an end of `pieces` nearest to `cursor` for a piece of
## `size` turned to about `yaw`, or null when there is none in reach.
static func find(cursor: Vector3, yaw: float, size: Vector3, pieces: Array[Piece]) -> Spot:
	var best: Spot = null
	var best_distance: float = REACH
	for piece in pieces:
		for spot in _spots(piece, yaw, size):
			var distance: float = Ground.distance(spot.place.origin, cursor)
			if distance < best_distance and _is_free(spot.place, size, pieces):
				best = spot
				best_distance = distance
	return best


static func _spots(piece: Piece, yaw: float, size: Vector3) -> Array[Spot]:
	var own_yaw: float = piece.place.basis.get_euler().y
	var quarters: int = roundi(angle_difference(own_yaw, yaw) / (PI * 0.5))
	var turned: Basis = Basis(Vector3.UP, own_yaw + quarters * PI * 0.5)
	var across: Vector3 = piece.place.basis.z.normalized()
	var out: Array[Spot] = []
	for side in [-1.0, 1.0]:
		var outward: Vector3 = piece.place.basis.x.normalized() * side
		var end: Vector3 = piece.place.origin + outward * piece.size.x * 0.5
		if quarters % 2 == 0:
			out.append(Spot.new(Transform3D(turned, end + outward * size.x * 0.5), end))
			continue
		# Over the end, its outer side flush with the piece's own line.
		for way in [-1.0, 1.0]:
			var middle: Vector3 = end + outward * LINE_DEPTH * 0.5 + across * way * (size.x - LINE_DEPTH) * 0.5
			out.append(Spot.new(Transform3D(turned, middle), end))
	return out


static func _is_free(place: Transform3D, size: Vector3, pieces: Array[Piece]) -> bool:
	var own: Piece = Piece.new(place, size)
	for piece in pieces:
		if overlap(own, piece):
			return false
	return true


## Whether two pieces of the family stand in one another. At a right angle
## only their lines count: a wall that a corner fence was upgraded to
## reaches a little into the place beside it.
static func overlap(a: Piece, b: Piece) -> bool:
	var is_corner: bool = absf(a.place.basis.x.normalized().dot(b.place.basis.x.normalized())) < 0.5
	return not Geometry2D.intersect_polygons(_ground_of(a, is_corner), _ground_of(b, is_corner)).is_empty()


static func _ground_of(piece: Piece, is_line: bool) -> PackedVector2Array:
	return outline(piece.place, Vector3(piece.size.x, piece.size.y, minf(piece.size.z, LINE_DEPTH) if is_line else piece.size.z))


## The ground a footprint of `size` covers at `place`, drawn in so that
## touching is not overlapping.
static func outline(place: Transform3D, size: Vector3) -> PackedVector2Array:
	var half: Vector2 = Vector2(size.x - TOUCH, size.z - TOUCH) * 0.5
	var out: PackedVector2Array = []
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var point: Vector3 = place * Vector3(corner.x * half.x, 0.0, corner.y * half.y)
		out.append(Vector2(point.x, point.z))
	return out
