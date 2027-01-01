class_name FenceRow
extends RefCounted

## FenceRow
##
## The ghosts of a row of fences or walls while it is being drawn: green
## what will be placed, red what does not fit or cannot be paid for.
## Where its pieces go is FenceLine's.

var _definition: BuildingDefinition
var _line: FenceLine
## The building ghost of build mode; the row adds the others itself.
var _first: BuildGhost
var _more: Array[BuildGhost] = []
## Which pieces would be placed, the first one first.
var _paid: Array[bool] = []


func _init(definition: BuildingDefinition, line: FenceLine, first: BuildGhost) -> void:
	_definition = definition
	_line = line
	_first = first


## Lays the row from where the drag began to `cursor`, for a party that
## pays `cost` a piece. Returns whether any of it would be placed.
func lay(cursor: Vector3, cost: Dictionary) -> bool:
	var places: Array[Transform3D] = _line.places(cursor, FenceSnap.standing(_first.get_tree(), _definition.snap_family))
	while _more.size() < places.size() - 1:
		var ghost: BuildGhost = BuildGhost.new(_definition)
		_first.get_parent().add_child(ghost)
		_more.append(ghost)
	while _more.size() > places.size() - 1:
		_more.pop_back().queue_free()
	var fits: Array[bool] = []
	for i in places.size():
		var ghost: BuildGhost = _ghost(i)
		ghost.visible = true
		ghost.global_transform = places[i]
		fits.append(ghost.blockers().is_empty())
	var stash: Dictionary = {}
	for id in cost:
		stash[id] = ResourceManager.get_count(StringName(id))
	_paid = FenceLine.paid(fits, cost, stash)
	return _paid.has(true)


## Colours each piece by whether it would be placed.
func show_paid() -> void:
	for i in _paid.size():
		_ghost(i).show_valid(_paid[i])


## Whether it is one piece: the drag was a click.
func is_single() -> bool:
	return _more.is_empty()


## Where the pieces that would be placed are.
func paid_places() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in _paid.size():
		if _paid[i]:
			out.append(_ghost(i).global_transform)
	return out


## Removes the ghosts it added.
func drop() -> void:
	for ghost in _more:
		ghost.queue_free()
	_more.clear()
	_paid.clear()


func _ghost(index: int) -> BuildGhost:
	return _first if index == 0 else _more[index - 1]
