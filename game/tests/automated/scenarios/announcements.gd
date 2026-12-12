extends "res://tests/automated/smoke_scenario.gd"

## Announcements: the run's events become announcements handed to the
## registered display, a test recorder here and the HUD in the camp.


func run() -> void:
	await _check_time_of_day_banners()
	await _check_hud_draws_a_banner()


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
