extends "res://tests/automated/smoke_scenario.gd"

## The build bar: B opens build mode with a picture, the cost and the
## number key of every building along the bottom. The player picks one by
## click or by key and places it. Found in the scene, not through the HUD.

## Everything a building costs, with room to spare.
const STASH: Array[StringName] = [&"wood", &"stone", &"clay", &"scrap", &"glow_shards"]
## Free ground beside the hero to build on.
const SPOT: Vector3 = Vector3(5.0, 0.0, 6.0)
const ELEVEN: int = 11


func run() -> void:
	print("smoke: --- build bar scenario ---")
	await _start_fresh_run(_config(60.0))  # a perk pick stays open
	TimeManager.stop()
	# Nobody hammers the blueprints up, and the camera stays put.
	for hero: Hero in Party.heroes():
		hero.set_physics_process(false)
	Party.player_hero().global_position = Vector3(3.0, 0.0, 6.0)
	await _camera_settles()
	await _check_locked()
	_raise_rank(BaseCore.MAX_RANK)
	await _check_opens_and_closes()
	await _check_costs_follow_the_stash()
	await _check_pick_by_click()
	await _check_pick_by_key()
	await _check_says_whether_it_can_be_placed()
	await _check_turning()
	await _check_eleven()
	await _check_offer_changes_while_open()
	await _close_main()


## At rank 1: what the rank does not open yet wears a padlock, and
## neither its key, a click on it nor placing gets past that.
func _check_locked() -> void:
	_fill_stash(20)
	await _press(&"toggle_build_mode")
	await _point(_screen(SPOT))
	var locked: Array = _slots().filter(func(slot: BuildSlot) -> bool: return slot.is_locked()).map(
		func(slot: BuildSlot) -> StringName: return slot.definition.id)
	_check(locked == [&"reinforced_wall", &"watch_post", &"snap_trap", &"glow_lantern"], "rank 1 has four padlocks on the bar (%s)" % [locked])
	var before: int = _blueprints().size()
	await _press_key(KEY_4)
	_check(_chosen() == [&"wooden_fence"] and _bar().status_text() == "Needs camp rank 2" and _label_on_screen(_bar(), "Watch Post"),
		"the Watch Post's key says it needs camp rank 2, and the fence stays chosen")
	await _click(_slot(&"glow_lantern").get_global_rect().get_center(), MOUSE_BUTTON_LEFT)
	_check(_chosen() == [&"wooden_fence"] and _bar().status_text() == "Needs camp rank 3" and _blueprints().size() == before,
		"a click on the Glow Lantern says rank 3, and nothing is placed")
	_check(await _wait_until(func() -> bool: return _bar().status_text() != "Needs camp rank 3" and _label_on_screen(_bar(), "Wooden Fence"),
		BuildBar.REFUSED_SECONDS + 1.0), "then the bar is back to the fence")
	_check(not BuildManager.enter_build_mode(BuildManager.get_definition(&"watch_post")), "no placement of a locked building starts")
	_raise_rank(2)
	await _frames(2)
	_check(not _slot(&"watch_post").is_locked() and _slot(&"glow_lantern").is_locked(), "rank 2 takes the Watch Post's padlock off at once")
	await _press_key(KEY_4)
	_check(_chosen() == [&"watch_post"], "and its key chooses it")
	await _press(&"toggle_build_mode")


func _check_opens_and_closes() -> void:
	_check(_bar() == null, "no build bar outside build mode")
	await _press(&"toggle_build_mode")
	_check(BuildManager.is_in_build_mode() and _bar() != null, "B opens build mode and the bar")
	await _press(&"toggle_build_mode")
	_check(not BuildManager.is_in_build_mode() and _bar() == null, "B closes both")
	await _press(&"toggle_build_mode")
	await _press(&"pause")
	_check(not BuildManager.is_in_build_mode() and _bar() == null and not get_tree().paused, "Esc closes both, and does not pause")
	await _press(&"toggle_build_mode")
	await _click(_screen(SPOT), MOUSE_BUTTON_RIGHT)
	_check(not BuildManager.is_in_build_mode() and _bar() == null, "a right-click on the ground closes both")
	await _press(&"toggle_build_mode")
	await _click(_slot(&"watch_post").get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	_check(not BuildManager.is_in_build_mode() and _bar() == null, "so does a right-click on the bar")


func _check_costs_follow_the_stash() -> void:
	_fill_stash(0)
	await _press(&"toggle_build_mode")
	var ids: Array = _slots().map(func(slot: BuildSlot) -> StringName: return slot.definition.id)
	_check(ids == [&"wooden_fence", &"gate", &"reinforced_wall", &"watch_post", &"snap_trap", &"glow_lantern", &"storage_crate", &"crafting_table"],
		"all eight buildings are on the bar, in order (%s)" % [ids])
	_check(_slots().all(func(slot: BuildSlot) -> bool: return slot.picture() != null), "each with its picture")
	_check(_slot(&"watch_post").cost_shown() == {&"wood": 5, &"stone": 2}, "the Watch Post shows 5 Wood and 2 Stone")
	_check(_slots().all(func(slot: BuildSlot) -> bool: return slot.is_dimmed()), "an empty stash dims them all")
	ResourceManager.add(&"wood", 3)
	await _frames(2)
	_check(not _slot(&"wooden_fence").is_dimmed() and _slot(&"watch_post").is_dimmed(), "3 Wood light the fence up at once, not the Watch Post")
	_check(PerkManager.take(Party.player_hero(), &"builders_knack"), "took Builder's Knack")
	await _frames(2)
	_check(_slot(&"wooden_fence").cost_shown() == {&"wood": 2} and _slot(&"reinforced_wall").cost_shown() == {&"stone": 3, &"clay": 2},
		"Builder's Knack takes its Wood off on the open bar")
	PerkManager.restore(Party.player_hero(), [])
	await _press(&"toggle_build_mode")


func _check_pick_by_click() -> void:
	_fill_stash(20)
	await _press(&"toggle_build_mode")
	await _point(_screen(SPOT))
	_check(_chosen() == [&"wooden_fence"], "the fence is chosen at first, and marked (%s)" % [_chosen()])
	# The ghost is on good ground, so a click that got through would place it.
	_check(await _wait_until(func() -> bool: return _bar().status_text() == BuildBar.CAN_PLACE, 3.0), "the ground there is free")
	var before: int = _blueprints().size()
	await _click(_slot(&"snap_trap").get_global_rect().get_center(), MOUSE_BUTTON_LEFT)
	_check(BuildManager.get_active_definition().id == &"snap_trap" and _chosen() == [&"snap_trap"], "a click on a picture chooses it")
	_check(_label_on_screen(_bar(), "Snap Trap"), "its name shows")
	var rect: Rect2 = _bar().get_global_rect()
	await _click(rect.position + Vector2(rect.size.x * 0.5, 4.0), MOUSE_BUTTON_LEFT)
	_check(_blueprints().size() == before and ResourceManager.get_count(&"wood") == 20, "no click on the bar places anything behind it")
	await _place(SPOT, &"snap_trap")
	await _press(&"toggle_build_mode")


func _check_pick_by_key() -> void:
	_fill_stash(20)
	await _press(&"toggle_build_mode")
	for i in _slots().size():
		await _press_key(KEY_1 + i)
		_check(_chosen() == [_slots()[i].definition.id] and _slots()[i].key_text() == str(i + 1),
			"%d chooses %s" % [i + 1, _slots()[i].definition.display_name])
	await _press_key(KEY_4)
	var post: Vector3 = SPOT + Vector3(0.0, 0.0, -3.0)
	await _place(post, &"watch_post")
	# The ghost meets what stands there, so a second click takes it back.
	var before: int = _blueprints().size()
	await _click(_screen(post), MOUSE_BUTTON_LEFT)
	_check(_blueprints().size() == before - 1 and ResourceManager.get_count(&"wood") == 20, "a click on the fresh blueprint takes it back for its cost")
	await _press(&"toggle_build_mode")


func _check_says_whether_it_can_be_placed() -> void:
	_fill_stash(20)
	await _press(&"toggle_build_mode")
	await _point(_screen(Vector3.ZERO))
	_check(await _wait_until(func() -> bool: return _bar().status_text() == BuildBar.BLOCKED, 3.0), "over the campfire: it cannot go here")
	_fill_stash(0)
	_check(await _wait_until(func() -> bool: return _bar().status_text() == BuildBar.TOO_DEAR, 3.0), "with an empty stash: not enough for it")
	await _press(&"toggle_build_mode")


## The bar says which key turns the building, and the key does.
func _check_turning() -> void:
	_fill_stash(20)
	var spot: Vector3 = SPOT + Vector3(0.0, 0.0, -3.0)
	await _press(&"toggle_build_mode")
	await _point(_screen(spot))
	_check(_label_on_screen(_bar(), "R") and _label_on_screen(_bar(), BuildBar.TURN), "the bar shows that R turns it")
	await _press_key(KEY_R)
	var before: Array[Node] = _blueprints()
	await _place(spot, &"wooden_fence")
	var placed: Array = _blueprints().filter(func(node: Node) -> bool: return not before.has(node))
	_check(placed.size() == 1 and absf((placed[0] as Node3D).global_basis.x.z) > 0.99, "after R the fence stands a quarter turn round")
	await _click(_screen(spot), MOUSE_BUTTON_LEFT)  # takes it back
	await _press_key(KEY_R)
	await _press(&"toggle_build_mode")


## What is on offer can change under the open bar.
func _check_offer_changes_while_open() -> void:
	Profile.delete()
	Profile.record_chapter_won(1)
	_fill_stash(20)
	await _press(&"toggle_build_mode")
	_check(not _slot(&"scarecrow").is_locked() and _slot(&"berry_planter") == null, "the Scarecrow is on offer, the Berry Planter is not known")
	await _click(_slot(&"scarecrow").get_global_rect().get_center(), MOUSE_BUTTON_LEFT)
	await _place(SPOT + Vector3(0.0, 0.0, -3.0), &"scarecrow")
	await _frames(2)
	_check(_slot(&"scarecrow").is_locked() and _bar().status_text() == BuildOffer.ONE_AT_A_TIME, "once it is placed there is no second one")
	(_blueprints().back() as Building).take_damage(9999)
	await _frames(3)
	_check(not _slot(&"scarecrow").is_locked(), "when it is gone there is")
	GameManager.record(&"gathered", 500)
	await _frames(2)
	_check(_slot(&"berry_planter") != null, "a badge earned meanwhile adds its building")
	await _press(&"toggle_build_mode")


## Eleven buildings (copies stand in for those to come): the keys end at the
## tenth, and the bar stays clear of the rest of the HUD.
func _check_eleven() -> void:
	Profile.record_chapter_won(1)  # everything on the list is on the bar
	Profile.record_chapter_won(2)
	Profile.grant_badge_for_tests(&"gatherer")
	var known: Array[BuildingDefinition] = BuildManager.get("_definitions")
	var real: int = known.size()
	for i in ELEVEN - real:
		var extra: BuildingDefinition = BuildManager.get_definition(&"crafting_table").duplicate() as BuildingDefinition
		extra.id = StringName("extra_%d" % i)
		known.append(extra)
	_fill_stash(20)
	await _press(&"toggle_build_mode")
	_check(_slots().size() == ELEVEN and _slots().all(func(slot: BuildSlot) -> bool: return _bar().get_global_rect().encloses(slot.get_global_rect())),
		"the bar holds eleven")
	var keys: Array = _slots().map(func(slot: BuildSlot) -> String: return slot.key_text())
	_check(keys.slice(7) == ["8", "9", "0", ""], "the keys go on 8, 9, 0 and then none (%s)" % [keys])
	for i in 3:
		await _press_key([KEY_8, KEY_9, KEY_0][i])
		_check(BuildManager.get_active_definition() == known[7 + i], "%s chooses building %d" % [["8", "9", "0"][i], 8 + i])
	await _click(_slots()[10].get_global_rect().get_center(), MOUSE_BUTTON_LEFT)
	_check(BuildManager.get_active_definition() == known[10], "a click chooses the eleventh")
	await _check_clear_of_the_hud()
	await _press(&"toggle_build_mode")
	known.resize(real)


## The messages that can come while building, one after the other: toasts
## and a banner, every story card, a rescue and a perk pick.
func _check_clear_of_the_hud() -> void:
	_check(get_viewport().get_visible_rect().encloses(_bar().get_global_rect()), "eleven fit on the screen (%s)" % _bar().get_global_rect())
	for i in 3:
		_hud().call(&"show_toast", "Nela took Builder's Knack!")
	_hud().call(&"show_banner", "Bramble Beast!", Announcements.COLOR_BEAST, "A fallen tree, woken up angry by the dark. It wrecks what we build.")
	_check(await _wait_until(func() -> bool: return _label_on_screen(_hud(), "BRAMBLE BEAST!"), 3.0), "a banner shows")
	await _frames(1)
	_check_no_overlap("with a banner and toasts")
	for beat: StoryBeat in StoryLibrary.all().filter(func(it: StoryBeat) -> bool: return it.trigger in [&"dawn", &"shard"]):
		_hud().call(&"show_story", beat, MoonLantern.find(get_tree()).hint_text(), Callable())
		await _wait(0.6)
		_check_no_overlap("with the story card %s" % beat.id)
	_story_card_shown().dismiss()
	await _check_clear_of_rescue()
	await _check_clear_of_perk_pick()


## The player's hero helps the companion up with the bar open.
func _check_clear_of_rescue() -> void:
	var player: Hero = Party.player_hero()
	var companion: Hero = Party.companion()
	var stood: Vector3 = companion.global_position
	companion.global_position = player.global_position + Vector3(1.0, 0.0, 0.0)
	player.set_physics_process(true)
	companion.clear_invulnerability()
	companion.take_damage(9999)
	_check(await _wait_until(func() -> bool: return _label_on_screen(_hud(), "Helping Nela up!"), 5.0) and _bar() != null,
		"the rescue plate shows while the bar is open")
	await _frames(2)
	_check_no_overlap("with the rescue plate")
	_check(await _wait_until(func() -> bool: return not companion.is_down(), 8.0), "and the companion is up again")
	player.set_physics_process(false)
	companion.global_position = stood


## The pick has the mouse and the keys 1-3 to itself: the bar makes room
## and is back after it.
func _check_clear_of_perk_pick() -> void:
	PerkManager.open_picker(Party.player_hero())
	await _frames(2)
	_check(PerkManager.is_picking() and _bar() == null and BuildManager.is_in_build_mode(), "a perk pick puts the bar away, not build mode")
	PerkPicker.find(get_tree()).pick(0)
	await _frames(2)
	_check(not PerkManager.is_picking() and _bar() != null, "it is back after the pick")
	PerkManager.restore(Party.player_hero(), [])


## None of the HUD's plates lies over the bar.
func _check_no_overlap(when: String) -> void:
	var over: Array = get_tree().get_nodes_in_group(ScreenRoom.PLATES).filter(func(plate: Control) -> bool:
		return plate != _bar() and plate.is_visible_in_tree() and plate.get_global_rect().intersects(_bar().get_global_rect()))
	_check(over.is_empty(), "%s, nothing lies over the bar (%s, bar %s)" % [
		when, over.map(func(plate: Control) -> String: return "%s %s" % [plate, plate.get_global_rect()]), _bar().get_global_rect()])


# --- Helpers -----------------------------------------------------------------

## The build bar on screen, or null.
func _bar() -> BuildBar:
	for node in _hud().find_children("*", "BuildBar", true, false):
		if (node as BuildBar).is_visible_in_tree():
			return node as BuildBar
	return null


func _slots() -> Array[BuildSlot]:
	return _bar().slots()


func _slot(id: StringName) -> BuildSlot:
	for slot in _slots():
		if slot.definition.id == id:
			return slot
	return null


## The buildings marked as chosen.
func _chosen() -> Array:
	return _slots().filter(func(slot: BuildSlot) -> bool: return slot.is_chosen()).map(
		func(slot: BuildSlot) -> StringName: return slot.definition.id)


func _blueprints() -> Array[Node]:
	return get_tree().get_nodes_in_group(Building.BLUEPRINT_GROUP)


func _fill_stash(count: int) -> void:
	for id in STASH:
		ResourceManager.spend(id, ResourceManager.get_count(id))
		ResourceManager.add(id, count)


## Clicks on the free ground at `spot`: one blueprint of `id` goes there.
func _place(spot: Vector3, id: StringName) -> void:
	var before: Array[Node] = _blueprints()
	await _point(_screen(spot))
	_check(await _wait_until(func() -> bool: return _bar().status_text() == BuildBar.CAN_PLACE, 3.0), "%s can go here" % id)
	await _click(_screen(spot), MOUSE_BUTTON_LEFT)
	var placed: Array = _blueprints().filter(func(node: Node) -> bool: return not before.has(node))
	_check(placed.size() == 1 and (placed[0] as Building).definition.id == id
		and Ground.distance((placed[0] as Building).global_position, spot) < 0.3, "a click on the ground places the %s there" % id)


func _screen(at: Vector3) -> Vector2:
	return get_viewport().get_camera_3d().unproject_position(at)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## Moves the mouse to `spot` on the screen.
func _point(spot: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = get_viewport().get_final_transform() * spot
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	await _frames(2)
	# The ghost is there; what it overlaps is known two physics ticks on.
	for i in 2:
		await get_tree().physics_frame
	await _frames(1)


func _click(spot: Vector2, button: MouseButton) -> void:
	await _point(spot)
	for pressed in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = get_viewport().get_final_transform() * spot
		event.global_position = event.position
		Input.parse_input_event(event)
		await _frames(2)
