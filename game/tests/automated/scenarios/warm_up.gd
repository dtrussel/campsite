extends "res://tests/automated/smoke_scenario.gd"

## The loading screen and its warm-up: opens the real camp through it,
## for a new run and for Continue. Everything the run needs is loaded by
## the time it lifts, and showing it leaves no trace in the run.


func run() -> void:
	print("smoke: --- warm-up scenario ---")
	var runner: Node = get_tree().current_scene

	var chapter_1: RunConfig = _config()
	_check(not WarmUp.scene_paths(chapter_1).has("res://scenes/mobs/MoonEater.tscn"), "Chapter 1 does not load the Moon-Eater")
	await _load_camp(func() -> void: RunSession.start(chapter_1))
	_check_ready(chapter_1)
	var save: Dictionary = RunSession.snapshot()
	await _leave_camp()

	await _load_camp(func() -> void: RunSession.continue_from(save))
	_check(TimeManager.day_number == int(save["day"]) + 1, "Continue goes on the morning after")
	_check_ready(RunSession.config)
	await _leave_camp()

	var chapter_2: RunConfig = _run_of(RunConfig.for_chapter(2))
	_check(WarmUp.scene_paths(chapter_2).has("res://scenes/mobs/MoonEater.tscn"), "Chapter 2 does")
	await _load_camp(func() -> void: RunSession.start(chapter_2))
	_check_ready(chapter_2)
	await _leave_camp()

	var lakeshore: RunConfig = _run_of(RunConfig.for_lakeshore())
	await _load_camp(func() -> void: RunSession.start(lakeshore))
	_check_ready(lakeshore)
	_check((get_tree().get_first_node_in_group("base_core").get_parent() as CampWorld).campsite.id == &"lakeshore", "a Lakeshore run opens at the Lakeshore")
	await _leave_camp()
	get_tree().current_scene = runner


## Opens the gameplay scene as the game does. The loading screen frees
## the current scene, so an empty one stands in for the smoke run.
func _load_camp(start: Callable) -> void:
	await _close_main()
	var stand_in: Node = Node.new()
	get_tree().root.add_child(stand_in)
	get_tree().current_scene = stand_in
	start.call()
	var screen: LoadingScreen = get_tree().root.find_children("*", "LoadingScreen", false, false)[0] as LoadingScreen
	while not screen.is_warming_up():
		await get_tree().process_frame
	_press_enter()
	var overlay: Node = get_tree().get_first_node_in_group("controls_overlay")
	_check(overlay.is_open(), "Enter does not start the run under the loading screen")
	while is_instance_valid(screen):
		await get_tree().process_frame


func _check_ready(run: RunConfig) -> void:
	for mob in WarmUp.mobs_of(run):
		_check(mob.is_loaded(), "%s is loaded before the camp shows" % mob.display_name)
	for building in BuildManager.get_all_definitions():
		_check(building.is_loaded(), "%s is loaded" % building.display_name)
	_check(get_tree().paused and get_tree().get_first_node_in_group("controls_overlay").is_open(), "the run waits under the controls overlay")
	_check(get_tree().get_nodes_in_group("mobs").is_empty(), "no mob of the warm-up stays")
	_check(get_tree().get_nodes_in_group(PushMark.GROUP).is_empty(), "nor a push mark")
	_check(get_tree().get_nodes_in_group(Building.BUILDINGS_GROUP).is_empty(), "nor a building")
	_check(not TimeManager.hold_night, "and the night is not held for a boss")


func _leave_camp() -> void:
	get_tree().paused = false
	var camp: Node = get_tree().current_scene
	get_tree().current_scene = null
	camp.queue_free()
	while is_instance_valid(camp):
		await get_tree().process_frame


func _press_enter() -> void:
	for pressed in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = KEY_ENTER
		event.physical_keycode = KEY_ENTER
		event.pressed = pressed
		Input.parse_input_event(event)
	Input.flush_buffered_events()
