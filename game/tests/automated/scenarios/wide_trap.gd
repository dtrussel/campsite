extends "res://tests/automated/building_scenario.gd"

## A Snap Trap that becomes a Wide Trap: three imps to a snap, on the
## snaps the old one had left. And what build mode makes of a trap, which
## has nothing to bump into.

const IMP: String = "res://resources/mobs/shadow_imp.tres"
const NEAR: Vector3 = Vector3(4.0, 0, 4.0)
const THERE: Vector3 = Vector3(-4.0, 0, 4.5)
## More than a snap takes, so that a caught imp is still there to look at.
const TOUGH: int = 40
const TRAP_PAID: Dictionary = {&"wood": 3, &"scrap": 1}


func run() -> void:
	await _run_catch_scenario()
	await _run_upgrade_scenario()
	await _run_ghost_scenario()


func _run_catch_scenario() -> void:
	print("smoke: --- wide trap: three to a snap ---")
	await _start_fresh_run()
	TimeManager.stop()
	_hold_heroes()
	var snaps: int = int(GameManager.stats.get(&"trap_snaps", 0))
	var trap: Building = await _built(&"snap_trap", NEAR, null)
	var pair: Array[Mob] = _imps_beside(NEAR, [0.6, 0.3])
	_check(await _wait_until(func() -> bool: return trap.current_hp == 4, 3.0) and _caught(pair) == [false, true],
		"a Snap Trap catches one imp of two, the nearer")
	trap.take_down()
	await _clear_staged_mobs()

	var wide: Building = await _built(&"wide_trap", THERE, null)
	var bunch: Array[Mob] = _imps_beside(THERE, [1.0, 1.4, 0.8, 0.3, 2.5])
	_check(await _wait_until(func() -> bool: return wide.current_hp == 4, 3.0), "a Wide Trap snaps")
	_check(_caught(bunch) == [true, false, true, true, false], "it catches the three nearest imps in reach (%s)" % [_caught(bunch)])
	_check(bunch.all(func(imp: Mob) -> bool: return imp.is_stunned() == (imp.current_hp < TOUGH)), "and holds them")
	_check(int(GameManager.stats.get(&"trap_snaps", 0)) == snaps + 2, "which counts as one snap")
	bunch[1].global_position = THERE
	_check(await _wait_until(func() -> bool: return wide.current_hp == 3, 5.0) and _caught(bunch) == [true, true, true, true, false],
		"re-armed, it catches the fourth when that steps on it")
	await _clear_staged_mobs()


func _run_upgrade_scenario() -> void:
	print("smoke: --- wide trap: an upgrade of a used trap ---")
	await _start_fresh_run()
	TimeManager.stop()
	var player: Hero = _hold_heroes()
	_raise_rank(2)
	var trap: Building = await _built(&"snap_trap", NEAR, TRAP_PAID)
	_imps_beside(NEAR, [0.3])
	_check(await _wait_until(func() -> bool: return trap.current_hp == 4, 3.0), "a Snap Trap uses a snap")
	await _clear_staged_mobs()
	for item in [&"wood", &"scrap"]:
		ResourceManager.add(item, 5)
	await _click(trap, MOUSE_BUTTON_LEFT)
	await _press_action("Wide Trap")
	_check(trap.is_build_site(), "its card orders the Wide Trap")
	await _press_key(KEY_ESCAPE)
	trap.add_build_progress(1.0, player)
	_imps_beside(NEAR, [0.3])
	_check(await _wait_until(func() -> bool: return trap.current_hp == 3, 5.0), "half-way it still snaps")
	await _clear_staged_mobs()
	trap.add_build_progress(20.0, player)
	await get_tree().process_frame
	var wide: Building = _building_at(NEAR)
	_check(wide != null and wide.definition.id == &"wide_trap" and wide.current_hp == 3 and wide.get_max_hp() == 5,
		"finished, it has the 3 snaps that were left")

	var refill: CraftingRecipe = _recipe(&"trap_refill")
	ResourceManager.add(&"wood", 5)
	ResourceManager.add(&"scrap", 5)
	await _built(&"crafting_table", THERE, null)
	player.global_position = Vector3(-3.0, 0, 5.5)
	_check(CraftingManager.craft(refill, player) and wide.current_hp == 5, "Trap Refill gives it all 5 back")


## With the mouse, on a Snap Trap and a Wide Trap.
func _run_ghost_scenario() -> void:
	print("smoke: --- wide trap: nothing is placed on a trap ---")
	await _start_fresh_run()
	TimeManager.stop()
	var player: Hero = _hold_heroes()
	_check(await _wait_until(func() -> bool:
		return absf(get_viewport().get_camera_3d().global_position.x - player.global_position.x) < 0.001, 10.0),
		"the camera is over the hero")
	_raise_rank(2)
	for item in [&"wood", &"stone", &"scrap"]:
		ResourceManager.add(item, 20)
	for id: StringName in [&"snap_trap", &"wide_trap"]:
		var trap: Building = await _built(id, NEAR, null)
		for other: StringName in [&"storage_crate", &"snap_trap", &"wooden_fence"]:
			BuildManager.enter_build_mode(BuildManager.get_definition(other))
			await _aim(NEAR + Vector3(0.4, 0, 0))
			await _click_at(NEAR + Vector3(0.4, 0, 0), MOUSE_BUTTON_LEFT)
			await get_tree().process_frame
			_check(not BuildManager.can_place_here() and _building_count() == 1, "no %s goes on a %s" % [other, id])
		await _aim(THERE)
		await _click_at(THERE, MOUSE_BUTTON_LEFT)
		await get_tree().process_frame
		_check(_building_count() == 2, "beside it there is room")
		BuildManager.exit_build_mode()
		_building_at(THERE).take_down()
		trap.take_down()
		await get_tree().process_frame

	var trap_data: BuildingDefinition = BuildManager.get_definition(&"snap_trap")
	var wood: int = ResourceManager.get_count(&"wood")
	BuildManager.enter_build_mode(trap_data)
	await _aim(THERE)
	await _click_at(THERE, MOUSE_BUTTON_LEFT)
	_check(_building_count() == 1 and ResourceManager.get_count(&"wood") == wood - 3, "a click places a Snap Trap's blueprint")
	await _aim(THERE)
	await _click_at(THERE, MOUSE_BUTTON_LEFT)
	await get_tree().process_frame
	_check(_building_count() == 0 and ResourceManager.get_count(&"wood") == wood, "and a second takes it back")
	BuildManager.exit_build_mode()


# --- Helpers -----------------------------------------------------------------

## Imps that stand still, each so many metres from `middle`, on all sides.
func _imps_beside(middle: Vector3, distances: Array[float]) -> Array[Mob]:
	var imps: Array[Mob] = []
	for i in distances.size():
		var side: Vector3 = Vector3(distances[i], 0, 0).rotated(Vector3.UP, i * TAU / distances.size())
		var imp: Mob = _still_mob(IMP, middle + side)
		imp.current_hp = TOUGH
		imps.append(imp)
	return imps


func _caught(imps: Array[Mob]) -> Array:
	return imps.map(func(imp: Mob) -> bool: return imp.current_hp < TOUGH)


func _building_count() -> int:
	return get_tree().get_nodes_in_group(Building.BUILDINGS_GROUP).filter(
		func(building: Building) -> bool: return building.is_standing()).size()
