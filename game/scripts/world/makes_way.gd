class_name MakesWay
extends Node

## MakesWay
##
## Dressing that is hidden while a building, a blueprint or a torch (a
## Footprint) stands on it, and comes back when it is gone. One call has
## something join, before or after it enters the tree:
##
##   MakesWay.join(pebble)          one small model, hidden as a whole
##   MakesWay.join(tufts, spots)    a MultiMeshInstance3D, each instance by
##                                  itself; `spots` is where they stand
##
## In a scene of its own (MushroomPatch) a node with this script under the
## model does the same as the first.
##
## PlantFields join by themselves. How wide a thing is comes from its
## mesh, as a circle, so a long plank goes a little before a wall touches
## its side. Several things in one mesh can only go together: keep that to
## what lies close together. It works out nothing between one change of a
## Footprint and the next. The build-mode ghost hides nothing.

const GROUP: StringName = &"makes_way"
## Metres to a side of the squares that instances are looked up by.
const CELL: float = 1.0
const GONE: Basis = Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)

var _dressing: Node3D = null
## Where each instance stands in the dressing's own space; none for a
## single model.
var _spots: Array[Transform3D] = []
## Per instance (a single model has one): its middle on the ground and how
## far it reaches from there, in metres.
var _middles: PackedVector2Array = []
var _reaches: PackedFloat32Array = []
var _widest: float = 0.0
## Vector2i -> the instances whose middle is in that square.
var _cells: Dictionary = {}
## Footprint -> the instances under it, and how many Footprints are on each.
var _under: Dictionary = {}
var _covers: PackedInt32Array = []


static func join(dressing: Node3D, spots: Array[Transform3D] = []) -> void:
	var part: MakesWay = MakesWay.new()
	part.name = "MakesWay"
	part._spots = spots
	dressing.add_child(part)


## How `dressing` takes part, or null when it does not.
static func of(dressing: Node) -> MakesWay:
	return dressing.get_node_or_null(^"MakesWay") as MakesWay


## Whether something stands on instance `i` (0 for a single model).
func is_hidden(i: int = 0) -> bool:
	return _covers[i] > 0


func _ready() -> void:
	add_to_group(GROUP)
	_dressing = get_parent() as Node3D
	_measure()
	for footprint: Footprint in get_tree().get_nodes_in_group(Footprint.GROUP):
		follow(footprint)


## Hides what is under `footprint` where it stands now, and brings back
## what it has left.
func follow(footprint: Footprint) -> void:
	_set_under(footprint, _find_under(footprint))


## `footprint` is gone.
func release(footprint: Footprint) -> void:
	_set_under(footprint, [])


func _set_under(footprint: Footprint, now: PackedInt32Array) -> void:
	var before: PackedInt32Array = _under.get(footprint, PackedInt32Array())
	# Up before down, so that what stays covered does not change at all.
	for i in now:
		_covers[i] += 1
		if _covers[i] == 1:
			_show(i, false)
	for i in before:
		_covers[i] -= 1
		if _covers[i] == 0:
			_show(i, true)
	if now.is_empty():
		_under.erase(footprint)
	else:
		_under[footprint] = now


func _show(i: int, shown: bool) -> void:
	if _spots.is_empty():
		_dressing.visible = shown
	else:
		# Not visible_instance_count: the graphics quality thins with it.
		(_dressing as MultiMeshInstance3D).multimesh.set_instance_transform(i,
			_spots[i] if shown else Transform3D(GONE, _spots[i].origin))


func _find_under(footprint: Footprint) -> PackedInt32Array:
	var found: PackedInt32Array = []
	var near: Rect2 = footprint.bounds().grow(_widest)
	var first: Vector2i = _cell(near.position)
	var last: Vector2i = _cell(near.end)
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			for i: int in _cells.get(Vector2i(x, y), []):
				if footprint.distance_to(_middles[i]) < _reaches[i]:
					found.append(i)
	return found


func _measure() -> void:
	var box: AABB = _box_of_meshes()
	var places: Array[Transform3D] = [_dressing.global_transform]
	if not _spots.is_empty():
		places.assign(_spots.map(func(spot: Transform3D) -> Transform3D: return _dressing.global_transform * spot))
	for i in places.size():
		var middle: Vector3 = places[i] * box.get_center()
		_middles.append(Vector2(middle.x, middle.z))
		_reaches.append(maxf(box.size.x, box.size.z) * 0.5 * places[i].basis.x.length())
		_widest = maxf(_widest, _reaches[i])
		var cell: Vector2i = _cell(_middles[i])
		if not _cells.has(cell):
			_cells[cell] = []
		_cells[cell].append(i)
	_covers.resize(places.size())


## The box round one instance, or round all meshes of a single model.
func _box_of_meshes() -> AABB:
	if not _spots.is_empty():
		return (_dressing as MultiMeshInstance3D).multimesh.mesh.get_aabb()
	var to_own: Transform3D = _dressing.global_transform.affine_inverse()
	var box: AABB = AABB()
	var meshes: Array[Node] = _dressing.find_children("*", "MeshInstance3D", true, false)
	if _dressing is MeshInstance3D:
		meshes.append(_dressing)
	for i in meshes.size():
		var mesh: MeshInstance3D = meshes[i] as MeshInstance3D
		var own: AABB = to_own * mesh.global_transform * mesh.get_aabb()
		box = own if i == 0 else box.merge(own)
	return box


func _cell(p: Vector2) -> Vector2i:
	return Vector2i((p / CELL).floor())
