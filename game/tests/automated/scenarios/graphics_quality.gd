extends "res://tests/automated/smoke_scenario.gd"

## The graphics quality: Medium until the player picks, kept for the
## device, at once in the camp and behind the title, with its own blur.


func run() -> void:
	print("smoke: --- graphics quality scenario ---")
	_forget_settings()
	GraphicsQuality.show_level(GraphicsQuality.DEFAULT)
	_check(GraphicsQuality.level == GraphicsQuality.Level.MEDIUM, "it starts on Medium")
	_check(PostFx.blur_level() == PostFx.Blur.OFF, "without blur")
	PostFx.set_blur_level(PostFx.Blur.STRONG)
	_check(PostFx.blur_level() == PostFx.Blur.STRONG, "but a blur the player picked is kept")

	await _start_fresh_run()
	var sun: DirectionalLight3D = _main.find_child("SunLight", true, false) as DirectionalLight3D
	var env: Environment = (_main.find_child("WorldEnvironment", true, false) as WorldEnvironment).environment
	var grass: MultiMesh = (get_tree().get_first_node_in_group(GraphicsQuality.GRASS) as MultiMeshInstance3D).multimesh
	_check(sun.directional_shadow_max_distance == 26.0 and not _far_forest_casts(), "Medium: nearer shadows, none from the far forest")

	GraphicsQuality.suggest_low()
	_check(_suggestions() == 1 and GraphicsQuality.level == GraphicsQuality.Level.MEDIUM, "a slow game suggests Low and changes nothing")
	GraphicsQuality.suggest_low()
	_check(_suggestions() == 1, "only once")
	_forget_settings()

	_pick("Quality", "Low")
	GraphicsQuality.suggest_low()
	_check(_suggestions() == 1, "and never on Low")
	_check(env.glow_enabled == false and sun.directional_shadow_max_distance == 1.0, "Low, from the pause menu: no glow, no sun shadows")
	_check(grass.visible_instance_count == roundi(grass.instance_count * 0.5), "half the grass")
	_check(not _outlined("Tent") and _outlined("Player"), "no outline on the tent, but still on the hero")
	_check(PostFx.blur_level() == PostFx.Blur.OFF and _picked("Blur") == "Off", "picking it turns the blur off, and the menu shows that")
	_pick("Blur", "Soft")
	_check(PostFx.blur_level() == PostFx.Blur.SOFT, "the blur can be changed after")

	_pick("Quality", "High")
	_check(env.glow_enabled and sun.directional_shadow_max_distance == 36.0 and _far_forest_casts(), "High: glow and all the shadows")
	_check(grass.visible_instance_count == grass.instance_count and _outlined("Tent"), "all the grass and the tent's outline")

	var file: ConfigFile = ConfigFile.new()
	file.load(GraphicsQuality.SETTINGS_PATH)
	_check(int(file.get_value("video", "quality")) == GraphicsQuality.Level.HIGH, "the pick is saved for the device")
	await _close_main()

	GraphicsQuality.set_level(GraphicsQuality.Level.LOW)
	var title: Node = (load("res://scenes/ui/TitleScreen.tscn") as PackedScene).instantiate()
	add_child(title)
	await get_tree().process_frame
	var world: Array[Node] = title.find_children("*", "WorldEnvironment", true, false)
	_check(world.size() == 1 and not (world[0] as WorldEnvironment).environment.glow_enabled, "the title follows it")
	title.queue_free()
	await get_tree().process_frame
	_forget_settings()
	GraphicsQuality.show_level(GraphicsQuality.DEFAULT)


func _forget_settings() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.load(GraphicsQuality.SETTINGS_PATH)
	if file.has_section("video"):
		file.erase_section("video")
	file.save(GraphicsQuality.SETTINGS_PATH)


func _suggestions() -> int:
	var count: int = 0
	for toast in _main.find_children("*", "HudToast", true, false):
		count += int((toast as HudToast).text().contains("Quality to Low"))
	return count


func _far_forest_casts() -> bool:
	var casting: int = 0
	var all: int = 0
	for model in get_tree().get_nodes_in_group(GraphicsQuality.FAR_FOREST):
		for mesh in model.find_children("*", "GeometryInstance3D", true, false):
			all += 1
			casting += int((mesh as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	return casting > 0 and casting == all


func _outlined(what: String) -> bool:
	var root: Node = get_tree().get_first_node_in_group("tent" if what == "Tent" else "player")
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface in mesh.get_surface_override_material_count():
			var material: Material = mesh.get_surface_override_material(surface)
			if material != null and material.next_pass != null:
				return true
	return false


## The pause menu row captioned `caption`.
func _row(caption: String) -> Node:
	for node in get_tree().get_first_node_in_group("pause_menu").find_children("*", "Label", true, false):
		if (node as Label).text == caption.to_upper():
			return node.get_parent()
	return null


func _pick(caption: String, choice: String) -> void:
	for child in _row(caption).get_children():
		if child is Button and (child as Button).text == choice:
			(child as Button).button_pressed = true
			(child as Button).pressed.emit()


func _picked(caption: String) -> String:
	for child in _row(caption).get_children():
		if child is Button and (child as Button).button_pressed:
			return (child as Button).text
	return ""
