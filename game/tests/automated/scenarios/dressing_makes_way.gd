extends "res://tests/automated/smoke_scenario.gd"

## Dressing under what the player builds is hidden while that stands, and
## back when it is gone (MakesWay, Footprint), the same after Continue.

## A corner of the meadow that nothing else is built on.
const MEADOW: Vector3 = Vector3(-6.4, 0.0, -9.0)
## The camp's barrel: a small thing with no collider, so one can build on it.
const BARREL: Vector3 = Vector3(-5.8, 0.0, 0.5)
const TURN: float = 0.6
## The kids' cart, one of the yard's small things, with room round it.
const CART: Vector3 = Vector3(-4.0, 0.0, 1.55)


func run() -> void:
	await _run_staged_scenario()
	await _run_camp_scenario()


## Four plants and a pebble put down where it is known what covers them:
## a fence is 1.6 m long and 0.3 m deep.
func _run_staged_scenario() -> void:
	print("smoke: --- dressing makes way: staged ---")
	await _start_fresh_run()
	_hold_heroes()
	var along: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TURN)
	var across: Vector3 = Vector3.BACK.rotated(Vector3.UP, TURN)
	var field: PlantField = _plants([MEADOW, MEADOW + along * 0.7, MEADOW + across * 0.7, MEADOW + along * 6.0])
	var pebble: MeshInstance3D = _pebble(MEADOW - along * 0.7)
	await _settle()
	_check(_hidden(field) == [] and pebble.visible, "with nothing built, everything shows")

	var fence: Building = _place(&"wooden_fence", MEADOW)
	await _settle()
	_check(fence.is_blueprint() and _hidden(field) == [0, 1] and not pebble.visible,
		"a turned fence hides what is under its length from the blueprint on, not what is beside it")
	fence.complete_construction()
	await _settle()
	_check(_hidden(field) == [0, 1] and not pebble.visible, "the same once it is built")

	fence.global_position = MEADOW + along * 6.0
	await _settle()
	_check(_hidden(field) == [3] and pebble.visible, "moved away, it hides what is under its new place and brings back the rest")
	fence.global_position = MEADOW

	var wall: Building = _place(&"reinforced_wall", MEADOW + along * 0.6)
	await _settle()
	fence.take_damage(9999)
	await _settle()
	_check(_hidden(field) == [0, 1] and pebble.visible, "what two covered stays hidden until both are gone")
	BuildManager.remove_blueprint(wall)
	await _settle()
	_check(_hidden(field) == [], "and is back once the second is taken down")

	var late: Building = _place(&"snap_trap", MEADOW + along * 6.0)
	var late_pebble: MeshInstance3D = _pebble(MEADOW + along * 6.0)
	await _settle()
	_check(not late_pebble.visible, "what is put under a building that stands already is hidden too")
	late.queue_free()

	var post: Building = _place(&"watch_post", MEADOW - along * 0.7)
	await _settle()
	_check(_hidden(field) == [0, 2], "a watch post hides what is under its platform")
	post.global_position = MEADOW + along * 1.9
	await _settle()
	_check(_hidden(field) == [1], "and under its ladder")
	post.queue_free()

	var torch: Torch = Torch.SCENE.instantiate() as Torch
	get_tree().current_scene.add_child(torch)
	torch.global_position = MEADOW
	await _settle()
	_check(_hidden(field) == [0], "a planted torch hides what it stands on")
	torch.snuff()
	_check(await _wait_until(func() -> bool: return _hidden(field) == [], 5.0), "and gives it back when it is gone")


## The camp's own dressing, through save and Continue.
func _run_camp_scenario() -> void:
	print("smoke: --- dressing makes way: the camp ---")
	await _start_fresh_run()
	_hold_heroes()
	await _settle()
	var fields: Array[Node] = get_tree().get_nodes_in_group(PlantField.GROUP)
	_check(fields.size() >= 3 and fields.all(func(field: PlantField) -> bool: return MakesWay.of(field) != null),
		"every kind of plant takes part by itself")
	_check(_all_hidden() == {}, "a fresh camp hides nothing")
	_check(get_tree().get_nodes_in_group(MakesWay.GROUP).all(func(part: MakesWay) -> bool:
		return part.get_parent().find_children("*", "CollisionObject3D", true, false).is_empty()),
		"what makes way has no collider: it never stands in a building's way")
	_check(_is_free(&"wooden_fence", BARREL), "the barrel's spot can be built on")

	await _check_bush_shadows()

	var grass: PlantField = get_tree().current_scene.find_child("Grass", true, false) as PlantField
	var tuft: Vector3 = Vector3.INF
	for spot in grass.spots:
		if spot.origin.distance_to(MEADOW) < tuft.distance_to(MEADOW):
			tuft = spot.origin
	var table: Building = _place(&"crafting_table", tuft)
	table.complete_construction()
	_place(&"wooden_fence", BARREL)
	_check(_is_free(&"storage_crate", CART), "the spot of the cart in the yard can be built on")
	_place(&"storage_crate", CART)
	await _settle()
	var before: Dictionary = _all_hidden()
	_check(before.get("Grass", []).has(tuft) and before.get("Models", []).has(BARREL),
		"grass under a table and the barrel under a fence's blueprint are gone")
	_check(before.get("Cart", []).has(CART) and not before.has("Blanket"),
		"so is the cart under a crate's, and what lies elsewhere in the yard stays")

	await _continue_from(SaveManager.parse(SaveManager.serialize(RunSession.snapshot())))
	_hold_heroes()
	await _settle()
	_check(_all_hidden() == before, "the same are gone after Continue")
	for node in get_tree().get_nodes_in_group(Building.BUILDINGS_GROUP):
		(node as Building).take_damage(9999)
	await _settle()
	_check(_all_hidden() == {}, "and all are back when what covered them is destroyed")


## A bush is two plants, its leaves and what casts its shadow: from a
## building right on it to one well beside it they go and come together.
func _check_bush_shadows() -> void:
	var bushes: PlantField = get_tree().current_scene.find_child("Bushes", true, false) as PlantField
	var bush: Vector3 = bushes.spots[0].origin
	var trap: Building = _place(&"snap_trap", bush)
	var together: bool = true
	var seen: Dictionary = {}
	for step in 16:
		trap.global_position = bush + Vector3.RIGHT * step * 0.1
		await _settle()
		var hidden: Dictionary = _all_hidden()
		seen[hidden.get("Bushes", []).has(bush)] = true
		together = together and hidden.get("Bushes", []).has(bush) == hidden.get("BushShadows", []).has(bush)
	_check(together and seen.size() == 2, "a bush and its shadow go and come together")
	trap.queue_free()
	await _settle()


## Nobody builds, fights or walks into the scene.
func _hold_heroes() -> void:
	for hero in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("companions"):
		hero.set_physics_process(false)


func _place(id: StringName, where: Vector3) -> Building:
	return BuildManager.place_blueprint(BuildManager.get_definition(id), Transform3D(Basis(Vector3.UP, TURN), where))


func _settle() -> void:
	for i in 3:
		await get_tree().process_frame


## Plants 10 cm wide.
func _plants(at: Array[Vector3]) -> PlantField:
	var mesh: PlantMesh = PlantMesh.new()
	for corner in [Vector3(-0.05, 0.0, 0.0), Vector3(0.05, 0.0, 0.0), Vector3(0.0, 0.2, 0.05)]:
		mesh.vertex(corner, Vector3.UP, Color.WHITE)
	var spots: Array[Transform3D] = []
	var colours: Array[Color] = []
	for spot in at:
		spots.append(Transform3D(Basis.IDENTITY, spot))
		colours.append(Color.WHITE)
	var field: PlantField = PlantField.new(Campsites.hollow_wood(), "Staged", mesh.commit(), spots, colours, 0.0, 0.0)
	get_tree().current_scene.add_child(field)
	return field


func _pebble(at: Vector3) -> MeshInstance3D:
	var pebble: MeshInstance3D = MeshInstance3D.new()
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.05
	ball.height = 0.1
	pebble.mesh = ball
	pebble.position = at
	MakesWay.join(pebble)
	get_tree().current_scene.add_child(pebble)
	return pebble


## Which of the plants or yard things of `field` are hidden.
func _hidden(field: MultiMeshInstance3D) -> Array:
	return range(field.spots.size()).filter(func(i: int) -> bool: return MakesWay.of(field).is_hidden(i))


## Where all that is hidden in the camp stood: by kind of plant or yard
## thing, and the single models together.
func _all_hidden() -> Dictionary:
	var out: Dictionary = {}
	for part: MakesWay in get_tree().get_nodes_in_group(MakesWay.GROUP):
		var node: Node3D = part.get_parent() as Node3D
		var spots: Array = []
		if node is MultiMeshInstance3D and "spots" in node:
			for i in _hidden(node):
				spots.append(node.spots[i].origin)
		elif not node.visible:
			spots.append(node.position)
		if not spots.is_empty():
			var kind: String = String(node.name) if "spots" in node else "Models"
			out[kind] = out.get(kind, []) + spots
	return out


## Whether build mode would take a building there: it asks for the same
## layers (BuildGhost.blockers).
func _is_free(id: StringName, where: Vector3) -> bool:
	var size: Vector3 = BuildManager.get_definition(id).footprint_size
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	query.shape = box
	query.transform = Transform3D(Basis(Vector3.UP, TURN), where + Vector3(0.0, size.y * 0.5, 0.0))
	query.collision_mask = BuildGhost.BLOCKING_LAYERS
	return get_viewport().find_world_3d().direct_space_state.intersect_shape(query).all(func(hit: Dictionary) -> bool:
		return (hit["collider"] as Node).is_in_group(BuildManager.GROUND_GROUP))
