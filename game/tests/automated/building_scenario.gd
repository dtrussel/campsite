extends "res://tests/automated/smoke_scenario.gd"

## What the scenarios about finished buildings and their card share: the
## camp held still, buildings put up at once, the card and the mouse.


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


## The card's button captioned `action`, or null.
func _action_button(action: String) -> Button:
	for node in _card().find_children("*", "Button", true, false):
		if (node as Button).text.strip_edges() == action.to_upper() and not node.is_queued_for_deletion():
			return node as Button
	return null


func _press_action(action: String) -> void:
	await get_tree().process_frame  # laid out
	await _click_screen(_action_button(action).get_global_rect().get_center(), MOUSE_BUTTON_LEFT)


func _screen_point(building: Building) -> Vector2:
	var middle: Vector3 = building.global_position + Vector3.UP * building.definition.footprint_size.y * 0.5
	return get_viewport().get_camera_3d().unproject_position(middle)


func _click(building: Building, button: MouseButton) -> void:
	await _camera_settles()
	await _click_screen(_screen_point(building), button)


func _click_at(ground: Vector3, button: MouseButton) -> void:
	await _camera_settles()
	await _click_screen(get_viewport().get_camera_3d().unproject_position(ground), button)


## Moves the ghost over `ground`.
func _aim(ground: Vector3) -> void:
	await _camera_settles()
	_move_mouse(get_viewport().get_camera_3d().unproject_position(ground))
	for i in 2:
		await get_tree().physics_frame
		await get_tree().process_frame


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
