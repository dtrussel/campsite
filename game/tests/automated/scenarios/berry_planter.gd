extends "res://tests/automated/building_scenario.gd"

## The Berry Planter: opened by the Gatherer badge, berries that grow in
## the camp, both heroes who pick them and gremlins who take them. Also
## that a refund does not count as gathered, toward that badge.

const GREMLIN: String = "res://resources/mobs/mushroom_gremlin.tres"
const SPOT: Vector3 = Vector3(5.0, 0, 5.0)
const PAID: Dictionary = {&"wood": 5, &"clay": 2}
const FAR: Vector3 = Vector3(-12, 0, 0)
## Longer than one growth.
const A_GROWTH: float = 45.0
## The clock while only berries grow.
const GROWING_SPEED: float = 16.0


func run() -> void:
	await _run_unlock_scenario()
	await _run_growing_scenario()
	await _run_picking_scenario()
	await _run_full_stash_scenario()
	await _run_click_scenario()
	await _run_raid_scenario()
	await _run_kept_scenario()
	await _run_refund_scenario()
	await _close_main()


func _run_unlock_scenario() -> void:
	print("smoke: --- berry planter: the Gatherer badge ---")
	Profile.delete()
	await _start_fresh_run()
	_raise_rank(2)
	var definition: BuildingDefinition = BuildManager.get_definition(&"berry_planter")
	_check(not BuildManager.get_known_definitions().has(definition), "a fresh profile has no Berry Planter on the bar")
	GameManager.record(&"gathered", 500)
	await get_tree().process_frame
	_check(BuildManager.get_known_definitions().has(definition) and BuildOffer.is_on(definition), "500 gathered open it in that run")
	_check(StartingPerks.unlocked().has(&"quick_hands"), "beside the Quick Hands perk")


func _run_growing_scenario() -> void:
	print("smoke: --- berry planter: growing ---")
	await _start_fresh_run()
	TimeManager.stop()
	_hold_heroes().global_position = FAR
	Engine.time_scale = GROWING_SPEED
	var planter: BerryPlanter = BuildManager.place_blueprint(BuildManager.get_definition(&"berry_planter"),
		Transform3D(Basis(), SPOT), PAID) as BerryPlanter
	await _wait(A_GROWTH)
	_check(planter.is_blueprint() and planter.berries() == 0 and _find_patch() == null, "a blueprint grows nothing, and there is nothing to pick")
	planter.complete_construction()
	_check(planter.berries() == 0 and _shown(planter) == 0, "a new planter is empty")
	await _wait(30.0)
	_check(planter.berries() == 0, "30 s on it still is")
	_check(await _wait_until(func() -> bool: return planter.berries() > 0, 15.0) and planter.berries() == 2 and _shown(planter) == 2,
		"after 40 s it has 2 berries, and shows them")
	TimeManager.start_run()
	_skip_to_night()
	TimeManager.stop()
	_check(await _wait_until(func() -> bool:
		_clear_staged_mobs()  # nobody guards the camp
		return planter.berries() == 4, A_GROWTH) and TimeManager.is_night(), "it grows by night too")
	_check(await _wait_until(func() -> bool: return planter.berries() == 6, A_GROWTH) and _shown(planter) == 6, "up to 6")
	await _wait(A_GROWTH)
	_check(planter.berries() == 6, "and no further")


func _run_picking_scenario() -> void:
	print("smoke: --- berry planter: picked by both heroes ---")
	await _start_fresh_run()
	TimeManager.stop()
	var player: PlayerController = _hold_heroes() as PlayerController
	var planter: BerryPlanter = await _planter(6)
	await _paths_avoid([SPOT] as Array[Vector3])
	player.set_physics_process(true)
	var counted: int = int(GameManager.stats[&"gathered"])
	await _click(planter, MOUSE_BUTTON_RIGHT)
	_check(player.command == PlayerController.Command.GATHER, "a right-click sends the hero to pick")
	_check(await _wait_until(func() -> bool: return planter.berries() == 0, 10.0) and ResourceManager.get_count(&"berries") == 6,
		"who picks all 6 into the stash")
	_check(int(GameManager.stats[&"gathered"]) == counted + 6 and _shown(planter) == 0, "they count as gathered, and the planter is bare")
	player.set_physics_process(false)
	player.global_position = FAR

	planter.patch().set_berries(4)
	var companion: Companion = Party.companion() as Companion
	companion.global_position = SPOT + Vector3(0, 0, -2.5)  # nearer to it than to any bush
	companion.set_physics_process(true)
	companion.set_task(Companion.Task.GATHER_NEAREST)
	_check(await _wait_until(func() -> bool: return ResourceManager.get_count(&"berries") == 10, 10.0) and planter.berries() == 0,
		"the companion on Gather picks 4 more")
	companion.set_task(Companion.Task.IDLE)


func _run_full_stash_scenario() -> void:
	print("smoke: --- berry planter: a full stash ---")
	await _start_fresh_run()
	TimeManager.stop()
	var player: Hero = _hold_heroes()
	var planter: BerryPlanter = await _planter(6)
	var cap: int = ResourceManager.get_cap(&"berries")
	ResourceManager.add(&"berries", cap - 2)
	var counted: int = int(GameManager.stats[&"gathered"])
	player.global_position = SPOT + Vector3(0, 0, 1.4)
	_check(player.start_gather(planter.patch()), "with room for 2 the hero picks")
	_check(await _wait_until(func() -> bool: return ResourceManager.is_full(&"berries"), 5.0), "the stash fills to its cap")
	_check(planter.berries() == 4 and _shown(planter) == 4 and int(GameManager.stats[&"gathered"]) == counted + 2,
		"the other 4 stay on the planter, and only 2 count")
	_check(not player.start_gather(planter.patch()) and planter.berries() == 4, "with no room there is no picking")


func _run_click_scenario() -> void:
	print("smoke: --- berry planter: damaged ---")
	await _start_fresh_run()
	TimeManager.stop()
	var player: PlayerController = _hold_heroes() as PlayerController
	var planter: BerryPlanter = await _planter(2)
	planter.take_damage(20)
	ResourceManager.add(&"wood", 5)
	await _click(planter, MOUSE_BUTTON_RIGHT)
	_check(_pointer()._hover_kind == PointerCommands.Hover.RESOURCE and player.command == PlayerController.Command.GATHER,
		"over a damaged planter with berries the cursor and the click pick")
	planter.patch().set_berries(0)
	player.stop_commands()
	await _click(planter, MOUSE_BUTTON_RIGHT)
	_check(_pointer()._hover_kind == PointerCommands.Hover.REPAIR and player.command == PlayerController.Command.REPAIR,
		"over an empty one they repair")
	planter.patch().set_berries(2)
	ResourceManager.add(&"berries", 100)
	player.stop_commands()
	await _click(planter, MOUSE_BUTTON_RIGHT)
	_check(player.command == PlayerController.Command.REPAIR, "and with the stash full")
	player.stop_commands()
	ResourceManager.spend(&"berries", 5)
	await _click(planter, MOUSE_BUTTON_LEFT)
	_check(_card().building == planter and player.command == PlayerController.Command.NONE, "a left-click opens its card")
	_check(_card_says("Right-click it to pick 2 Berries"), "which says how many there are to pick")
	planter.patch().set_berries(4)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_card_says("Right-click it to pick 4 Berries"), "and keeps up")
	_card().close()

	_check(BuildManager.start_move(planter), "it can be moved")
	await _aim(SPOT + Vector3(0.4, 0, 0))
	await _click_screen(get_viewport().get_camera_3d().unproject_position(SPOT + Vector3(0.4, 0, 0)), MOUSE_BUTTON_LEFT)
	_check(not BuildManager.is_moving() and planter.global_position.distance_to(SPOT) > 0.2 and planter.berries() == 4,
		"a little to the side, over where it was, with its berries")
	BuildManager.exit_build_mode()


func _run_raid_scenario() -> void:
	print("smoke: --- berry planter: gremlins ---")
	await _start_fresh_run()
	TimeManager.stop()
	var player: Hero = _hold_heroes()
	player.global_position = FAR
	var planter: BerryPlanter = await _planter(6)
	ResourceManager.add(&"wood", 10)
	player.global_position = SPOT + Vector3(0, 0, -1.4)
	planter.patch().gather_time_seconds = 60.0  # still at it when the thief comes
	_check(player.start_gather(planter.patch()), "a hero is picking")
	var thief: Mob = _thief(SPOT + Vector3(4.0, 0, 4.0))
	_check(await _wait_until(func() -> bool: return thief.is_fleeing, 15.0), "a gremlin comes and flees")
	_check(thief.loot_id == &"berries" and thief.loot_amount == 6 and planter.berries() == 0 and ResourceManager.get_count(&"wood") == 10,
		"with the planter's berries, and nothing from the stash")
	_check(not player.is_gathering(), "the hero has nothing left to pick")
	player.global_position = FAR
	var counted: int = int(GameManager.stats[&"gathered"])
	var at: Vector3 = thief.global_position
	thief.take_damage(999, player)
	player.global_position = at
	_check(await _wait_until(func() -> bool: return ResourceManager.get_count(&"berries") == 6, 5.0)
		and int(GameManager.stats[&"gathered"]) == counted + 6, "caught, it drops them for the hero to pick up")
	player.global_position = FAR

	thief = _thief(SPOT + Vector3(3.0, 0, 3.0))
	_check(await _wait_until(func() -> bool: return thief.is_fleeing, 20.0) and thief.loot_id == &"wood" and thief.loot_amount == 4,
		"an empty planter does not tempt one: it goes for the stash")
	await _clear_staged_mobs()


func _run_kept_scenario() -> void:
	print("smoke: --- berry planter: Continue ---")
	await _start_fresh_run()
	TimeManager.stop()
	_hold_heroes()
	var planter: BerryPlanter = await _planter(6)
	planter.patch().set_berries(5)
	planter.take_damage(10)
	await _continue_from(SaveManager.parse(SaveManager.serialize(RunSession.snapshot())))
	_hold_heroes()
	planter = _building_at(SPOT) as BerryPlanter
	_check(planter != null and planter.berries() == 5 and _shown(planter) == 5 and planter.current_hp == planter.get_max_hp() - 10,
		"Continue has its 5 berries and its damage")
	Engine.time_scale = GROWING_SPEED
	_check(await _wait_until(func() -> bool: return planter.berries() == 6, A_GROWTH), "and it grows on")


func _run_refund_scenario() -> void:
	print("smoke: --- berry planter: refunds are not gathered ---")
	await _start_fresh_run()
	TimeManager.stop()
	_hold_heroes()
	_raise_rank(2)
	ResourceManager.add(&"wood", 20)
	ResourceManager.add(&"stone", 20)
	ResourceManager.add(&"clay", 20)
	var fence: Building = await _built(&"wooden_fence", SPOT, {&"wood": 3})
	var blueprint: Building = BuildManager.place_blueprint(fence.definition, Transform3D(Basis(), SPOT + Vector3(0, 0, 3)), {&"wood": 3})
	ResourceManager.spend(&"wood", 10)
	var counted: int = int(GameManager.stats[&"gathered"])
	_check(BuildManager.remove_blueprint(blueprint) and ResourceManager.get_count(&"wood") == 13, "a blueprint taken back gives its wood back")
	var stone: int = ResourceManager.get_count(&"stone")
	_check(Upgrade.order(fence, fence.definition.upgrades[0]) and ResourceManager.get_count(&"stone") < stone
		and fence.upgrade.take_back() and ResourceManager.get_count(&"stone") == stone, "so does an upgrade")
	var wood: int = ResourceManager.get_count(&"wood")
	_check(Dismantle.dismantle(fence) and ResourceManager.get_count(&"wood") == wood + 1, "a dismantled fence gives back half")
	_check(int(GameManager.stats[&"gathered"]) == counted, "none of it counts as gathered")
	ResourceManager.add(&"wood", 1)
	_check(int(GameManager.stats[&"gathered"]) == counted + 1, "what is gathered after does")


# --- Helpers -----------------------------------------------------------------

func _planter(berries: int) -> BerryPlanter:
	var planter: BerryPlanter = await _built(&"berry_planter", SPOT, PAID) as BerryPlanter
	planter.patch().set_berries(berries)
	return planter


func _shown(planter: BerryPlanter) -> int:
	return planter.get_node("Visual/Berries").get_children().filter(func(berry: Node3D) -> bool: return berry.is_visible_in_tree()).size()


func _find_patch() -> BerryPatch:
	var found: Array[Node] = get_tree().root.find_children("*", "BerryPatch", true, false)
	return found[0] as BerryPatch if not found.is_empty() else null


func _thief(at: Vector3) -> Mob:
	return _spawn_mob(load(GREMLIN) as MobDefinition, at)


func _pointer() -> PointerCommands:
	return _main.find_children("*", "PointerCommands", true, false)[0] as PointerCommands


func _card_says(text: String) -> bool:
	return _label_on_screen(_card(), text)
