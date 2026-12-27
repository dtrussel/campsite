extends "res://tests/automated/smoke_scenario.gd"

## Announcements of the run's progress: the level-up, torch, lantern,
## companion-down and day chest banners, the badge, journal and perk
## toasts, the restore hold and the perk pick, all through a test
## recorder in the HUD's place.

const LEVEL_UP: String = "Level up!"


func run() -> void:
	await _check_progress_banners_and_perk_toast()
	await _check_day_chest_and_badge()
	await _check_no_level_up_while_restoring()
	await _check_perk_pick()
	await _check_no_banner_during_a_pick()
	await _check_latest_banner_held_through_a_pick()
	await _check_closing_a_pick_answers_once()


## A camp with a recorder registered as its display.
func _record() -> AnnouncementRecorder:
	var recorder: AnnouncementRecorder = AnnouncementRecorder.new()
	Announcements.register_display(recorder)
	return recorder


## The texts of the toasts handed to `recorder`, in order.
func _toast_texts(recorder: AnnouncementRecorder) -> Array[String]:
	var texts: Array[String] = []
	for entry in recorder.handed:
		if entry["kind"] == &"toast":
			texts.append(String(entry["text"]))
	return texts


## The player's level-up, a torch crafted, the lantern's stages and the
## companion going down are banners; the companion's own perk is a toast.
func _check_progress_banners_and_perk_toast() -> void:
	print("smoke: --- announcements progress scenario ---")
	await _start_fresh_run()
	var recorder: AnnouncementRecorder = _record()
	var player: Hero = Party.player_hero()
	var companion: Hero = Party.companion()

	ProgressionManager.award_xp(player, ProgressionManager.get_xp_to_next_level(player), &"test")
	_check(recorder.banner_texts() == [LEVEL_UP], "the player's level-up is announced (%s)" % [recorder.banner_texts()])

	ProgressionManager.award_xp(companion, ProgressionManager.get_xp_to_next_level(companion), &"test")
	var taken: Array[StringName] = PerkManager.perks_of(companion)
	var perk: PerkDefinition = PerkManager.get_definition(taken[0]) if not taken.is_empty() else null
	var line: String = "%s took %s!" % [companion.hero.display_name, perk.display_name if perk != null else "?"]
	_check(recorder.banner_texts() == [LEVEL_UP] and _toast_texts(recorder) == [line],
		"the companion's level-up is no banner, and its perk is a toast (%s, %s)" % [recorder.banner_texts(), _toast_texts(recorder)])

	var torch: CraftingRecipe = _recipe(&"torch")
	for key in torch.inputs.keys():
		ResourceManager.add(StringName(key), int(torch.inputs[key]))
	_check(CraftingManager.craft(torch, player) and recorder.banner_texts().back() == "Torch!  Q",
		"crafting a torch is announced (%s)" % [recorder.banner_texts()])

	var lantern: MoonLantern = MoonLantern.find(get_tree())
	ResourceManager.add(&"glow_shards", lantern.shards_to_next())
	lantern.deliver(player)
	_check(recorder.banner_texts().back() == "The lantern glows brighter!", "a lantern stage is announced (%s)" % [recorder.banner_texts()])
	ResourceManager.add(&"glow_shards", lantern.shards_for_max() - lantern.shards)
	lantern.deliver(player)
	_check(lantern.is_full() and recorder.banner_texts().back() == "The Moon Lantern shines!",
		"the full lantern is announced (%s)" % [recorder.banner_texts()])

	companion.take_damage(companion.max_hp + 10)
	_check(companion.is_down() and recorder.banner_texts().back() == "Ouch!", "the companion going down is announced (%s)" % [recorder.banner_texts()])
	Announcements.unregister_display(recorder)
	await _close_main()


## Surviving night 1 earns a badge with a toast; the day chest is a
## banner with a subtitle, and the page found in it a toast.
func _check_day_chest_and_badge() -> void:
	Profile.delete()
	var config: RunConfig = _config()
	config.day_chest_day = 2
	await _start_fresh_run(config)
	var recorder: AnnouncementRecorder = _record()
	await _skip_to_dawn(1)
	_check(_toast_texts(recorder).has("Badge earned: First Night!"), "a badge earned is a toast (%s)" % [_toast_texts(recorder)])
	TimeManager.skip_phase()
	recorder.dismiss_story()
	await _wait_until(func() -> bool: return recorder.banner_texts().has("A chest by the trees!"), 9.0)
	var chest: DayChest = get_tree().get_first_node_in_group("day_chest") as DayChest
	var chest_banner: Array = recorder.handed.filter(func(entry: Dictionary) -> bool:
		return entry["kind"] == &"banner" and entry["text"] == "A chest by the trees!")
	_check(chest != null and chest_banner.size() == 1 and chest_banner[0]["subtitle"] == "Find it before night",
		"the day chest is announced, with where to look (%s)" % [recorder.banner_texts()])
	if chest != null:
		var page: JournalPage = Journal.get_page(chest.page_id)
		chest.open()
		_check(page != null and _toast_texts(recorder).back() == "Mum's journal: %s!" % page.title,
			"the journal page found is a toast (%s)" % [_toast_texts(recorder)])
	Announcements.unregister_display(recorder)
	await _close_main()


## Level-ups replayed while a save is restored announce nothing; the
## recorder takes over from the HUD as soon as the HUD has registered.
func _check_no_level_up_while_restoring() -> void:
	await _start_fresh_run()
	var recorder: AnnouncementRecorder = AnnouncementRecorder.new()
	var take_over: Callable = func(node: Node) -> void:
		if node.name == "HUD":
			node.ready.connect(func() -> void: Announcements.register_display(recorder), CONNECT_ONE_SHOT)
	get_tree().node_added.connect(take_over)
	var stats: CharacterStatsDefinition = ProgressionManager.get_stats(Party.player_hero())
	await _continue_with_xp(Party.PLAYER, stats.xp_threshold_for_level(3))
	get_tree().node_added.disconnect(take_over)
	_check(ProgressionManager.get_level(Party.player_hero()) == 3 and not recorder.banner_texts().has(LEVEL_UP),
		"level-ups replayed from a save announce nothing (%s)" % [recorder.banner_texts()])
	var player: Hero = Party.player_hero()
	ProgressionManager.award_xp(player, ProgressionManager.get_xp_to_next_level(player), &"test")
	_check(recorder.banner_texts().has(LEVEL_UP), "a level-up after the restore is announced")
	Announcements.unregister_display(recorder)
	await _close_main()


## The perk pick is a request to the display; the recorder answers at
## once with the first card, and the player's hero takes it.
func _check_perk_pick() -> void:
	await _start_fresh_run(_config(5.0))
	var recorder: AnnouncementRecorder = _record()
	var player: Hero = Party.player_hero()
	ProgressionManager.award_xp(player, ProgressionManager.get_xp_to_next_level(player), &"test")
	var picks: Array = recorder.handed.filter(func(entry: Dictionary) -> bool: return entry["kind"] == &"perk_pick")
	var cards: Array = picks[0]["cards"] if not picks.is_empty() else []
	_check(picks.size() == 1 and not cards.is_empty(), "a level-up asks the display for a perk pick")
	_check(not cards.is_empty() and PerkManager.perks_of(player) == [(cards[0] as PerkDefinition).id] and not PerkManager.is_picking(),
		"the card the display answers with is taken (%s)" % [PerkManager.perks_of(player)])
	_check(recorder.banner_texts() == [LEVEL_UP], "the level-up banner comes before the pick")
	Announcements.unregister_display(recorder)
	await _close_main()


## While a perk pick is open no banner is handed; once it is answered
## the one held through it is, and the next ones are again.
func _check_no_banner_during_a_pick() -> void:
	await _start_fresh_run(_config(5.0))
	var recorder: AnnouncementRecorder = _record()
	recorder.hold_perk_picks = true
	var player: Hero = Party.player_hero()
	ProgressionManager.award_xp(player, ProgressionManager.get_xp_to_next_level(player), &"test")
	_check(PerkManager.is_picking(), "a held pick stays open")
	TimeManager.skip_phase()
	await get_tree().process_frame
	_check(recorder.banner_texts() == [LEVEL_UP], "no banner while a perk pick is open (%s)" % [recorder.banner_texts()])
	recorder.answer_perk_pick(0)
	_check(not PerkManager.is_picking() and PerkManager.perks_of(player).size() == 1, "answering the pick takes its card")
	_check(recorder.banner_texts() == [LEVEL_UP, "Back to the fire!"], "the banner held through the pick shows (%s)" % [recorder.banner_texts()])
	TimeManager.skip_phase()
	await get_tree().process_frame
	_check(recorder.banner_texts().size() == 3, "banners show again once the pick is answered (%s)" % [recorder.banner_texts()])
	Announcements.unregister_display(recorder)
	await _close_main()


## The latest banner raised while a pick is open is held, and handed to
## the display when the pick closes; the ones it replaced are not.
func _check_latest_banner_held_through_a_pick() -> void:
	await _start_fresh_run(_config(5.0))
	var recorder: AnnouncementRecorder = _record()
	recorder.hold_perk_picks = true
	var player: Hero = Party.player_hero()
	ProgressionManager.award_xp(player, ProgressionManager.get_xp_to_next_level(player), &"test")
	TimeManager.skip_phase()
	await get_tree().process_frame
	TimeManager.skip_phase()
	await get_tree().process_frame
	_check(recorder.banner_texts() == [LEVEL_UP], "nothing handed while the pick is open (%s)" % [recorder.banner_texts()])
	recorder.answer_perk_pick(0)
	_check(recorder.banner_texts() == [LEVEL_UP, "Night 1!"],
		"the latest banner raised during the pick shows when it closes, and only that one (%s)" % [recorder.banner_texts()])
	Announcements.unregister_display(recorder)
	await _close_main()


## Closing a pick answers it once: a pick its answer opens stays open.
func _check_closing_a_pick_answers_once() -> void:
	await _start_fresh_run()
	var recorder: AnnouncementRecorder = _record()
	recorder.hold_perk_picks = true
	var cards: Array[PerkDefinition] = PerkManager.offer(Party.player_hero())
	var answers: Array = []
	var second: Callable = func(perk: PerkDefinition) -> void:
		answers.append(["second", perk])
	var first: Callable = func(perk: PerkDefinition) -> void:
		answers.append(["first", perk])
		Announcements.pick_perk(cards, 5.0, second)
	Announcements.pick_perk(cards, 5.0, first)
	Announcements.close_perk_pick()
	_check(answers == [["first", null]] and Announcements.is_picking_perk(),
		"closing a pick answers it once, and the pick its answer opens stays open (%s)" % [answers])
	Announcements.close_perk_pick()
	_check(answers == [["first", null], ["second", null]] and not Announcements.is_picking_perk(),
		"which closes in turn (%s)" % [answers])
	Announcements.unregister_display(recorder)
	await _close_main()
