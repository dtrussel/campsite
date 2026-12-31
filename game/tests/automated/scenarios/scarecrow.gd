extends "res://tests/automated/building_scenario.gd"

## The Scarecrow: opened for good by winning Chapter 1, one at a time,
## and imps go for it instead of the campfire. Also how a player is told
## of a building the profile unlocks.

const IMP: String = "res://resources/mobs/shadow_imp.tres"
const BEAST: String = "res://resources/mobs/bramble_beast.tres"
const GREMLIN: String = "res://resources/mobs/mushroom_gremlin.tres"
const SPOT: Vector3 = Vector3(5.0, 0, 5.0)
## Free ground on the screen while the hero stands by the fire.
const OTHER: Vector3 = Vector3(-3.0, 0, 5.5)
const PAID: Dictionary = {&"wood": 6, &"scrap": 1}


func run() -> void:
	await _run_bar_scenario()
	await _run_lure_scenario()
	await _run_not_lured_scenario()
	await _run_kept_scenario()
	await _run_told_scenario()
	await _close_main()


func _run_bar_scenario() -> void:
	print("smoke: --- scarecrow: unlocked, ranked, one at a time ---")
	await _start_fresh_run()
	TimeManager.stop()
	_hold_heroes()
	_fill_stash()
	var scarecrow: BuildingDefinition = BuildManager.get_definition(&"scarecrow")
	BuildManager.enter_build_mode(BuildManager.get_definition(&"wooden_fence"))
	await get_tree().process_frame
	_check(_slot() == null, "a fresh profile has no Scarecrow on the bar")
	Profile.record_chapter_won(1)
	await get_tree().process_frame
	_check(_slot() != null and _slot().is_locked(), "a profile that won Chapter 1 has it, with a padlock at rank 1")
	_raise_rank(2)
	await get_tree().process_frame
	_check(not _slot().is_locked(), "rank 2 opens it")
	BuildManager.choose(scarecrow)
	await _click_ground(SPOT)
	_check(_scarecrows().size() == 1, "a click places it")
	await get_tree().process_frame
	_check(_slot().is_locked() and _bar().status_text() == BuildOffer.ONE_AT_A_TIME, "then the bar says there can be only one")
	await _click_ground(OTHER)
	_check(_scarecrows().size() == 1, "and a second click places no other")
	BuildManager.exit_build_mode()
	_check(not BuildManager.enter_build_mode(scarecrow), "not while it is under construction")
	_scarecrows()[0].complete_construction()
	_check(not BuildManager.enter_build_mode(scarecrow), "nor while it stands")
	_check(BuildManager.start_move(_scarecrows()[0]), "but it can be moved")
	await _click_ground(OTHER)
	_check(_scarecrows().size() == 1 and Ground.distance(_scarecrows()[0].global_position, OTHER) < 0.3, "to where the click is")
	_check(Dismantle.dismantle(_scarecrows()[0]), "and dismantled")
	_check(BuildManager.enter_build_mode(scarecrow), "after which another can be built")
	BuildManager.exit_build_mode()


func _run_lure_scenario() -> void:
	print("smoke: --- scarecrow: imps ---")
	await _start_fresh_run()
	TimeManager.stop()
	var player: Hero = _hold_heroes()
	player.global_position = Vector3(-12, 0, 0)
	var scarecrow: Building = await _built(&"scarecrow", SPOT, PAID)
	var fire: BaseCore = _campfire()
	var near: Mob = _spawn_mob(load(IMP) as MobDefinition, SPOT + Vector3(3.5, 0, 3.5))
	_check(await _wait_until(func() -> bool: return scarecrow.current_hp < scarecrow.get_max_hp(), 12.0), "an imp near it chews the Scarecrow")
	_check(fire.current_hp == fire.get_max_hp(), "and not the campfire")
	player.global_position = near.global_position + Vector3(1.0, 0, 0)
	player.clear_invulnerability()
	var hp: int = player.current_hp
	_check(await _wait_until(func() -> bool: return player.current_hp < hp, 6.0), "it turns on a hero who comes close")
	player.global_position = Vector3(-12, 0, 0)
	hp = scarecrow.current_hp
	_check(await _wait_until(func() -> bool: return scarecrow.current_hp < hp, 8.0), "and goes back to the Scarecrow when the hero is gone")

	var far: Mob = _spawn_mob(load(IMP) as MobDefinition, Vector3(0.0, 0, -5.0))
	_check(await _wait_until(func() -> bool: return fire.current_hp < fire.get_max_hp(), 10.0) and Ground.distance(far.global_position, SPOT) > 6.0,
		"an imp farther off goes for the campfire")
	far.remove_from_group("mobs")
	far.queue_free()
	hp = fire.current_hp
	scarecrow.take_damage(9999)
	_check(await _wait_until(func() -> bool: return fire.current_hp < hp, 12.0), "once the Scarecrow falls, its imp goes for the campfire")
	await _clear_staged_mobs()


func _run_not_lured_scenario() -> void:
	print("smoke: --- scarecrow: a blueprint, a beast and a gremlin ---")
	await _start_fresh_run()
	TimeManager.stop()
	_hold_heroes().global_position = Vector3(-12, 0, 0)
	var blueprint: Building = BuildManager.place_blueprint(BuildManager.get_definition(&"scarecrow"), Transform3D(Basis(), SPOT), PAID)
	_spawn_mob(load(IMP) as MobDefinition, Vector3(5.0, 0, 1.0))
	_check(await _wait_until(func() -> bool: return _campfire().current_hp < _campfire().get_max_hp(), 10.0), "a blueprint lures no imp")
	await _clear_staged_mobs()
	blueprint.complete_construction()

	var fence: Building = await _built(&"wooden_fence", SPOT + Vector3(4.5, 0, 0), {})
	_spawn_mob(load(BEAST) as MobDefinition, SPOT + Vector3(5.0, 0, 3.5))
	_check(await _wait_until(func() -> bool: return not is_instance_valid(fence) or fence.current_hp < fence.get_max_hp(), 15.0)
		and blueprint.current_hp == blueprint.get_max_hp(), "a beast near the Scarecrow goes for the nearer fence, as for any building")
	await _clear_staged_mobs()

	ResourceManager.add(&"wood", 10)
	var thief: Mob = _spawn_mob(load(GREMLIN) as MobDefinition, SPOT + Vector3(0, 0, 3.0))
	_check(await _wait_until(func() -> bool: return thief.is_fleeing, 15.0) and thief.loot_amount > 0
		and blueprint.current_hp == blueprint.get_max_hp(), "a gremlin runs past it to the stash")
	await _clear_staged_mobs()
	for path: String in [BEAST, GREMLIN, "res://resources/mobs/moon_eater.tres"]:
		_check(not (load(path) as MobDefinition).follows_lures, "%s follows no lure" % path.get_file())


func _run_kept_scenario() -> void:
	print("smoke: --- scarecrow: repaired, and kept by a run ---")
	Profile.record_chapter_won(1)
	await _start_fresh_run()
	TimeManager.stop()
	_hold_heroes()
	var scarecrow: Building = await _built(&"scarecrow", SPOT, PAID)
	scarecrow.take_damage(30)
	_check(scarecrow.is_in_group(Repair.GROUP), "a damaged one can be repaired")
	scarecrow.repair(scarecrow.repair_per_tap)
	var hp: int = scarecrow.current_hp
	_check(hp == scarecrow.get_max_hp() - 30 + scarecrow.repair_per_tap, "a tap mends it")
	Profile.delete()
	await _continue_from(SaveManager.parse(SaveManager.serialize(RunSession.snapshot())))
	_hold_heroes()
	scarecrow = _building_at(SPOT)
	_check(scarecrow is Scarecrow and scarecrow.is_built() and scarecrow.current_hp == hp and scarecrow.paid_cost() == PAID,
		"Continue has it as it was, though the profile is gone")
	_check(not BuildManager.get_known_definitions().has(scarecrow.definition), "and the bar does not")
	_check(BuildingMove.reason_off(scarecrow) == "" and Dismantle.refund_of(scarecrow) == {&"wood": 3}, "it can still be moved and dismantled")


## With a stand-in list, so that a badge opens a building too.
func _run_told_scenario() -> void:
	print("smoke: --- scarecrow: told of an unlock ---")
	Profile.delete()
	var list: Dictionary = BuildingUnlocks.list
	BuildingUnlocks.list = list.duplicate()
	BuildingUnlocks.list[&"watch_post"] = {BuildingUnlocks.BADGE: &"gatherer"}
	_check(_badge_card(&"chapter_1").contains("Opens the Scarecrow") and _badge_card(&"gatherer").contains("Opens the Watch Post")
		and not _badge_card(&"builder").contains("Opens"), "the scrapbook says it on the badges")

	await _start_fresh_run()
	_raise_rank(2)
	var post: BuildingDefinition = BuildManager.get_definition(&"watch_post")
	_check(not BuildOffer.is_on(post), "without its badge a building is locked")
	GameManager.record(&"gathered", 500)
	await get_tree().process_frame
	_check(_toasts_shown().any(func(toast: HudToast) -> bool: return toast.text() == "New building: Watch Post!"), "a badge earned in the run tells of it by toast")
	_check(BuildOffer.is_on(post), "and it can be built in that run")
	await _skip_to_dawn(3)
	var screen: Node = get_tree().get_first_node_in_group("end_screen")
	var story: StoryBook = null
	for node in get_tree().root.find_children("*", "StoryBook", true, false):
		story = node as StoryBook
	_check(GameManager.run_state == GameManager.RunState.WON and _has_label(screen, "New building: Scarecrow!")
		and _has_label(screen, "New building: Watch Post!"), "the end screen names both buildings the run unlocked")
	if story != null:
		story.queue_free()

	await _start_fresh_run()
	await _skip_to_dawn(3)
	screen = get_tree().get_first_node_in_group("end_screen")
	_check(GameManager.run_state == GameManager.RunState.WON and not _has_label(screen, "New building: Scarecrow!"), "winning again names none")
	BuildingUnlocks.list = list


# --- Helpers -----------------------------------------------------------------

func _fill_stash() -> void:
	ResourceManager.add(&"wood", 20)
	ResourceManager.add(&"scrap", 5)


func _bar() -> BuildBar:
	return _main.find_child("BuildBar", true, false) as BuildBar


## The Scarecrow's place on the bar, or null.
func _slot() -> BuildSlot:
	for slot in _bar().slots():
		if slot.definition.id == &"scarecrow":
			return slot
	return null


func _scarecrows() -> Array:
	return get_tree().get_nodes_in_group(Building.BUILDINGS_GROUP).filter(func(node: Node) -> bool:
		return node is Scarecrow and (node as Building).is_standing())


## Points at `ground` until the ghost has looked at it, then clicks.
func _click_ground(ground: Vector3) -> void:
	await _camera_settles()
	_move_mouse(get_viewport().get_camera_3d().unproject_position(ground))
	await get_tree().process_frame
	for i in 3:
		await get_tree().physics_frame
	await get_tree().process_frame
	await _click_at(ground, MOUSE_BUTTON_LEFT)


func _has_label(root: Node, text: String) -> bool:
	return root.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text == text)


func _badge_card(id: StringName) -> String:
	var book: Scrapbook = Scrapbook.new()
	add_child(book)
	var text: String = book.badge_text(id)
	book.free()
	return text
