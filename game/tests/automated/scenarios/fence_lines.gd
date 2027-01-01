extends "res://tests/automated/smoke_scenario.gd"

## Fences line up with one another and are drawn as a row, with the
## mouse, through the camera.

const FENCE_WOOD: int = 3

var _middle: Vector3 = Vector3.ZERO


func run() -> void:
	print("smoke: --- fence lines scenario ---")
	await _start_fresh_run()
	await _stand_by()
	await _check_snapping()
	await _check_row_partly_paid()
	await _check_row_round_something()
	await _check_row_from_a_blueprint()
	await _check_dropped_drags()
	await _check_gate()
	await _check_hole_beside_a_deeper_corner()
	await _check_other_buildings()
	BuildManager.exit_build_mode()


## Everyone out of the way and still, the camera on an open spot.
func _stand_by() -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	_middle = _open_ground()
	player.global_position = _middle + Vector3(0, 0, 3.2)
	for hero in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("companions"):
		hero.set_physics_process(false)
		if hero != player:
			(hero as Node3D).global_position = _middle + Vector3(1.5, 0, 3.2)
	_check(await _wait_until(func() -> bool:
		return absf(get_viewport().get_camera_3d().global_position.x - player.global_position.x) < 0.001, 10.0),
		"the camera is over the open ground")
	await _camera_settles()


## The middle of a clear patch for the rows, near the camp.
func _open_ground() -> Vector3:
	var space: PhysicsDirectSpaceState3D = get_viewport().find_world_3d().direct_space_state
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(9.0, 1.0, 5.0)
	query.shape = box
	query.collision_mask = BuildGhost.BLOCKING_LAYERS
	for ring in range(4, 13):
		for turn in 16:
			var at: Vector3 = Vector3(ring, 0, 0).rotated(Vector3.UP, turn * TAU / 16.0)
			query.transform = Transform3D(Basis(), at + Vector3(0, 0.6, 0))
			if space.intersect_shape(query).is_empty():
				return at
	_fail("there is open ground for a row of fences")
	return Vector3.ZERO


func _check_snapping() -> void:
	var fence: Building = _spawn_building(&"wooden_fence", _middle)
	_stock_wood(20)
	BuildManager.enter_build_mode(fence.definition)
	await _point_at(_middle + Vector3(1.9, 0, 0.25))
	_check(_ghosts().size() == 1 and _ghosts()[0].is_shown_valid
		and _ghosts()[0].global_position.distance_to(_middle + Vector3(1.6, 0, 0)) < 0.01,
		"near the end of a fence the ghost lines up end to end, and is green")
	await _click()
	var placed: Array[Building] = _blueprints()
	_check(placed.size() == 1 and placed[0].global_position.distance_to(_middle + Vector3(1.6, 0, 0)) < 0.01,
		"a plain click places one there")
	await _point_at(_middle + Vector3(3.4, 0, 0.2))
	_check(_ghosts()[0].is_shown_valid and _ghosts()[0].global_position.distance_to(_middle + Vector3(3.2, 0, 0)) < 0.01,
		"it lines up with a blueprint too")
	await _press(&"rotate_building")
	await _point_at(_middle + Vector3(2.6, 0, 0.9))
	_check(_ghosts()[0].is_shown_valid and _ghosts()[0].global_position.distance_to(_middle + Vector3(2.55, 0, 0.65)) < 0.01
		and absf(_ghosts()[0].global_basis.x.x) < 0.01, "R turns it to a corner at the end")
	for i in 3:
		await _press(&"rotate_building")
	await _point_at(_middle + Vector3(0.0, 0, 1.8))
	_check(_ghosts()[0].global_position.distance_to(_middle + Vector3(0, 0, 1.8)) < 0.1, "away from any it follows the mouse")
	await _point_at(_middle + Vector3(1.6, 0, 0))
	await _click()
	_check(_blueprints().is_empty() and ResourceManager.get_count(&"wood") == 20, "a click on a blueprint in a row still takes it back")
	await _clear(fence)


func _check_row_partly_paid() -> void:
	_stock_wood(8)
	BuildManager.enter_build_mode(BuildManager.get_definition(&"wooden_fence"))
	var from: Vector3 = _middle + Vector3(-2.4, 0, 0)
	await _drag(from, from + Vector3(4.9, 0, 0.3))
	_check(_ghosts().map(func(ghost: BuildGhost) -> bool: return ghost.is_shown_valid) == [true, true, false, false],
		"a drag of 4.8 m shows 4 fences, the 2 that 8 Wood pays green")
	_check(_blueprints().is_empty() and ResourceManager.get_count(&"wood") == 8, "nothing is placed or paid while dragging")
	await _let_go()
	var placed: Array[Building] = _blueprints()
	_check(placed.size() == 2 and ResourceManager.get_count(&"wood") == 2, "letting go places and pays for 2 (%d, %d Wood left)"
		% [placed.size(), ResourceManager.get_count(&"wood")])
	if placed.size() != 2:
		return
	_check(placed[0].global_position.distance_to(from) < 0.1
		and absf(placed[1].global_position.x - placed[0].global_position.x - 1.6) < 0.001, "from where the drag began, end to end")
	_check(_ghosts().size() == 1 and BuildManager.is_in_build_mode(), "build mode goes on with one ghost")
	_check(BuildManager.remove_blueprint(placed[0]) and ResourceManager.get_count(&"wood") == 2 + FENCE_WOOD
		and _blueprints().size() == 1, "one is taken back and refunded by itself")
	await _clear()


func _check_row_round_something() -> void:
	_stock_wood(9)
	var from: Vector3 = _middle + Vector3(-2.4, 0, 0)
	var crate: Building = _spawn_building(&"storage_crate", from + Vector3(1.6, 0, 0))
	BuildManager.enter_build_mode(BuildManager.get_definition(&"wooden_fence"))
	await _drag(from, from + Vector3(4.8, 0, 0))
	await _let_go()
	var spots: Array = _blueprints().map(func(building: Building) -> float: return roundf((building.global_position.x - from.x) / 1.6))
	_check(spots == [0.0, 2.0, 3.0] and ResourceManager.get_count(&"wood") == 0,
		"the piece that does not fit is skipped and costs nothing (%s)" % [spots])
	await _clear(crate)


## A drag that begins on an unstarted blueprint draws from there; only a
## click takes the blueprint back.
func _check_row_from_a_blueprint() -> void:
	_stock_wood(6)
	var from: Vector3 = _middle + Vector3(-2.4, 0, 0)
	var crate: Building = BuildManager.place_blueprint(BuildManager.get_definition(&"storage_crate"), Transform3D(Basis(), from), {})
	await _frames()
	BuildManager.enter_build_mode(BuildManager.get_definition(&"wooden_fence"))
	await _drag(from, from + Vector3(3.2, 0, 0))
	await _let_go()
	_check(is_instance_valid(crate) and crate.is_standing() and _blueprints().size() == 3 and ResourceManager.get_count(&"wood") == 0,
		"a drag begun on a blueprint leaves it, and places the pieces beyond it")
	await _point_at(from)
	await _click()
	_check(_blueprints().size() == 2, "a click takes it back")
	await _clear()


func _check_dropped_drags() -> void:
	_stock_wood(20)
	BuildManager.enter_build_mode(BuildManager.get_definition(&"wooden_fence"))
	for action: StringName in [&"cancel_build", &"pause"]:
		await _drag(_middle + Vector3(-2.4, 0, 0), _middle + Vector3(1.0, 0, 0))
		_check(_ghosts().size() == 3, "a row is shown")
		if action == &"pause":
			await _press_escape()
		else:
			await _button(MOUSE_BUTTON_RIGHT, true)
			await _button(MOUSE_BUTTON_RIGHT, false)
		_check(_ghosts().size() == 1 and BuildManager.is_in_build_mode() and not get_tree().paused,
			"%s ends the drag, not build mode" % action)
		await _let_go()
		_check(_blueprints().is_empty() and ResourceManager.get_count(&"wood") == 20, "and nothing is placed")
	await _clear()


func _check_gate() -> void:
	_stock_wood(20)
	var fence: Building = _spawn_building(&"wooden_fence", _middle)
	BuildManager.enter_build_mode(BuildManager.get_definition(&"gate"))
	await _drag(_middle + Vector3(1.8, 0, 0.2), _middle + Vector3(5.0, 0, 0.2))
	await _let_go()
	var placed: Array[Building] = _blueprints()
	_check(placed.size() == 1 and placed[0].definition.id == &"gate" and ResourceManager.get_count(&"wood") == 16
		and placed[0].global_position.distance_to(_middle + Vector3(1.6, 0, 0)) < 0.01,
		"a gate lines up with a fence, and a drag places just the one")
	_raise_rank(2)
	ResourceManager.add(&"stone", 10)
	ResourceManager.add(&"clay", 10)
	BuildManager.enter_build_mode(BuildManager.get_definition(&"reinforced_wall"))
	await _point_at(_middle + Vector3(3.4, 0, 0.2))
	_check(_ghosts()[0].is_shown_valid and _ghosts()[0].global_position.distance_to(_middle + Vector3(3.2, 0, 0)) < 0.01, "a wall lines up with a gate")
	await _point_at(_middle + Vector3(1.6, 0, 0.1))
	_check(not _ghosts()[0].is_shown_valid, "nothing else can stand on it")
	await _clear(fence)


## A corner fence that became a wall is deeper than it was. What falls out
## of the row beside it can still be put back, by a click or by a drag.
func _check_hole_beside_a_deeper_corner() -> void:
	print("smoke: --- a hole beside an upgraded corner ---")
	_raise_rank(3)
	var fence: Building = _spawn_building(&"wooden_fence", _middle + Vector3(-1.6, 0, 0))
	var corner: Building = _spawn_building(&"wooden_fence", _middle + Vector3(0.95, 0, 0.65))
	corner.rotation.y = PI * 0.5
	for id: StringName in [&"reinforced_wall", &"bramble_wall"]:
		_stock_wood(20)
		for item: StringName in [&"stone", &"clay", &"scrap"]:
			ResourceManager.add(item, 20)
		_check(Upgrade.order(corner, corner.definition.upgrades[0]), "the corner is upgraded")
		corner.add_build_progress(60.0)
		await _frames()
		corner = _piece_at(_middle + Vector3(0.95, 0, 0.65))
		_check(corner != null and corner.definition.id == id, "to a %s" % id)
		for other: StringName in [&"wooden_fence", &"gate", &"reinforced_wall"]:
			BuildManager.enter_build_mode(BuildManager.get_definition(other))
			await _point_at(_middle + Vector3(0.1, 0, 0.1))
			_check(_ghosts()[0].is_shown_valid and _ghosts()[0].global_position.distance_to(_middle) < 0.01, "a %s fits beside it" % other)
			await _click()
			_check(_blueprints().size() == 1, "and is placed")
			await _clear()
		_stock_wood(20)
		BuildManager.enter_build_mode(BuildManager.get_definition(&"wooden_fence"))
		await _drag(_middle + Vector3(-3.2, 0, 0.1), _middle + Vector3(0.0, 0, 0.1))
		await _let_go()
		_check(_piece_at(_middle) != null and _piece_at(_middle + Vector3(-3.2, 0, 0)) != null and _blueprints().size() == 2,
			"a row drawn over the fence fills the hole too")
		await _clear()
	BuildManager.enter_build_mode(BuildManager.get_definition(&"wooden_fence"))
	await _point_at(_middle + Vector3(1.6, 0, 0.7))
	_check(_ghosts()[0].global_position.distance_to(_middle + Vector3(1.6, 0, 0.7)) < 0.1 and not _ghosts()[0].is_shown_valid,
		"a fence run well into its side is red")
	corner.queue_free()
	await _clear(fence)


func _piece_at(where: Vector3) -> Building:
	for node in get_tree().get_nodes_in_group(Building.BUILDINGS_GROUP):
		if (node as Building).global_position.distance_to(where) < 0.05 and not node.is_queued_for_deletion():
			return node as Building
	return null


func _check_other_buildings() -> void:
	ResourceManager.add(&"wood", 20)
	ResourceManager.add(&"stone", 20)
	var fence: Building = _spawn_building(&"wooden_fence", _middle)
	BuildManager.enter_build_mode(BuildManager.get_definition(&"storage_crate"))
	var from: Vector3 = _middle + Vector3(1.9, 0, 0.1)
	await _drag(from, from + Vector3(2.0, 0, 0))
	await _let_go()
	var placed: Array[Building] = _blueprints()
	_check(placed.size() == 1 and placed[0].global_position.distance_to(from) < 0.1,
		"a crate neither lines up with a fence nor is drawn as a row")
	await _clear(fence)


# --- The mouse ---------------------------------------------------------------

func _point_at(ground: Vector3) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = get_viewport().get_final_transform() * get_viewport().get_camera_3d().unproject_position(ground)
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	await _frames()


func _button(button: MouseButton, is_pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = is_pressed
	event.position = get_viewport().get_final_transform() * get_viewport().get_mouse_position()
	event.global_position = event.position
	Input.parse_input_event(event)
	await _frames()


func _click() -> void:
	await _button(MOUSE_BUTTON_LEFT, true)
	await _button(MOUSE_BUTTON_LEFT, false)


## Presses the left button at `from` and moves to `to` without letting go.
func _drag(from: Vector3, to: Vector3) -> void:
	await _point_at(from)
	await _button(MOUSE_BUTTON_LEFT, true)
	await _point_at(to)


func _let_go() -> void:
	await _button(MOUSE_BUTTON_LEFT, false)


func _press_escape() -> void:
	for pressed in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.physical_keycode = KEY_ESCAPE
		key.pressed = pressed
		Input.parse_input_event(key)
		await _frames()


func _press(action: StringName) -> void:
	for pressed in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames()


## Long enough for an event to arrive and what was placed to be solid.
func _frames() -> void:
	for i in 2:
		await get_tree().physics_frame
		await get_tree().process_frame


# --- The camp ----------------------------------------------------------------

func _ghosts() -> Array[BuildGhost]:
	var out: Array[BuildGhost] = []
	for child in get_tree().current_scene.get_children():
		if child is BuildGhost and not child.is_queued_for_deletion() and child.visible:
			out.append(child)
	return out


func _blueprints() -> Array[Building]:
	var out: Array[Building] = []
	for node in get_tree().get_nodes_in_group(Building.BLUEPRINT_GROUP):
		if not node.is_queued_for_deletion():
			out.append(node as Building)
	return out


func _stock_wood(amount: int) -> void:
	ResourceManager.spend(&"wood", ResourceManager.get_count(&"wood"))
	ResourceManager.add(&"wood", amount)


## Takes everything down again, out of build mode.
func _clear(standing: Building = null) -> void:
	BuildManager.exit_build_mode()
	if standing != null:
		standing.queue_free()
	for building in _blueprints():
		building.queue_free()
	await _frames()
