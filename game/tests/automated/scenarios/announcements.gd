extends "res://tests/automated/smoke_scenario.gd"

## Announcements: the run's events become announcements handed to the
## registered display, a test recorder here and the HUD in the camp.


func run() -> void:
	await _check_time_of_day_banners()
	await _check_hud_draws_what_it_is_handed()
	await _check_first_sightings()
	await _check_imp_after_night()
	await _check_imp_dropped_when_run_ends()
	await _check_first_sighting_met_only_once_shown()
	await _check_hooks_once_after_reentering()


## A day passing through sunset, night and dawn hands the recorder the
## sunset, night, dawn and day banners, in order, with today's texts.
func _check_time_of_day_banners() -> void:
	print("smoke: --- announcements scenario ---")
	await _start_fresh_run()
	var recorder: AnnouncementRecorder = AnnouncementRecorder.new()
	Announcements.register_display(recorder)
	for i in 4:
		TimeManager.skip_phase()
		await get_tree().process_frame
	var expected: Array[String] = ["Back to the fire!", "Night 1!", "Good morning!", "Day 2"]
	_check(recorder.banner_texts() == expected,
		"a day's sunset, night, dawn and next day are announced in order (%s)" % [recorder.banner_texts()])
	Announcements.unregister_display(recorder)
	TimeManager.skip_phase()
	await get_tree().process_frame
	_check(recorder.banner_texts().size() == 4, "an unregistered display is handed nothing more")
	await _close_main()


## The real HUD, as the camp's display, draws what it is handed: a
## banner on the ribbon, a story card down the left and a toast on the
## right under the tray, clear of the other two. The toast then fades
## and frees itself.
func _check_hud_draws_what_it_is_handed() -> void:
	await _start_fresh_run()
	var hud: Node = _hud()
	_check(hud != null, "the camp opens with a HUD")
	if hud == null:
		await _close_main()
		return
	var beat: StoryBeat = StoryLibrary.first(&"dawn", 1, 1)
	hud.call(&"show_banner", "Night 9!", Announcements.COLOR_NIGHT, "What a night")
	hud.call(&"show_story", beat, "", Callable())
	hud.call(&"show_toast", "Badge earned: Night Owl!", "", UiKit.COLOR_GOLD_LIGHT)
	# Polled: a fixed wait can end in a long frame before the fade-in steps.
	_check(await _wait_until(func() -> bool: return _label_on_screen(hud, "NIGHT 9!") and _label_on_screen(hud, "What a night"), 2.0),
		"the HUD shows the banner it is handed, with its subtitle")
	var card: StoryCard = _story_card_shown()
	_check(card != null and hud.is_ancestor_of(card) and card.lines() == beat.lines_for(RunSession.config.hero_id),
		"the HUD shows the story card it is handed")
	var toasts: Array[HudToast] = _toasts_shown()
	_check(toasts.size() == 1 and toasts[0].text() == "Badge earned: Night Owl!" and hud.is_ancestor_of(toasts[0]),
		"the HUD shows the toast it is handed")
	if card != null and toasts.size() == 1:
		await get_tree().process_frame
		var toast_rect: Rect2 = toasts[0].get_global_rect()
		var banner_rect: Rect2 = _label_shown(hud, "NIGHT 9!").get_parent().get_global_rect()
		_check(not toast_rect.intersects(banner_rect) and not toast_rect.intersects(card.get_global_rect())
			and toast_rect.end.x <= 1280.0 and toast_rect.position.y > 60.0,
			"the toast sits on the right under the tray, clear of the banner and story card (%s)" % toast_rect)
	# The toast fades by itself, in real time.
	await get_tree().create_timer(HudToast.POP_SECONDS + HudToast.SECONDS + HudToast.FADE_SECONDS + 0.3, true, false, true).timeout
	_check(_toasts_shown().is_empty() and hud.find_children("*", "HudToast", true, false).is_empty(), "the toast fades and frees itself")
	await _close_main()


# --- Mob arrivals and the boss bar ---

const _BEAST: MobDefinition = preload("res://resources/mobs/bramble_beast.tres")
const _GREMLIN: MobDefinition = preload("res://resources/mobs/mushroom_gremlin.tres")
const _IMP: MobDefinition = preload("res://resources/mobs/shadow_imp.tres")


## A mob kind's first arrival in a run is introduced with its
## description; the next one of that kind only warns.
func _check_first_sightings() -> void:
	await _start_fresh_run()
	var recorder: AnnouncementRecorder = _record()
	_summon(_BEAST)
	_check(_last_banner(recorder) == {"text": "Bramble Beast!", "subtitle": _BEAST.description}
		and _BEAST.description != "", "the first Bramble Beast of a run says what it is")
	_summon(_BEAST)
	_check(_last_banner(recorder) == {"text": "Bramble Beast!", "subtitle": ""}, "the next one only warns")
	_check(_last_banner_color(recorder) == Color(0.6, 0.9, 0.35), "a building-breaker is warned in green")
	var thief: Node3D = _summon(_GREMLIN)
	_check(_last_banner(recorder) == {"text": "Mushroom Gremlin!", "subtitle": _GREMLIN.description}
		and _last_banner_color(recorder) == Color(0.85, 0.55, 1.0), "a thief is warned in purple, and says what it is")
	thief.stole.emit(thief, &"wood", 2)
	_check(_last_banner(recorder) == {"text": "Thief! -2 Wood", "subtitle": ""}, "its theft says what it took")
	thief.escaped.emit(thief, &"wood", 2)
	_check(_last_banner(recorder) == {"text": "It got away with 2 Wood!", "subtitle": ""}, "and its escape what it got away with")
	Announcements.unregister_display(recorder)

	# Continue: the kinds met stay met.
	var data: Dictionary = SaveManager.parse(SaveManager.serialize(RunSession.snapshot()))
	await _continue_from(data)
	recorder = _record()
	_summon(_BEAST)
	_summon(_GREMLIN)
	_check(_banners(recorder) == [{"text": "Bramble Beast!", "subtitle": ""}, {"text": "Mushroom Gremlin!", "subtitle": ""}],
		"after a Continue, the kinds met earlier in the run are not introduced again (%s)" % [_banners(recorder)])
	Announcements.unregister_display(recorder)

	# A save from before the kinds met were saved loads as none met.
	data.erase("met_mobs")
	await _continue_from(data)
	recorder = _record()
	_summon(_BEAST)
	_check(_last_banner(recorder) == {"text": "Bramble Beast!", "subtitle": _BEAST.description},
		"an old save loads as none met: the beast is introduced again")
	Announcements.unregister_display(recorder)

	# A new run meets every kind again.
	await _start_fresh_run()
	recorder = _record()
	_summon(_BEAST)
	_check(_last_banner(recorder) == {"text": "Bramble Beast!", "subtitle": _BEAST.description},
		"a new run introduces the beast again")
	Announcements.unregister_display(recorder)
	await _close_main()


## An imp's introduction is held, so the "Night" banner that comes just
## before it is read first.
func _check_imp_after_night() -> void:
	await _start_fresh_run()
	var recorder: AnnouncementRecorder = _record()
	var spawner: MobSpawner = get_tree().get_first_node_in_group("mob_spawner") as MobSpawner
	var on_arrival: Array = []  # the banners handed when the first imp came
	spawner.mob_spawned.connect(func(_mob: Node3D, definition: MobDefinition) -> void:
		if definition == _IMP and on_arrival.is_empty():
			on_arrival.append(recorder.banner_texts()))
	_skip_to_night()
	_check(await _wait_until(func() -> bool: return not on_arrival.is_empty(), 12.0), "night 1: an imp comes")
	_check(not (on_arrival[0] as Array).has("Shadow Imp!") if not on_arrival.is_empty() else false,
		"its introduction is held when it arrives")
	_check(await _wait_until(func() -> bool: return recorder.banner_texts().has("Shadow Imp!"), 5.0),
		"then the imp is introduced")
	var texts: Array[String] = recorder.banner_texts()
	_check(texts.find("Night 1!") >= 0 and texts.find("Night 1!") < texts.find("Shadow Imp!")
		and _last_banner(recorder) == {"text": "Shadow Imp!", "subtitle": _IMP.description},
		"after the \"Night\" banner, saying what it is (%s)" % [texts])
	Announcements.unregister_display(recorder)
	await _close_main()


## An imp's held introduction is dropped once the run has ended.
func _check_imp_dropped_when_run_ends() -> void:
	await _start_fresh_run()
	var recorder: AnnouncementRecorder = _record()
	_summon(_IMP)
	_campfire().take_damage(999999)
	_check(not GameManager.is_playing(), "the campfire goes out: the run is over")
	get_tree().paused = false  # as leaving the end screen does
	await _wait(3.5)
	_check(not recorder.banner_texts().has("Shadow Imp!"),
		"the imp it met just before is not introduced over the end (%s)" % [recorder.banner_texts()])
	Announcements.unregister_display(recorder)
	await _close_main()


## A kind counts as met only once its introduction reaches a display:
## not when no display is registered, nor when a newer banner replaces
## it while a perk pick is open.
func _check_first_sighting_met_only_once_shown() -> void:
	await _start_fresh_run(_config(5.0))
	Announcements.unregister_display(_hud())
	_summon(_BEAST)
	var recorder: AnnouncementRecorder = _record()
	_summon(_BEAST)
	_check(_last_banner(recorder) == {"text": "Bramble Beast!", "subtitle": _BEAST.description},
		"a beast that came with no display is introduced when the next one is shown (%s)" % [_banners(recorder)])
	recorder.hold_perk_picks = true
	var player: Hero = Party.player_hero()
	ProgressionManager.award_xp(player, ProgressionManager.get_xp_to_next_level(player), &"test")
	_summon(_GREMLIN)
	TimeManager.skip_phase()
	await get_tree().process_frame
	recorder.answer_perk_pick(0)
	_check(_last_banner(recorder) == {"text": "Back to the fire!", "subtitle": ""},
		"the sunset raised during the pick replaced the thief's introduction (%s)" % [_banners(recorder)])
	_summon(_GREMLIN)
	_check(_last_banner(recorder) == {"text": "Mushroom Gremlin!", "subtitle": _GREMLIN.description},
		"so the next thief is introduced (%s)" % [_banners(recorder)])
	Announcements.unregister_display(recorder)
	await _close_main()


## A camp node that leaves the tree and comes back is announced once,
## not once per time it entered.
func _check_hooks_once_after_reentering() -> void:
	await _start_fresh_run()
	var recorder: AnnouncementRecorder = _record()
	var lantern: MoonLantern = MoonLantern.find(get_tree())
	var parent: Node = lantern.get_parent()
	parent.remove_child(lantern)
	parent.add_child(lantern)
	ResourceManager.add(&"glow_shards", lantern.shards_to_next())
	lantern.deliver(Party.player_hero())
	var glows: Array[String] = recorder.banner_texts().filter(func(text: String) -> bool:
		return text == "The lantern glows brighter!")
	_check(glows.size() == 1, "a lantern that re-entered the tree is announced once (%s)" % [recorder.banner_texts()])
	Announcements.unregister_display(recorder)
	await _close_main()


## A recorder registered as the display, in the camp's HUD's place.
func _record() -> AnnouncementRecorder:
	var recorder: AnnouncementRecorder = AnnouncementRecorder.new()
	Announcements.register_display(recorder)
	return recorder


## One `definition` through the camp's spawner, as a wave or a summon
## brings it.
func _summon(definition: MobDefinition) -> Node3D:
	var spawner: MobSpawner = get_tree().get_first_node_in_group("mob_spawner") as MobSpawner
	var before: Array = get_tree().get_nodes_in_group("mobs")
	spawner.summon(definition, 1)
	for node in get_tree().get_nodes_in_group("mobs"):
		if not before.has(node):
			return node as Node3D
	return null


## The text and subtitle of the last banner `recorder` was handed.
func _last_banner(recorder: AnnouncementRecorder) -> Dictionary:
	for i in range(recorder.handed.size() - 1, -1, -1):
		var entry: Dictionary = recorder.handed[i]
		if entry["kind"] == &"banner":
			return {"text": entry["text"], "subtitle": entry["subtitle"]}
	return {}


## The text and subtitle of every banner `recorder` was handed, in order.
func _banners(recorder: AnnouncementRecorder) -> Array:
	var out: Array = []
	for entry in recorder.handed:
		if entry["kind"] == &"banner":
			out.append({"text": entry["text"], "subtitle": entry["subtitle"]})
	return out


func _last_banner_color(recorder: AnnouncementRecorder) -> Color:
	for i in range(recorder.handed.size() - 1, -1, -1):
		if recorder.handed[i]["kind"] == &"banner":
			return recorder.handed[i]["color"]
	return Color.BLACK
