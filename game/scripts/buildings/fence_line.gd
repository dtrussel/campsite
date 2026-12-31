class_name FenceLine
extends RefCounted

## FenceLine
##
## A straight row of fences or walls drawn with one drag. It runs from
## where the drag began, along the first piece or at a right angle to it,
## to the cursor; pieces turn to lie along it. A drag too short for a
## second piece is a click: one piece, as it was shown.

const MAX_PIECES: int = 16

var _cursor_at_start: Vector3
var _first: Transform3D
var _size: Vector3
var _joined: FenceSnap.Spot


## A drag begun with the cursor at `cursor` and the first piece at
## `first`; `joined` is the spot it snapped to, if it did.
func _init(cursor: Vector3, first: Transform3D, size: Vector3, joined: FenceSnap.Spot = null) -> void:
	_cursor_at_start = cursor
	_first = first
	_size = size
	_joined = joined


## Where the pieces go with the cursor at `cursor`, the first one first.
## `pieces` are those that stand (FenceSnap.standing).
func places(cursor: Vector3, pieces: Array[FenceSnap.Piece]) -> Array[Transform3D]:
	var moved: Vector3 = cursor - _cursor_at_start
	if Vector2(moved.x, moved.z).length() < _size.x * 0.5:
		return [_first]
	var along: Vector3 = _first.basis.x
	var across: Vector3 = _first.basis.z
	var is_across: bool = absf(moved.dot(across)) > absf(moved.dot(along))
	var way: Vector3 = across * signf(moved.dot(across)) if is_across else along * signf(moved.dot(along))
	var start: Transform3D = _first
	if is_across:
		start.basis = _first.basis.rotated(Vector3.UP, PI * 0.5)
	if _joined != null:
		var spot: FenceSnap.Spot = FenceSnap.find(_joined.end + way * _size.x * 0.5,
			start.basis.get_euler().y, _size, pieces)
		if spot != null:
			start = spot.place
	var count: int = clampi(1 + roundi((cursor - start.origin).dot(way) / _size.x), 1, MAX_PIECES)
	if count == 1:
		return [_first]
	var out: Array[Transform3D] = []
	for i in count:
		out.append(Transform3D(start.basis, start.origin + way * _size.x * i))
	return out


## Which pieces are placed: those that fit (`fits`), from the first on,
## for as long as `stash` (item id -> count) pays `cost` for each.
static func paid(fits: Array[bool], cost: Dictionary, stash: Dictionary) -> Array[bool]:
	var left: Dictionary = stash.duplicate()
	var out: Array[bool] = []
	for is_free in fits:
		var is_paid: bool = is_free and cost.keys().all(func(id: Variant) -> bool:
			return int(left.get(id, 0)) >= int(cost[id]))
		if is_paid:
			for id in cost:
				left[id] = int(left.get(id, 0)) - int(cost[id])
		out.append(is_paid)
	return out
