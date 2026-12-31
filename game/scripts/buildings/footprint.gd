class_name Footprint
extends Node3D

## Footprint
##
## The ground that what the player put down stands on. As a child of a
## building or a torch it has the dressing there make way (MakesWay) from
## the moment it is placed, wherever it is moved to, until it is gone.

const GROUP: StringName = &"footprints"

## In the parent's own space, x and z.
var _area: Rect2
## Where it stands, without the scale of a torch that shrinks as it goes out.
var _place: Transform3D
var _is_placed: bool = false


func _init(area: Rect2) -> void:
	name = "Footprint"
	_area = area
	set_notify_transform(true)
	add_to_group(GROUP)


## Metres from `point` (x and z in the world) to its edge, 0 inside.
func distance_to(point: Vector2) -> float:
	var own: Vector3 = _place.inverse() * Vector3(point.x, _place.origin.y, point.y)
	var flat: Vector2 = Vector2(own.x, own.z)
	return flat.distance_to(flat.clamp(_area.position, _area.end))


## The upright box round it in the world, x and z.
func bounds() -> Rect2:
	var box: AABB = _place * AABB(Vector3(_area.position.x, 0.0, _area.position.y), Vector3(_area.size.x, 0.0, _area.size.y))
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)


func _notification(what: int) -> void:
	# Comes once after it enters the tree and once a frame while it moves,
	# so not where a building is born before it is put in its place.
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		var now: Transform3D = global_transform.orthonormalized()
		if _is_placed and now.is_equal_approx(_place):
			return
		_place = now
		_is_placed = true
		get_tree().call_group(MakesWay.GROUP, &"follow", self)
	elif what == NOTIFICATION_EXIT_TREE:
		get_tree().call_group(MakesWay.GROUP, &"release", self)
