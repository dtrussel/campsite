extends Node

## What every smoke scenario script (scenarios/*.gd) extends: the camp
## the scenarios play in, the waits, and the ok/FAIL reporting.
## smoke_run.gd plays the scenario scripts.
##
## A scenario script defines `run()`, which plays its checks in order.
## Each script starts from a clean slate (no camp, save or profile, Leo
## with Nela, a 3-night story run), so no script depends on another.

const MAIN_SCENE: PackedScene = preload("res://scenes/main/Main.tscn")
## The test display registered in the HUD's place.
const AnnouncementRecorder = preload("res://tests/automated/announcement_recorder.gd")
const SPEED: float = 4.0
const TEST_SAVE_PATH: String = "user://smoke_save.json"
const TEST_PROFILE_PATH: String = "user://smoke_profile.json"

## Shared by every scenario: the camp now open, and the checks failed.
static var _main: Node = null
static var _failures: int = 0


## The smoke run's config: a 3-night Chapter 1 run of Leo with Nela,
## with the smoke settings (_run_of).
func _config(auto_pick_seconds: float = 0.0, perk_seed: int = 1, loot_seed: int = 1) -> RunConfig:
	return _run_of(RunConfig.for_chapter(1), auto_pick_seconds, perk_seed, loot_seed)


## `run` (a config of any shape) with the smoke settings: a fixed perk
## deal, loot sequence and sides for the pushes (the same every run), no
## day chest and no omens unless a check asks for them, and level-ups that
## take the first card at once unless `auto_pick_seconds` > 0.
func _run_of(run: RunConfig, auto_pick_seconds: float = 0.0, perk_seed: int = 1, loot_seed: int = 1) -> RunConfig:
	run.perk_auto_pick_seconds = auto_pick_seconds
	run.perk_seed = perk_seed
	run.loot_seed = loot_seed
	run.wave_seed = 1
	run.day_chest_day = 0
	run.omen_override = RunConfig.NO_OMEN
	return run


## _config() with `hero` played (and their default companion).
func _party(hero: StringName, auto_pick_seconds: float = 0.0) -> RunConfig:
	var config: RunConfig = _config(auto_pick_seconds)
	config.set_party(hero)
	return config


## A new run through the run session, from `config` (_config() when
## null: Chapter 1 with Leo and Nela, the smoke seeds, no picker).
func _start_fresh_run(config: RunConfig = null) -> void:
	await _close_main()
	RunSession.start(config if config != null else _config(), false)
	await _open_main()


## Continues `data` through the run session, as Continue on the title
## screen does: the run config comes from the save, the seeds and the
## auto-pick time from `config` (_config() when null).
func _continue_from(data: Dictionary, config: RunConfig = null) -> void:
	await _close_main()
	_check(RunSession.continue_from(data, config if config != null else _config(), false),
		"the run session takes the save to continue")
	await _open_main()


## Continues the camp from its own save with `xp` for the hero in `role`,
## so its level-ups are replayed from the save. The save is made as if
## from before perk cards, so Continue deals no card that is owed.
func _continue_with_xp(role: StringName, xp: int, config: RunConfig = null) -> void:
	var data: Dictionary = RunSession.snapshot()
	(data[Party.SAVE_KEYS[role]] as Dictionary)["xp"] = xp
	for key in Party.SAVE_KEYS.values():
		(data[key] as Dictionary).erase("perks")
	await _continue_from(SaveManager.parse(SaveManager.serialize(data)), config)


func _close_main() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if _main != null:
		# Wait until the old camp is really gone: resuming from a physics-
		# frame timer, one process frame can still run before it is freed.
		var old: Node = _main
		old.queue_free()
		while is_instance_valid(old):
			await get_tree().process_frame
		_main = null


func _open_main() -> void:
	_main = MAIN_SCENE.instantiate()
	get_tree().current_scene.add_child(_main)
	await get_tree().process_frame
	await get_tree().process_frame
	# The controls overlay pauses the game at run start; dismiss it.
	var overlay: Node = get_tree().get_first_node_in_group("controls_overlay")
	_check(overlay != null and overlay.is_open(), "controls overlay shown at run start")
	_check(get_tree().paused, "game paused while overlay open")
	overlay.close()
	_check(not get_tree().paused, "game unpaused after closing overlay")
	# Scenarios stage mobs next to the hero; only _check_auto_attack
	# lets the hero fight them on its own.
	for player in get_tree().get_nodes_in_group("player"):
		player.set("auto_attack", false)
	Engine.time_scale = SPEED


func _find_resource_node(item_id: StringName) -> ResourceNode:
	for node in get_tree().current_scene.find_children("*", "ResourceNode", true, false):
		var resource_node: ResourceNode = node as ResourceNode
		if resource_node.definition != null and resource_node.definition.id == item_id and resource_node.is_gatherable:
			return resource_node
	return null


func _campfire() -> BaseCore:
	return get_tree().get_first_node_in_group("base_core") as BaseCore


## Raises the camp to `rank`, as its recipes would.
func _raise_rank(rank: int) -> void:
	while _campfire().rank < rank:
		_campfire().raise_rank()


func _spawn_mob(definition: MobDefinition, position: Vector3) -> Mob:
	var mob: Mob = definition.get_scene().instantiate() as Mob
	get_tree().current_scene.add_child(mob)
	mob.global_position = position
	return mob


## Every mob on the field.
func _mobs() -> Array[Node]:
	return get_tree().get_nodes_in_group("mobs")


## A mob (the definition at `path`) that stands still.
func _still_mob(path: String, position: Vector3) -> Mob:
	var mob: Mob = _spawn_mob(load(path) as MobDefinition, position)
	mob.set_physics_process(false)
	return mob


func _spawn_building(id: StringName, position: Vector3) -> Building:
	var building: Building = BuildManager.get_definition(id).get_scene().instantiate() as Building
	get_tree().current_scene.add_child(building)
	building.global_position = position
	return building


## The world height of the build line on `building`'s ghost: solid below,
## see-through above. -INF when it has no ghost.
func _build_line(building: Building) -> float:
	var ghost: Node = building.get_node_or_null(^"Ghost")
	if ghost == null:
		return -INF
	var mesh: MeshInstance3D = ghost.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	return float((mesh.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter("clip_y"))


func _recipe(id: StringName) -> CraftingRecipe:
	for recipe in CraftingManager.get_recipes():
		if recipe.id == id:
			return recipe
	return null


func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


## Opens the title screen and returns its captioned buttons, as
## {lower-case caption: tooltip}. The screen is gone again by the time
## this returns.
func _title_buttons() -> Dictionary:
	var game_camera: Camera3D = get_viewport().get_camera_3d()
	var title: Control = (load("res://scenes/ui/TitleScreen.tscn") as PackedScene).instantiate()
	add_child(title)
	await get_tree().process_frame
	var found: Dictionary = {}
	for node in title.find_children("*", "Button", true, false):
		var caption: String = (node as Button).text.strip_edges().to_lower()
		if caption != "":
			found[caption] = (node as Button).tooltip_text
	title.free()
	if game_camera != null and is_instance_valid(game_camera):
		game_camera.make_current()
	return found


## Skips day, sunset and night phases until night `night` has dawned.
func _skip_to_dawn(night: int) -> void:
	while GameManager.is_playing() and int(GameManager.stats[&"nights_survived"]) < night:
		TimeManager.skip_phase()
		await get_tree().process_frame


## Skips the clock on to the next night; stops if the clock has stopped
## (the run ended), so a check fails instead of the test hanging.
func _skip_to_night() -> void:
	for i in 4:
		if TimeManager.is_night() or not TimeManager.is_running:
			return
		TimeManager.skip_phase()


## Removes the staged mobs without a kill, so no XP (and no level-up
## card) comes of it.
func _clear_staged_mobs() -> void:
	for node in get_tree().get_nodes_in_group("mobs"):
		node.remove_from_group("mobs")
		node.queue_free()
	await get_tree().process_frame


## Plants a torch with the hero's Q action and returns it.
func _plant_torch(player: Node3D) -> Node3D:
	var before: Array[Node] = get_tree().get_nodes_in_group("torches")
	player.call("try_place_torch")
	for node in get_tree().get_nodes_in_group("torches"):
		if not before.has(node):
			player.global_position += Vector3(0, 0, 2.0)
			return node as Node3D
	return null


func _bark_line(text: String, trigger: StringName, speaker: StringName) -> bool:
	for line in BarkLibrary.lines_for(trigger, speaker, RunSession.config.hero_id):
		if String((line as Dictionary).get("text", "")) == text:
			return true
	return false


## Waits `game_seconds` of game time, counted by the same frame deltas
## the game runs on. A real-time wait (`game_seconds / SPEED` of wall
## clock) ends early on a slow machine, where fewer frames fit in it;
## this one also stretches with the perk picker's slow-down.
func _wait(game_seconds: float) -> void:
	await get_tree().create_timer(game_seconds, true, false, false).timeout


## Waits frame by frame until `condition` holds, for at most
## `game_seconds` of game time; returns whether it held. For an event a
## tween or a physics tick brings (a pebble landing, a glow fading): a
## fixed _wait just past it can end in the same long frame, before the
## tween steps (timers run first), and a longer one can outlast what
## the event leaves behind (a 1.5 s glow).
func _wait_until(condition: Callable, game_seconds: float) -> bool:
	var timer: SceneTreeTimer = get_tree().create_timer(game_seconds, true, false, false)
	while not condition.call():
		if timer.time_left <= 0.0:
			return false
		await get_tree().process_frame
	return true


## Waits until the camera has caught up with where the hero was put.
func _camera_settles() -> void:
	# Its place, not whether it moved since the last look: two looks can
	# fall in one frame.
	var rig: Node3D = get_viewport().get_camera_3d().get_parent() as Node3D
	_check(await _wait_until(func() -> bool:
		return rig.global_position.distance_to(Party.player_hero().global_position + rig.get("offset")) < 0.01, 5.0),
		"the camera settles on the hero")


## Moves the pointer to `point` in the viewport.
func _move_mouse(point: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = get_viewport().get_final_transform() * point
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	Input.flush_buffered_events()


## Waits until the heroes' paths go round what was built at each of
## `spots`: the navigation mesh is baked again a moment after.
func _paths_avoid(spots: Array[Vector3]) -> void:
	var map: RID = get_viewport().find_world_3d().navigation_map
	_check(await _wait_until(func() -> bool:
		return NavigationServer3D.map_get_iteration_id(map) > 0 and spots.all(func(spot: Vector3) -> bool:
			return Ground.distance(NavigationServer3D.map_get_closest_point(map, spot), spot) > 0.3), 10.0),
		"the paths take in what was built")


## Whether `root` holds a label reading `text` that is on screen: in the
## tree, visible, and drawn at more than half opacity.
func _label_on_screen(root: Node, text: String) -> bool:
	return _label_shown(root, text) != null


## The label under `root` reading `text` that is on screen, or null.
func _label_shown(root: Node, text: String) -> Label:
	if root == null:
		return null
	for node in root.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label.text != text or not label.is_visible_in_tree():
			continue
		var alpha: float = 1.0
		var item: Node = label
		while item is CanvasItem:
			alpha *= (item as CanvasItem).modulate.a * (item as CanvasItem).self_modulate.a
			item = item.get_parent()
		if alpha > 0.5:
			return label
	return null


func _check(condition: bool, label: String) -> void:
	if condition:
		print("smoke: ok   - " + label)
	else:
		_fail(label)


func _fail(label: String) -> void:
	_failures += 1
	printerr("smoke: FAIL - " + label)


## The story card on screen in the camp, or null: the one the HUD draws,
## found in the scene, not through the HUD.
func _story_card_shown() -> StoryCard:
	return StoryCard.find_open(_main) if _main != null else null


## The camp's HUD (the display Announcements hands things to), or null.
func _hud() -> Node:
	return _main.get_node_or_null("HUD") if _main != null else null


## The toasts on screen in the camp, oldest first (not the ones fading
## out), found in the scene, not through the HUD.
func _toasts_shown() -> Array[HudToast]:
	var out: Array[HudToast] = []
	if _main == null:
		return out
	for node in _main.find_children("*", "HudToast", true, false):
		if not (node as HudToast).is_closing():
			out.append(node as HudToast)
	return out


## The HUD's ability slot bound to `key` ("Space", "E", "Q", "R", ...),
## found among the HUD's controls, or null.
func _slot_for_key(key: String) -> HudWidgets.AbilitySlot:
	var hud: Node = _hud()
	if hud == null:
		return null
	for node in hud.find_children("*", "Control", true, false):
		if node is HudWidgets.AbilitySlot and (node as HudWidgets.AbilitySlot).key_text == key:
			return node as HudWidgets.AbilitySlot
	return null


## Whether a bar of the HUD shows the campfire's health.
func _strip_shows(fire: BaseCore) -> bool:
	return _hud().find_children("*", "Control", true, false).any(func(node: Node) -> bool:
		return node is HudWidgets.StatBar and node.is_visible_in_tree() \
			and node.value == fire.current_hp and node.max_value == fire.max_hp)


## Presses and lets go of the Space key, as a player does.
func _press_space() -> void:
	for pressed in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = KEY_SPACE
		key.physical_keycode = KEY_SPACE
		key.pressed = pressed
		Input.parse_input_event(key)


## Presses and lets go of the input action `action`.
func _press(action: StringName) -> void:
	for pressed in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		await _send(event)


## Presses and lets go of a key.
func _press_key(code: Key) -> void:
	for pressed in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = pressed
		await _send(key)


## The event, and time for it to show on the screen.
func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	for i in 2:
		await get_tree().process_frame


## The dressing something stands on.
func _dressing_hidden() -> Array[Node]:
	return get_tree().get_nodes_in_group(MakesWay.GROUP).filter(func(part: MakesWay) -> bool:
		return Array(part.get("_covers")).max() > 0)
