extends "res://tests/automated/smoke_scenario.gd"

## Announcements: the run's events become announcements handed to the
## registered display, a test recorder here and the HUD in the camp.


func run() -> void:
	await _check_time_of_day_banners()
	await _check_hud_draws_a_banner()
	await _check_first_sightings()
	await _check_imp_after_night()
	await _check_imp_dropped_when_run_ends()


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


## The real HUD, as the camp's display, draws a banner it is handed.
func _check_hud_draws_a_banner() -> void:
	await _start_fresh_run()
	var hud: Node = get_tree().get_first_node_in_group("hud")
	_check(hud != null, "the camp opens with a HUD")
	TimeManager.skip_phase()
	var shown: bool = await _wait_until(func() -> bool: return _shown_label(hud, "BACK TO THE FIRE!"), 2.0)
	_check(shown, "the HUD shows the sunset banner Announcements hands it")
	await _close_main()


## Whether `hud` holds a label reading `text` that is visible on screen.
func _shown_label(hud: Node, text: String) -> bool:
	if hud == null:
		return false
	for node in hud.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label.text != text or not label.is_visible_in_tree():
			continue
		var alpha: float = 1.0
		var item: Node = label
		while item is CanvasItem:
			alpha *= (item as CanvasItem).modulate.a * (item as CanvasItem).self_modulate.a
			item = item.get_parent()
		if alpha > 0.5:
			return true
	return false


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
	_check(await _wait_until(func() -> bool: return not on_arrival.is_empty(), 8.0), "night 1: an imp comes")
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
