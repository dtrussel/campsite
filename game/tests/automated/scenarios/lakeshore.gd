extends "res://tests/automated/smoke_scenario.gd"

## Runs at the Lakeshore: one played to its win, with a Continue after its
## first night, and one lost.


func run() -> void:
	await _run_win_scenario()
	await _run_loss_scenario()


func _run_win_scenario() -> void:
	print("smoke: --- lakeshore scenario ---")
	Profile.delete()
	await _start_fresh_run(_run_of(RunConfig.for_lakeshore()))
	_check(_site_in_play() == &"lakeshore", "the camp is at the Lakeshore (%s)" % _site_in_play())
	_check(MoonLantern.find(get_tree()) == null, "no Moon Lantern stands there")
	await _gather_in_each_corner()
	await _survive_night(1)
	_check(GameManager.is_playing(), "the run goes on after night 1")
	await get_tree().process_frame  # the autosave runs deferred
	var clay: int = ResourceManager.get_count(&"clay")

	# Quit to the title, and Continue.
	await _close_main()
	RunSession.forget_last_run()
	_check((await _title_buttons()).has("continue"), "the title offers Continue")
	await _continue_from(SaveManager.load_save())
	_check(_site_in_play() == &"lakeshore" and TimeManager.day_number == 2, "Continue goes on at the Lakeshore, on day 2")
	_check(clay > 0 and ResourceManager.get_count(&"clay") == clay, "with the clay gathered on day 1 (%d)" % clay)
	await _survive_night(2)
	_check(GameManager.is_playing(), "the run goes on after night 2")
	await _survive_night(3)
	_check(GameManager.run_state == GameManager.RunState.WON, "night 3 wins it")
	await get_tree().process_frame
	_check((_main.get_node("EndScreen").get("_root") as Control).is_visible_in_tree(), "the end screen shows")
	_check(not SaveManager.has_save(), "a won run leaves no save")
	_check(not bool(Profile.has_beaten_chapter(1)) and GameManager.run_end.unlocked.is_empty(), "no chapter is won, and nothing opens")
	_check(RunSession.config.again().campsite().id == &"lakeshore", "Again is at the Lakeshore")


func _run_loss_scenario() -> void:
	await _start_fresh_run(_run_of(RunConfig.for_lakeshore()))
	_campfire().take_damage(10000)
	await get_tree().process_frame
	_check(GameManager.run_state == GameManager.RunState.LOST, "a Lakeshore run is lost with its campfire")
	_check(String(_main.get_node("EndScreen").call("story_text")).begins_with("The dark came in"), "and the defeat says why")
	_check(not SaveManager.has_save(), "a lost run leaves no save")


## The campsite the open camp is.
func _site_in_play() -> StringName:
	return (_campfire().get_parent() as CampWorld).campsite.id


## Leo walks to something in each corner and brings it back into the stash.
func _gather_in_each_corner() -> void:
	var leo: Hero = Party.player_hero()
	await _paths_ready()
	for corner: Array in [["north-west", &"clay", Vector2(-1, -1)], ["north-east", &"stone", Vector2(1, -1)],
			["south-east", &"scrap", Vector2(1, 1)], ["south-west", &"wood", Vector2(-1, 1)]]:
		var node: ResourceNode = _in_corner(corner[1], corner[2])
		_check(node != null, "there is %s in the %s" % [corner[1], corner[0]])
		if node == null:
			continue
		var before: int = ResourceManager.get_count(corner[1])
		leo.command_gather(node)
		_check(await _wait_until(func() -> bool: return ResourceManager.get_count(corner[1]) > before, 25.0),
			"Leo walks there and gathers it")
	leo.stop_commands()


func _in_corner(item: StringName, corner: Vector2) -> ResourceNode:
	for node: ResourceNode in _main.find_children("*", "ResourceNode", true, false):
		if node.definition.id == item and node.global_position.x * corner.x > 0.0 and node.global_position.z * corner.y > 0.0:
			return node
	return null


func _paths_ready() -> void:
	var map: RID = get_viewport().find_world_3d().navigation_map
	_check(await _wait_until(func() -> bool:
		return NavigationServer3D.map_get_iteration_id(map) > 0 and not NavigationServer3D.map_get_path(map, Vector3(3, 0, 3), Vector3(9, 0, 5), true).is_empty(),
		10.0), "the paths are there")


## Plays on to the next dawn: whatever comes by night falls as it has risen.
func _survive_night(night: int) -> void:
	await _skip_to_night()
	_check(TimeManager.is_night() and TimeManager.day_number == night, "night %d falls" % night)
	var campsite: CampsiteDefinition = (_campfire().get_parent() as CampWorld).campsite
	var seen: Array = [0, 0, 0]  # mobs, those risen in the north, in the water
	var spawner: MobSpawner = get_tree().get_first_node_in_group("mob_spawner") as MobSpawner
	spawner.mob_spawned.connect(func(mob: Node3D, _definition: MobDefinition) -> void:
		seen[0] += 1
		seen[1] += int(mob.global_position.z < -4.0)
		seen[2] += int(campsite.in_water(_flat(mob.global_position))))
	while TimeManager.is_night() and TimeManager.is_running:
		await _wait(0.5)
		for mob in _mobs():
			mob.call("take_damage", 999, Party.player_hero())
	_check(int(GameManager.stats[&"nights_survived"]) == night, "night %d is survived" % night)
	_check(seen[0] > 0 and seen[1] == 0 and seen[2] == 0, "its %d mobs rose in the lanes, none of them in the north" % seen[0])
