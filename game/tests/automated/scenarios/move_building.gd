extends "res://tests/automated/building_scenario.gd"

## Moving a finished building from its card: free, by day, and the same
## building at its new spot. A cancelled move leaves it where it was, and
## so does nightfall.

const NEAR: Vector3 = Vector3(4.0, 0, 4.0)
const AWAY: Vector3 = Vector3(-4.0, 0, 4.5)
## Low on the screen, but above the build bar.
const THERE: Vector3 = Vector3(-1.0, 0, 7.0)
const PAID: Dictionary = {&"wood": 5, &"stone": 3}


func run() -> void:
	await _run_move_scenario()
	await _run_cancel_scenario()
	await _run_kinds_scenario()
	await _run_snap_scenario()


func _run_move_scenario() -> void:
	print("smoke: --- move a building: put down and continue ---")
	await _start_fresh_run()
	var player: Hero = _hold_heroes()
	var fence: Building = await _built(&"wooden_fence", NEAR, PAID)
	fence.take_damage(20)
	await _paths_avoid([NEAR])
	var own_look: Array = _looks(fence)
	var dressing_before: Array[Node] = _dressing_hidden()
	var xp: int = ProgressionManager.get_xp(player)
	var built: int = GameManager.stats[&"built"]

	await _pick_up(fence)
	_check(BuildManager.is_moving() and not _card().is_open(), "Move picks the fence up and closes its card")
	_check(_looks(fence) != own_look, "it shows as an outline where it still stands")
	_check(_bar() != null and _bar().slots().all(func(slot: BuildSlot) -> bool: return not slot.is_visible_in_tree()),
		"the build bar names it and offers no other")
	await _press_key(KEY_3)
	_check(BuildManager.is_moving() and BuildManager.get_active_definition() == fence.definition, "a number key does nothing")
	await _aim(NEAR + Vector3(0.3, 0, 0))
	_check(_bar().status_text() == BuildBar.CAN_PUT_DOWN, "it can go where it overlaps its old spot, with nothing in the stash")
	await _aim(Vector3.ZERO)
	_check(_bar().status_text() == BuildBar.BLOCKED, "but not in the fire")
	await _click_at(Vector3.ZERO, MOUSE_BUTTON_LEFT)
	_check(BuildManager.is_moving() and fence.global_position.is_equal_approx(NEAR), "and a click there does nothing")
	await _press_key(KEY_R)
	await _aim(THERE)
	await _click_at(THERE, MOUSE_BUTTON_LEFT)
	_check(not BuildManager.is_in_build_mode() and _is_at(fence, THERE), "a click puts it down and ends the move")
	_check(absf(fence.global_basis.x.x) < 0.01, "turned with R")
	_check(fence.is_built() and fence.current_hp == 30 and fence.paid_cost() == PAID and _looks(fence) == own_look,
		"finished, as damaged as it was, with its price and its own look")
	_check(ResourceManager.get_count(&"wood") == 0 and ProgressionManager.get_xp(player) == xp
		and GameManager.stats[&"built"] == built, "for no items, no XP, and not counted as built")
	await _paths_avoid([fence.global_position])
	var map: RID = get_viewport().find_world_3d().navigation_map
	_check(await _wait_until(func() -> bool:
		return Ground.distance(NavigationServer3D.map_get_closest_point(map, NEAR), NEAR) < 0.3, 10.0),
		"paths go round its new spot and through the old one")
	await get_tree().process_frame
	_check(not dressing_before.is_empty() and _dressing_hidden() != dressing_before, "the dressing made way there")

	var spot: Vector3 = fence.global_position
	await _continue_from(SaveManager.parse(SaveManager.serialize(RunSession.snapshot())))
	fence = _building_at(spot)
	_check(fence != null and _building_at(NEAR) == null, "Continue finds it at its new spot only")
	_check(fence != null and fence.is_built() and fence.current_hp == 30 and fence.paid_cost() == PAID
		and absf(fence.global_basis.x.x) < 0.01, "as it was")


func _run_cancel_scenario() -> void:
	print("smoke: --- move a building: cancelled ---")
	await _start_fresh_run()
	_hold_heroes()
	var fence: Building = await _built(&"wooden_fence", NEAR, PAID)
	var own_look: Array = _looks(fence)
	await _pick_up(fence)
	await _aim(THERE)
	await _press_esc()
	_check(_is_left(fence, own_look) and not get_tree().paused, "Esc leaves it where it was, without the pause menu")
	await _pick_up(fence)
	await _aim(THERE)
	await _click_at(THERE, MOUSE_BUTTON_RIGHT)
	_check(_is_left(fence, own_look), "a right click does too")

	var other: Building = await _built(&"wooden_fence", AWAY, PAID)
	await _pick_up(other)
	other.take_damage(9999)
	_check(await _wait_until(func() -> bool: return not BuildManager.is_in_build_mode(), 2.0),
		"the move ends when the building is destroyed")

	TimeManager.skip_phase()
	await _pick_up(fence)
	await _aim(THERE)
	_check(BuildManager.is_moving(), "it can be moved at sunset")
	var there: Vector2 = get_viewport().get_camera_3d().unproject_position(THERE)
	TimeManager.skip_phase()
	# In the very frame night falls.
	await _click_screen(there, MOUSE_BUTTON_LEFT)
	await get_tree().process_frame
	_check(TimeManager.is_night() and _is_left(fence, own_look), "nightfall leaves it where it was")
	for phase in ["night", "dawn"]:
		await _click(fence, MOUSE_BUTTON_LEFT)
		_check(_action_button("Move").disabled and _label_on_screen(_card(), "By day only"), "at %s Move is off, and says why" % phase)
		_check(not BuildManager.start_move(fence), "and cannot be started")
		await _press_esc()
		TimeManager.skip_phase()
		await get_tree().process_frame


func _run_kinds_scenario() -> void:
	print("smoke: --- move a building: trap, crate and table ---")
	await _start_fresh_run()
	_hold_heroes()
	var trap: SnapTrap = await _built(&"snap_trap", NEAR, null) as SnapTrap
	trap.current_hp = 2
	await _move(trap, THERE)
	_check(_is_at(trap, THERE) and trap.current_hp == 2, "a Snap Trap keeps the snaps it has left")
	trap.take_down()

	var crate: Building = await _built(&"storage_crate", NEAR, null)
	ResourceManager.add(&"wood", 40)
	var caps: Array[int] = []
	var note_cap: Callable = func() -> void: caps.append(ResourceManager.get_cap(&"wood"))
	ResourceManager.caps_changed.connect(note_cap)
	await _pick_up(crate)
	await _aim(THERE)
	_check(ResourceManager.get_cap(&"wood") == 40, "a crate in the hand still counts for the stash")
	await _click_at(THERE, MOUSE_BUTTON_LEFT)
	ResourceManager.caps_changed.disconnect(note_cap)
	_check(_is_at(crate, THERE) and caps.all(func(cap: int) -> bool: return cap == 40)
		and ResourceManager.get_cap(&"wood") == 40 and ResourceManager.get_count(&"wood") == 40,
		"moving it never lowers the cap or loses what is stored")

	var table: Building = await _built(&"crafting_table", NEAR, null)
	await _move(table, AWAY)
	_check(_is_at(table, AWAY) and table.is_in_group(CraftingTable.GROUP) and ResourceManager.get_count(&"wood") == 40,
		"a moved Crafting Table is still one, and the stash is as it was")


func _run_snap_scenario() -> void:
	print("smoke: --- move a building: fences line up ---")
	await _start_fresh_run()
	_hold_heroes()
	var standing: Building = await _built(&"wooden_fence", AWAY, null)
	var fence: Building = await _built(&"wooden_fence", NEAR, null)
	var length: float = fence.definition.footprint_size.x
	await _move(fence, AWAY + Vector3(length + 0.2, 0, 0.2))
	_check(fence.global_position.distance_to(standing.global_position + Vector3(length, 0, 0)) < 0.01,
		"a moved fence lines up with one that stands")
	await _move(fence, fence.global_position + Vector3(0.3, 0, 1.6))
	_check(fence.global_position.z > AWAY.z + 1.0, "and not with its own old spot")


# --- Helpers -----------------------------------------------------------------

func _pick_up(building: Building) -> void:
	await _click(building, MOUSE_BUTTON_LEFT)
	await _press_action("Move")


## Moves the ghost over `ground`.
func _aim(ground: Vector3) -> void:
	await _camera_settles()
	_move_mouse(get_viewport().get_camera_3d().unproject_position(ground))
	for i in 2:
		await get_tree().physics_frame
		await get_tree().process_frame


func _move(building: Building, to: Vector3) -> void:
	await _pick_up(building)
	await _aim(to)
	await _click_at(to, MOUSE_BUTTON_LEFT)
	for i in 2:
		await get_tree().physics_frame


func _is_at(building: Building, spot: Vector3) -> bool:
	return building.global_position.distance_to(spot) < 0.1


func _is_left(fence: Building, own_look: Array) -> bool:
	return not BuildManager.is_in_build_mode() and fence.global_position.is_equal_approx(NEAR) and _looks(fence) == own_look


## What each mesh of the building's model is drawn with instead of its own.
func _looks(building: Building) -> Array:
	return building.get_node("Visual").find_children("*", "MeshInstance3D", true, false).map(
		func(mesh: MeshInstance3D) -> Material: return mesh.material_override)


## The dressing something stands on.
func _dressing_hidden() -> Array[Node]:
	return get_tree().get_nodes_in_group(MakesWay.GROUP).filter(func(part: MakesWay) -> bool:
		return Array(part.get("_covers")).max() > 0)


func _bar() -> BuildBar:
	var bar: BuildBar = _hud().find_child("BuildBar", true, false) as BuildBar
	return bar if bar != null and bar.is_visible_in_tree() else null


func _press_key(code: Key) -> void:
	for pressed in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = pressed
		Input.parse_input_event(key)
		Input.flush_buffered_events()
	await get_tree().process_frame
