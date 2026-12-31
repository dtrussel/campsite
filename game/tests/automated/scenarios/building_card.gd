extends "res://tests/automated/smoke_scenario.gd"

## The building card: a left click on a finished building opens it, a
## right click still repairs and crafts, and Dismantle takes the building
## down by day for half of what was paid, also after Continue.

const NEAR: Vector3 = Vector3(4.0, 0, 4.0)
const AWAY: Vector3 = Vector3(-4.0, 0, 4.5)


func run() -> void:
	await _run_card_scenario()
	await _run_clicks_scenario()
	await _run_dismantle_scenario()


func _run_card_scenario() -> void:
	print("smoke: --- building card: opening and closing ---")
	await _start_fresh_run()
	var player: Hero = _hold_heroes()
	var fence: Building = await _built(&"wooden_fence", NEAR, {&"wood": 5})
	_check(await _wait_until(func() -> bool: return _look_under_mouse(fence) != null, 2.0),
		"a finished building lights up under the mouse: it can be clicked")
	var intact_look: Variant = _look_under_mouse(fence)
	fence.take_damage(20)
	_check(await _wait_until(func() -> bool: return not _look_under_mouse(fence) in [null, intact_look], 2.0),
		"and looks different while it is damaged")

	await _click(fence, MOUSE_BUTTON_LEFT)
	_check(_card().is_open() and _label_on_screen(_card(), "Wooden Fence"), "a left click opens its card, with its name")
	_check(_card_hp() == [30, 50], "and its HP (%s)" % [_card_hp()])
	_check(not get_tree().paused and not player.call("has_command"), "the game runs on, and no repair starts")
	_check(_on_screen(), "the card is whole on the screen")
	fence.take_damage(5)
	await get_tree().process_frame
	_check(_card_hp() == [25, 50], "the card's HP follows")
	player.global_position += Vector3(-14, 0, -12)
	await _camera_settles()
	_check(_card().is_open() and _on_screen(), "it stays on the screen when the hero walks off")
	player.global_position = Vector3(0, 0, 5)
	await _camera_settles()

	await _press_esc()
	_check(not _card().is_open() and not get_tree().paused, "Esc closes the card, not opening the pause menu")
	await _press_esc()
	_check(get_tree().paused, "the next Esc opens the pause menu")
	await _press_esc()
	_check(not get_tree().paused, "and the one after closes it")

	await _click(fence, MOUSE_BUTTON_LEFT)
	await _click_at(AWAY, MOUSE_BUTTON_LEFT)
	_check(not _card().is_open(), "a click elsewhere closes it")
	var trap: Building = await _built(&"snap_trap", AWAY, null)
	await _click(fence, MOUSE_BUTTON_LEFT)
	await _click(trap, MOUSE_BUTTON_LEFT)
	_check(_card().building == trap, "a click on another building opens that one's")
	trap.take_damage(9999)
	_check(await _wait_until(func() -> bool: return not _card().is_open(), 2.0), "it closes when the building is gone")


func _run_clicks_scenario() -> void:
	print("smoke: --- building card: the other clicks ---")
	await _start_fresh_run()
	var player: Hero = _hold_heroes()
	ResourceManager.add(&"wood", 10)
	var fence: Building = await _built(&"wooden_fence", NEAR, null)
	fence.take_damage(24)
	player.set_physics_process(true)
	await _click(fence, MOUSE_BUTTON_RIGHT)
	_check(not _card().is_open() and await _wait_until(func() -> bool: return not Repair.needs_repair(fence), 15.0),
		"a right click repairs a damaged building")
	player.call("stop_commands")
	player.global_position = Vector3(0, 0, 5)
	player.velocity = Vector3.ZERO

	var panel: Node = get_tree().get_first_node_in_group("crafting_panel")
	var table: Building = await _built(&"crafting_table", AWAY, null)
	await _click(table, MOUSE_BUTTON_LEFT)
	_check(_card().building == table and not player.call("has_command"), "a left click on a Crafting Table opens its card")
	await _click(table, MOUSE_BUTTON_RIGHT)
	_check(await _wait_until(func() -> bool: return panel.is_open(), 15.0), "a right click walks over and opens crafting")
	panel.close()
	player.call("stop_commands")
	player.global_position = Vector3(0, 0, 5)
	player.velocity = Vector3.ZERO

	for button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var site: Building = BuildManager.place_blueprint(BuildManager.get_definition(&"storage_crate"),
			Transform3D(Basis(), Vector3(3.0, 0, 7.5)))
		player.set_physics_process(false)
		player.call("stop_commands")
		await get_tree().physics_frame
		await _click(site, button)
		_check(not _card().is_open() and player.get("command_target") == site,
			"a %s click on a blueprint sends the hero to it" % ("left" if button == MOUSE_BUTTON_LEFT else "right"))
		site.queue_free()
		await get_tree().process_frame


func _run_dismantle_scenario() -> void:
	print("smoke: --- building card: dismantle ---")
	await _start_fresh_run()
	_hold_heroes()
	var fence: Building = await _built(&"wooden_fence", NEAR, {&"wood": 5, &"stone": 3})
	var crate: Building = await _built(&"storage_crate", AWAY, null)
	var old_fence: Building = await _built(&"wooden_fence", Vector3(-1.0, 0, 7.0), null)
	fence.take_damage(30)
	await _paths_avoid([NEAR])
	_check(ResourceManager.get_cap(&"wood") == 40, "a crate raises the stash cap")

	await _click(fence, MOUSE_BUTTON_LEFT)
	_check(_shows_items(["2", "1"]), "the card shows what comes back: half of what was paid, rounded down")
	_check(_action_button() != null and not _action_button().disabled, "Dismantle is on by day")
	TimeManager.skip_phase()
	await get_tree().process_frame
	_check(not _action_button().disabled, "and at sunset")
	TimeManager.skip_phase()
	await get_tree().process_frame
	_check(_action_button().disabled and _label_on_screen(_card(), "By day only"), "at night it is off, and says why")
	await _press_action()
	_check(is_instance_valid(fence) and fence.is_standing() and ResourceManager.get_count(&"wood") == 0,
		"and a click on it does nothing")

	await _continue_from(SaveManager.parse(SaveManager.serialize(RunSession.snapshot())))
	_hold_heroes()
	fence = _building_at(NEAR)
	crate = _building_at(AWAY)
	old_fence = _building_at(Vector3(-1.0, 0, 7.0))
	_check(fence != null and fence.is_built() and fence.paid_cost() == {&"wood": 5, &"stone": 3}
		and not old_fence.has_paid_cost(), "Continue keeps what was paid for a finished building")
	if fence == null or crate == null or old_fence == null:
		return
	await _paths_avoid([NEAR])
	await _click(fence, MOUSE_BUTTON_LEFT)
	await _press_action()
	_check(ResourceManager.get_count(&"wood") == 2 and ResourceManager.get_count(&"stone") == 1,
		"dismantled after Continue, a damaged fence gives back half of what was paid")
	_check(not is_instance_valid(fence) or not fence.is_standing(), "and is gone")
	_check(await _wait_until(func() -> bool: return not _card().is_open(), 2.0), "with its card")
	var map: RID = get_viewport().find_world_3d().navigation_map
	_check(await _wait_until(func() -> bool:
		return Ground.distance(NavigationServer3D.map_get_closest_point(map, NEAR), NEAR) < 0.3, 10.0),
		"paths lead through where it stood")

	await _click(old_fence, MOUSE_BUTTON_LEFT)
	await _press_action()
	_check(ResourceManager.get_count(&"wood") == 3, "one whose price is unknown gives back half of its definition's cost")
	await _click(crate, MOUSE_BUTTON_LEFT)
	await _press_action()
	_check(await _wait_until(func() -> bool: return ResourceManager.get_cap(&"wood") == 20, 2.0),
		"a dismantled crate lowers the stash cap")
	await get_tree().process_frame
	_check(get_tree().get_nodes_in_group(MakesWay.GROUP).all(func(part: MakesWay) -> bool:
		return Array(part.get("_covers")).max() == 0), "and the dressing under all three is back")


## The heroes stand still, the player's by the fire.
func _hold_heroes() -> Hero:
	for hero in Party.heroes():
		hero.set_physics_process(false)
	Party.companion().global_position = Vector3(-14, 0, -14)
	var player: Hero = Party.player_hero()
	player.global_position = Vector3(0, 0, 5)
	return player


func _built(id: StringName, where: Vector3, paid: Variant) -> Building:
	var building: Building = BuildManager.place_blueprint(BuildManager.get_definition(id), Transform3D(Basis(), where), paid)
	building.complete_construction()
	await get_tree().physics_frame
	await get_tree().physics_frame
	return building


func _building_at(where: Vector3) -> Building:
	for node in get_tree().get_nodes_in_group(Building.BUILDINGS_GROUP):
		if (node as Building).global_position.distance_to(where) < 0.1:
			return node as Building
	return null


func _card() -> BuildingCard:
	return _main.find_child("BuildingCard", true, false) as BuildingCard


func _card_panel() -> Control:
	return _card().get_child(0) as Control


func _on_screen() -> bool:
	return _card_panel().is_visible_in_tree() \
		and get_viewport().get_visible_rect().encloses(_card_panel().get_global_rect())


## [HP, max HP] of the card's bar.
func _card_hp() -> Array:
	for node in _card().find_children("*", "Control", true, false):
		if node is HudWidgets.StatBar:
			return [int(node.value), int(node.max_value)]
	return []


func _shows_items(counts: Array) -> bool:
	return counts.all(func(count: String) -> bool: return _label_on_screen(_card(), count))


## The card's Dismantle button.
func _action_button() -> Button:
	for node in _card().find_children("*", "Button", true, false):
		if (node as Button).text.strip_edges() == "DISMANTLE" and not node.is_queued_for_deletion():
			return node as Button
	return null


func _press_action() -> void:
	await get_tree().process_frame  # laid out
	await _click_screen(_action_button().get_global_rect().get_center(), MOUSE_BUTTON_LEFT)


## Keeps the mouse on `building` while the camera moves, and returns the
## colour of the rim it has now, or null.
func _look_under_mouse(building: Building) -> Variant:
	_move_mouse(_screen_point(building))
	for node in building.find_children("*", "MeshInstance3D", true, false):
		var rim: ShaderMaterial = (node as MeshInstance3D).material_overlay as ShaderMaterial
		if rim != null and rim.shader == PointerCommands.RIM_SHADER:
			return rim.get_shader_parameter("rim_color")
	return null


func _screen_point(building: Building) -> Vector2:
	var middle: Vector3 = building.global_position + Vector3.UP * building.definition.footprint_size.y * 0.5
	return get_viewport().get_camera_3d().unproject_position(middle)


func _click(building: Building, button: MouseButton) -> void:
	await _camera_settles()
	await _click_screen(_screen_point(building), button)


func _click_at(ground: Vector3, button: MouseButton) -> void:
	await _camera_settles()
	await _click_screen(get_viewport().get_camera_3d().unproject_position(ground), button)


func _click_screen(point: Vector2, button: MouseButton) -> void:
	_move_mouse(point)
	for pressed in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = get_viewport().get_final_transform() * point
		event.global_position = event.position
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await get_tree().process_frame


func _move_mouse(point: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = get_viewport().get_final_transform() * point
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	Input.flush_buffered_events()


func _press_esc() -> void:
	for pressed in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.physical_keycode = KEY_ESCAPE
		key.pressed = pressed
		Input.parse_input_event(key)
	Input.flush_buffered_events()
	await get_tree().process_frame
