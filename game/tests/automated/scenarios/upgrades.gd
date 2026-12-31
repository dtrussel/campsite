extends "res://tests/automated/building_scenario.gd"

## Upgrading a building where it stands, on a fence that becomes a wall:
## ordered and taken back on the card, hammered up by the hero or the
## companion while the fence stands on, and continued half-way.

const NEAR: Vector3 = Vector3(4.0, 0, 4.0)
const AWAY: Vector3 = Vector3(-4.0, 0, 4.5)
const WALL: String = "Reinforced Wall"
const PAID: Dictionary = {&"wood": 3}
const PAID_IN_ALL: Dictionary = {&"wood": 3, &"stone": 3, &"clay": 2}


func run() -> void:
	await _run_order_scenario()
	await _run_hero_scenario()
	await _run_companion_scenario()
	await _run_continue_scenario()
	await _run_destroyed_scenario()
	await _run_other_kind_scenario()


func _run_order_scenario() -> void:
	print("smoke: --- upgrades: ordered and taken back ---")
	await _start_fresh_run()
	var player: Hero = _hold_heroes()
	var fence: Building = await _fence_at(NEAR)
	await _click(fence, MOUSE_BUTTON_LEFT)
	_check(_action_button(WALL) != null and _action_button(WALL).disabled and _says("Needs camp rank 2"),
		"at rank 1 the card lists the wall, and says which rank it needs")
	_check(_says("Three times as tough") and _says("Upgrade:"), "with its price and what gets better")
	_raise_rank(2)
	await get_tree().process_frame
	_check(_action_button(WALL).disabled and _says("You need more for it"), "at rank 2 it says the stash is short")
	_stock()
	await get_tree().process_frame
	_check(not _action_button(WALL).disabled, "with 3 Stone and 2 Clay it can be ordered")
	await _press_action(WALL)
	_check(_stash() == [0, 0] and fence.is_build_site() and fence.is_built(), "which pays for it and makes the fence a work site")
	_check(fence.get_node_or_null("Ghost") != null and fence.get_node_or_null("Site") != null and _progress_bars(fence) == 1,
		"with the wall's ghost over it and a progress bar")
	_check(fence.current_hp == 50 and fence.collision_layer != 0, "the fence stands as it was")
	_check(_action_button(WALL) == null and _action_button("Dismantle").disabled and _action_button("Move").disabled
		and _says("Being upgraded"), "Move and Dismantle are off, and say why")
	_check(not Dismantle.dismantle(fence) and not BuildManager.start_move(fence), "and cannot be done")

	await _press_action("Take back")
	await get_tree().process_frame
	_check(_stash() == [3, 2] and not fence.is_build_site() and BuildManager.next_build_site() == null,
		"Take back gives all of it back, and there is nothing left to work on")
	_check(fence.get_node_or_null("Ghost") == null and fence.get_node_or_null("Site") == null and _progress_bars(fence) == 0
		and fence.paid_cost() == PAID and not _action_button("Dismantle").disabled, "the fence is as it was before")

	await _press_action(WALL)
	fence.add_build_progress(0.5, player)
	await get_tree().process_frame
	_check(_action_button("Take back").disabled and _says("Work has started") and not fence.upgrade.take_back(),
		"once it is worked on it cannot be taken back")
	await _press_esc()

	await _skip_to_night()
	var other: Building = await _fence_at(AWAY)
	_stock()
	await _click(other, MOUSE_BUTTON_LEFT)
	await _press_action(WALL)
	_check(TimeManager.is_night() and other.is_build_site(), "one can be ordered at night")
	await _press_esc()


func _run_hero_scenario() -> void:
	print("smoke: --- upgrades: the hero works one up ---")
	await _start_fresh_run()
	var player: Hero = _hold_heroes()
	_raise_rank(2)
	var fence: Building = await _fence_at(NEAR)
	fence.take_damage(20)
	await _paths_avoid([NEAR])
	var dressing: int = _dressing_hidden()
	# Placed before the upgrade is ordered, though the fence is older.
	var crate: Building = BuildManager.place_blueprint(BuildManager.get_definition(&"storage_crate"), Transform3D(Basis(), AWAY), {})
	_order(fence)
	_check(BuildManager.next_build_site() == crate, "the hero's next job is the site that waited longest")
	BuildManager.remove_blueprint(crate)
	_check(BuildManager.next_build_site() == fence, "and then the upgrade")

	await _click(fence, MOUSE_BUTTON_RIGHT)
	_check(player.get("command_target") == fence and player.call("is_building"), "a right click sends the hero to it, damaged as it is")
	player.call("stop_commands")
	var xp: int = ProgressionManager.get_xp(player)
	var built: int = GameManager.stats[&"built"]
	var line: float = _build_line(fence)
	player.set_physics_process(true)
	_check(await _wait_until(func() -> bool: return Upgrade.stage_of(fence) == Upgrade.Stage.STARTED, 15.0),
		"an idle hero goes to work on it")
	player.set_physics_process(false)
	_check(_build_line(fence) > line and _progress(fence) < 1.0, "the wall rises over the fence")
	fence.take_damage(5)
	_check(fence.current_hp == 25 and fence.get_max_hp() == 50, "a hit half-way is a hit on the fence")
	player.set_physics_process(true)
	_check(await _wait_until(func() -> bool: return _wall_at(NEAR) != null, 15.0), "and finishes it")
	var wall: Building = _wall_at(NEAR)
	if wall == null:
		return
	_check(wall.current_hp == 125 and wall.get_max_hp() == 150, "the wall lacks the 25 HP that the fence did (%d)" % wall.current_hp)
	_check(_buildings_at(NEAR) == 1 and wall.is_in_group(Repair.GROUP) and not wall.is_build_site(), "the fence is gone, and the wall is whole and can be repaired")
	_check(wall.paid_cost() == PAID_IN_ALL and Dismantle.refund_of(wall) == {&"wood": 1, &"stone": 1, &"clay": 1},
		"dismantling it gives back half of both payments")
	_check(ProgressionManager.get_xp(player) == xp + BuildManager.BUILD_XP_REWARD and GameManager.stats[&"built"] == built,
		"the hero gets the build XP, and it does not count as built")
	_check(await _wait_until(func() -> bool:
		return wall.get_node_or_null("Ghost") == null and wall.get_node_or_null("Site") == null, 3.0), "the site is cleared away")
	_check(_dressing_hidden() >= dressing, "the dressing still makes way")
	await _paths_avoid([NEAR])
	wall.take_down()
	var map: RID = get_viewport().find_world_3d().navigation_map
	_check(await _wait_until(func() -> bool:
		return Ground.distance(NavigationServer3D.map_get_closest_point(map, NEAR), NEAR) < 0.3, 10.0),
		"paths follow the wall, and run free once it is gone")


func _run_companion_scenario() -> void:
	print("smoke: --- upgrades: the companion works one up ---")
	await _start_fresh_run()
	_hold_heroes()
	_raise_rank(2)
	var companion: Companion = Party.companion() as Companion
	companion.global_position = Vector3(1.0, 0, 5.0)
	var fence: Building = await _fence_at(NEAR)
	fence.take_damage(10)
	_order(fence)
	ResourceManager.add(&"wood", 5)
	companion.set_task(Companion.Task.REPAIR)
	companion.set_physics_process(true)
	_check(await _wait_until(func() -> bool: return Upgrade.stage_of(fence) == Upgrade.Stage.STARTED, 15.0)
		and fence.current_hp == 40 and ResourceManager.get_count(&"wood") == 5,
		"on Repair the companion goes to the upgrade before repairing")
	_check(await _wait_until(func() -> bool: return _wall_at(NEAR) != null, 15.0), "and finishes it")


func _run_continue_scenario() -> void:
	print("smoke: --- upgrades: continued half-way ---")
	await _start_fresh_run()
	_hold_heroes()
	_raise_rank(2)
	var fence: Building = await _fence_at(AWAY)
	var untouched: Building = await _fence_at(NEAR)
	fence.take_damage(20)
	_order(fence)
	_order(untouched)
	fence.add_build_progress(1.5)
	var line: float = _build_line(fence)
	# The hero stands too far off to have gone on with it yet.
	await _continue_from(SaveManager.parse(SaveManager.serialize(RunSession.snapshot())))
	fence = _building_at(AWAY)
	untouched = _building_at(NEAR)
	_check(fence != null and fence.definition.id == &"wooden_fence" and fence.is_built() and fence.current_hp == 30
		and is_equal_approx(_progress(fence), 0.5) and absf(_build_line(fence) - line) < 0.02,
		"Continue brings back the fence with its upgrade half done")
	_check(BuildManager.next_build_site() == fence, "for the hero to go on with")
	_check(untouched.upgrade != null and untouched.upgrade.take_back() and _stash() == [3, 2],
		"one nobody had started on can still be taken back for what was paid")
	fence.add_build_progress(1.6, Party.player_hero())
	var wall: Building = _wall_at(AWAY)
	_check(wall != null and wall.current_hp == 130 and wall.paid_cost() == PAID_IN_ALL, "finished, it is the same wall as ever")

	var direct: Building = await _built(&"reinforced_wall", Vector3(-1.0, 0, 7.0), null)
	_check(BuildManager.get_known_definitions().has(direct.definition) and direct.current_hp == 150,
		"a wall can still be built from nothing")


func _run_destroyed_scenario() -> void:
	print("smoke: --- upgrades: destroyed first ---")
	await _start_fresh_run()
	_hold_heroes()
	_raise_rank(2)
	var fence: Building = await _fence_at(NEAR)
	_order(fence)
	fence.take_damage(9999)
	_check(not fence.upgrade.take_back(), "a fence that falls takes its upgrade with it")
	await get_tree().process_frame
	_check(_stash() == [0, 0] and _buildings_at(NEAR) == 0 and BuildManager.next_build_site() == null,
		"what was paid is lost, and nothing is left to work on")


## With a made-up upgrade between two kinds of building: a fence to a Gate.
func _run_other_kind_scenario() -> void:
	print("smoke: --- upgrades: to a building of another kind ---")
	await _start_fresh_run()
	_hold_heroes()
	_raise_rank(2)
	var fence: Building = await _fence_at(NEAR)
	var fence_layer: int = fence.collision_layer
	var to_gate: UpgradeOption = UpgradeOption.new()
	to_gate.becomes = &"gate"
	to_gate.cost = {&"stone": 1}
	_stock()
	_check(Upgrade.order(fence, to_gate), "a fence is ordered to become a Gate")
	fence.add_build_progress(1.0)
	_check(fence.collision_layer == fence_layer and fence.find_children("*", "NavigationLink3D", true, false).is_empty(),
		"half-way it stops the heroes as a fence does")
	fence.add_build_progress(1.1)
	await get_tree().process_frame
	var gate: Building = _building_at(NEAR)
	var plain: Building = await _built(&"gate", AWAY, null)
	_check(gate is Gate and gate.collision_layer == plain.collision_layer and gate.collision_layer != fence_layer
		and gate.find_children("*", "NavigationLink3D", true, false).size() == 1,
		"finished, it lets heroes through like any other Gate")


# --- Helpers -----------------------------------------------------------------

## A finished fence, with nothing left of its own site.
func _fence_at(where: Vector3) -> Building:
	var fence: Building = await _built(&"wooden_fence", where, PAID)
	_check(await _wait_until(func() -> bool:
		return fence.get_node_or_null("Ghost") == null and fence.get_node_or_null("Site") == null, 3.0), "a fence stands")
	return fence


func _order(fence: Building) -> void:
	_stock()
	_check(Upgrade.order(fence, fence.definition.upgrades[0]), "the upgrade is ordered")


## Exactly what a fence's upgrade costs.
func _stock() -> void:
	ResourceManager.add(&"stone", 3 - _stash()[0])
	ResourceManager.add(&"clay", 2 - _stash()[1])


func _stash() -> Array[int]:
	return [ResourceManager.get_count(&"stone"), ResourceManager.get_count(&"clay")]


func _says(text: String) -> bool:
	return _label_on_screen(_card(), text)


func _progress(building: Building) -> float:
	return building.upgrade.progress


func _progress_bars(building: Building) -> int:
	return building.find_children("*", "HealthBar3D", true, false).filter(
		func(bar: HealthBar3D) -> bool: return bar.style == "build").size()


func _wall_at(where: Vector3) -> Building:
	for node in get_tree().get_nodes_in_group(Building.BUILDINGS_GROUP):
		var building: Building = node as Building
		if building.definition.id == &"reinforced_wall" and building.global_position.distance_to(where) < 0.1:
			return building
	return null


func _buildings_at(where: Vector3) -> int:
	return get_tree().get_nodes_in_group(Building.BUILDINGS_GROUP).filter(func(node: Node) -> bool:
		return (node as Node3D).global_position.distance_to(where) < 0.1 and not node.is_queued_for_deletion()).size()


## How many patches of dressing something stands on.
func _dressing_hidden() -> int:
	return get_tree().get_nodes_in_group(MakesWay.GROUP).filter(func(part: MakesWay) -> bool:
		return Array(part.get("_covers")).max() > 0).size()
