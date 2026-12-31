extends "res://tests/automated/smoke_scenario.gd"

## Raising the camp rank at the campfire: by day only, one rank after the
## other, what the player is told, and Continue. The padlocks on the
## build bar are in build_bar.gd, an old save in run_lifecycle.gd.

const OPENED_BY_2: String = "You can build: Reinforced Wall, Watch Post, Snap Trap"
const TO_UPGRADE_TO: String = "Upgrades: "


func run() -> void:
	print("smoke: --- camp rank scenario ---")
	await _start_fresh_run()
	for hero: Hero in Party.heroes():
		hero.set_physics_process(false)
	Party.player_hero().global_position = _campfire().global_position + Vector3(2.0, 0.0, 0.0)
	await _check_not_at_night()
	await _check_by_day()
	await _check_told_after_a_level_up()
	await _check_continue()
	await _start_fresh_run()
	_check(_campfire().rank == 1 and _campfire().max_hp == 150, "a new run starts at rank 1")
	await _close_main()


func _check_not_at_night() -> void:
	_fill_stash()
	while not TimeManager.is_night():
		TimeManager.skip_phase()
	TimeManager.stop()
	get_tree().get_first_node_in_group("mob_spawner").process_mode = Node.PROCESS_MODE_DISABLED
	for phase in [TimeManager.Phase.NIGHT, TimeManager.Phase.DAWN]:
		TimeManager.current_phase = phase
		_panel().open()
		var name_of_phase: String = TimeManager.get_phase_name()
		_check(_rank_recipes() == ["Stone Ring"] and _label_on_screen(_panel(), "By day only"),
			"%s: the Stone Ring is listed and says it is by day only (%s)" % [name_of_phase, _rank_recipes()])
		_check(_button("Stone Ring").disabled and not CraftingManager.craft(_recipe(&"stone_ring"), Party.player_hero())
			and _campfire().rank == 1 and ResourceManager.get_count(&"wood") == 20, "%s: it cannot be made, and costs nothing" % name_of_phase)
		_panel().close()


func _check_by_day() -> void:
	TimeManager.current_phase = TimeManager.Phase.DAY
	_campfire().take_damage(100)
	_panel().open()
	_check(not _label_on_screen(_panel(), "By day only"), "by day nothing speaks against it")
	_button("Stone Ring").pressed.emit()
	_check(_campfire().rank == 2 and _campfire().current_hp == 175 and _strip_shows(_campfire()), "the camp is at rank 2 at once, with a full 175 HP")
	_check(ResourceManager.get_count(&"wood") == 10 and ResourceManager.get_count(&"stone") == 15, "for 10 Wood and 5 Stone")
	_check(_rank_recipes() == ["Stone Hearth"], "now only the Stone Hearth is listed (%s)" % [_rank_recipes()])
	_panel().close()
	_check(await _wait_until(func() -> bool: return _label_on_screen(_hud(), "CAMP RANK 2!") and _opened_label() != null, 8.0),
		"a banner comes up for rank 2")
	var told: PackedStringArray = _opened_label().text.split("\n")
	_check(told[0] == OPENED_BY_2 and told[1].begins_with(TO_UPGRADE_TO) and told[1].contains("Reinforced Wall"),
		"which names the buildings it opened and the upgrades (%s)" % [told])
	await _check_banner_has_room()


## Raised at sunset with a level-up for it: the level-up's banner comes
## first, and nightfall does not swallow the rank's.
func _check_told_after_a_level_up() -> void:
	TimeManager.current_phase = TimeManager.Phase.SUNSET
	var player: Hero = Party.player_hero()
	var recorder: AnnouncementRecorder = AnnouncementRecorder.new()
	Announcements.register_display(recorder)
	ProgressionManager.award_xp(player, ProgressionManager.get_xp_to_next_level(player) - 1, &"test")
	_fill_stash()
	_check(CraftingManager.craft(_recipe(&"stone_hearth"), player) and _campfire().rank == 3 and _campfire().max_hp == 225,
		"at sunset the Stone Hearth makes rank 3 with 225 HP")
	# Rank 2's banner, cut off by it, comes again before rank 3's.
	_check(recorder.banner_texts() == ["Level up!"], "the level-up is told first (%s)" % [recorder.banner_texts()])
	TimeManager.night_started.emit(TimeManager.day_number)
	_check(await _wait_until(func() -> bool: return recorder.banner_texts().has("Camp rank 3!"), 20.0), "then, after nightfall, rank 3")
	var told: String = recorder.handed.back()["subtitle"]
	_check(told.begins_with("You can build: Glow Lantern\nUpgrades: ") and told.contains("Bramble Wall") and told.contains("Big Lantern"),
		"with the building and the upgrades it opened (%s)" % told)
	Announcements.unregister_display(recorder)
	_hud().call(&"show_banner", "Camp rank 3!", Color.WHITE, told)
	await _check_banner_has_room()
	TimeManager.current_phase = TimeManager.Phase.DAY
	_panel().open()
	_check(_rank_recipes().is_empty(), "at rank 3 no rank recipe is listed")
	_panel().close()


func _check_continue() -> void:
	_campfire().take_damage(25)
	await _continue_from(SaveManager.parse(SaveManager.serialize(RunSession.snapshot())))
	var recorder: AnnouncementRecorder = AnnouncementRecorder.new()
	Announcements.register_display(recorder)
	_check(_campfire().rank == 3 and _campfire().current_hp == 200, "Continue keeps rank 3 and the campfire's 200 HP")
	await _wait(8.0)
	_check(not recorder.banner_texts().any(func(text: String) -> bool: return text.begins_with("Camp rank")),
		"and does not tell of the rank again (%s)" % [recorder.banner_texts()])
	Announcements.unregister_display(recorder)


# --- Helpers -----------------------------------------------------------------

## The line under the banner that says what a rank opened, or null.
func _opened_label() -> Label:
	for node in _hud().find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label.text.begins_with("You can build: ") and label.is_visible_in_tree():
			return label
	return null


## The banner's second plate stays between what stands left and right of
## it: the story card's place and the toasts'. The headless window is so
## small that its lines come out twice as high as on a real screen.
func _check_banner_has_room() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var words: Rect2 = _opened_label().get_global_rect()
	var toast: HudToast = _hud().call(&"show_toast", "Badge earned: Torch Bearer!", "torch")
	await get_tree().process_frame
	await get_tree().process_frame
	var right: float = toast.get_global_rect().position.x
	_check(words.position.x > 20.0 and words.end.x < right and words.end.y < get_viewport().get_visible_rect().size.y * 0.5,
		"it has room on the screen, a toast beside it (%s, toast from %d)" % [words, right])


func _panel() -> Node:
	return get_tree().get_first_node_in_group("crafting_panel")


## The names of the rank recipes the open panel lists.
func _rank_recipes() -> Array:
	return ["Stone Ring", "Stone Hearth"].filter(func(recipe: String) -> bool: return _button(recipe).is_visible_in_tree())


func _button(recipe: String) -> Button:
	for node in _panel().find_children("*", "Button", true, false):
		if (node as Button).tooltip_text == recipe:
			return node as Button
	return null


func _fill_stash() -> void:
	for id in [&"wood", &"stone", &"clay", &"scrap"]:
		ResourceManager.add(id, 20)
