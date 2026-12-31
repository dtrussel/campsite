extends "res://tests/automated/smoke_scenario.gd"

## Which lamps light the ground (GroundGlow): the campfire whatever else
## burns, and every lantern the player adds near the camp.


func run() -> void:
	print("smoke: --- lamps on the ground scenario ---")
	await _start_fresh_run()
	var fire: OmniLight3D = _light_of(_campfire())
	_check(GroundGlow.lamps().has(fire), "the campfire lights the ground")
	var ring: Array[OmniLight3D] = _lanterns(12, 5.0)
	await get_tree().process_frame
	var lamps: Array[OmniLight3D] = GroundGlow.lamps()
	_check(ring.all(func(lamp: OmniLight3D) -> bool: return lamps.has(lamp)), "and so do twelve Glow Lanterns round it")
	_check(lamps.has(fire), "and still the campfire")
	_check(_lit_directly().is_empty(), "no lamp takes one of the ground's few places for lights")
	_lanterns(GroundGlow.MOST_LAMPS, 8.0)
	await get_tree().process_frame
	_check(GroundGlow.lamps().size() == GroundGlow.MOST_LAMPS and GroundGlow.lamps()[0] == fire,
		"more lamps than it can show: the campfire comes first")
	ring[0].visible = false
	await get_tree().process_frame
	_check(not GroundGlow.lamps().has(ring[0]), "a lamp that is out lights nothing")
	await _check_repaints(ring[1])
	await _close_main()
	_check(not GroundGlow.lamps().has(null), "a camp that is gone leaves no lamp behind")


## Its picture is painted again only when a lamp has changed; on Low it is
## coarser and follows them every other frame.
func _check_repaints(lamp: OmniLight3D) -> void:
	_main.process_mode = Node.PROCESS_MODE_DISABLED  # no flicker, nobody moves
	_check(await _paintings(20, func(_i: int) -> void: pass) == 0, "nothing changes: it is not painted again")
	var dim: Callable = func(i: int) -> void: lamp.light_energy = 1.0 + 0.01 * i
	_check(await _paintings(20, dim) == 20, "one lamp dims: it follows every frame")
	var fine: int = _picture_width()
	GraphicsQuality.show_level(GraphicsQuality.Level.LOW)
	_check(_picture_width() < fine, "Low has a smaller picture (%d pixels wide, not %d)" % [_picture_width(), fine])
	await get_tree().process_frame
	_check(await _paintings(20, dim) == 10, "and follows every other frame")
	GraphicsQuality.show_level(GraphicsQuality.DEFAULT)
	_check(_picture_width() == fine, "back on Medium it is as fine as before")
	_main.process_mode = Node.PROCESS_MODE_INHERIT


## How often it is painted while `change` is called before each of `frames`.
func _paintings(frames: int, change: Callable) -> int:
	await get_tree().process_frame
	var before: int = GroundGlow.paintings()
	for i in frames:
		change.call(i)
		await get_tree().process_frame
	return GroundGlow.paintings() - before


func _picture_width() -> int:
	var ground: MeshInstance3D = get_tree().get_first_node_in_group("ground").get_node("GroundMesh") as MeshInstance3D
	return ((ground.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter("ground_glow") as Texture2D).get_width()


func _lanterns(count: int, away: float) -> Array[OmniLight3D]:
	var lights: Array[OmniLight3D] = []
	for i in count:
		var spot: Vector2 = Vector2.from_angle(TAU * i / count) * away
		lights.append(_light_of(_spawn_building(&"glow_lantern", Vector3(spot.x, 0.0, spot.y))))
	return lights


func _light_of(root: Node) -> OmniLight3D:
	return root.find_children("*", "OmniLight3D", true, false)[0] as OmniLight3D


## The lamps Godot itself would shine on the ground: it goes by the bounds.
func _lit_directly() -> Array[Node]:
	var ground: MeshInstance3D = get_tree().get_first_node_in_group("ground").get_node("GroundMesh") as MeshInstance3D
	var bounds: AABB = ground.global_transform * ground.custom_aabb
	return get_tree().root.find_children("*", "OmniLight3D", true, false).filter(
		func(lamp: OmniLight3D) -> bool: return (lamp.global_transform * lamp.get_aabb()).intersects(bounds))
