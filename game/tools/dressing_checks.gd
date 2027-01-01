extends RefCounted

## dressing_checks.gd
##
## Opens the world as one campsite and holds its dressing (WorldDressing)
## to the rules that keep it out of the way, for validate_project.gd:
##
##   - no colliders but those of the few solid things; the rest makes way
##     for what the player builds, but for trees and posts;
##   - nothing over a hero's knee where they fight, and nothing that hides
##     a mob in a lane;
##   - no bush or flower close to what can be gathered, and no bush as
##     tall as the berry bush;
##   - each grove has the plants one tells it by;
##   - the yard's small things lie beside the props they belong to, off
##     the open floor, and everything in the same place each time.

## The only dressing a hero walks into, by campsite. In Hollow Wood: the
## tent, two woodpiles, the stall, the well and the pond; at the Lakeshore the
## tent and the lake.
const SOLID_DRESSING: Dictionary = {
	&"hollow_wood": [Vector2(-3.4, -2.7), Vector2(3.0, -2.5), Vector2(-12.4, 6.4), Vector2(3.9, -5.7), Vector2(6.8, 3.7), Vector2(12.0, -12.0)],
	&"lakeshore": [Vector2(3.5, -2.8), Vector2(0.0, -9.6)],
}
## Too tall to vanish under a wall: they stay when they are built on.
const STANDS_FAST: PackedStringArray = ["tree_a", "tree_b", "tree_c", "pine_a", "pine_b", "pine_c", "pine_d",
	"dead_tree_a", "dead_tree_b", "dead_tree_c", "lantern_post", "camp_sign"]
## Metres between a bush's or flower's leaves and the middle of what can
## be gathered; the berry bush itself is about that wide.
const RESOURCE_GAP: float = 0.9

var _host: Node = null
var _campsite: CampsiteDefinition = null
var _problems: PackedStringArray = []


## What is wrong with the dressing of `campsite`; empty when sound. The
## world is opened under `host` for as long as it takes.
func problems(host: Node, campsite: CampsiteDefinition) -> PackedStringArray:
	_host = host
	_campsite = campsite
	var world: Node = _open_world()
	var dressing: Node3D = world.get_node("WorldDressing") as Node3D
	var resources: Array[Node] = world.find_children("*", "ResourceNode", true, false)
	var knee: float = _lowest_knee()
	_check_colliders(dressing)
	_check_makes_way(dressing.get_children())
	_check_makes_way(world.get_node("Resources").get_children().filter(func(node: Node) -> bool: return not node is ResourceNode))
	_check_plants(world, resources, knee)
	_check_yard(dressing, resources, knee)
	_check_groves(dressing)
	_check_lanes(dressing, knee)
	world.free()
	return _problems


func _open_world() -> Node:
	var world: CampWorld = (load(CampWorld.SCENE) as PackedScene).instantiate() as CampWorld
	world.set_up(_campsite)
	_host.add_child(world)
	return world


func _fail(problem: String) -> void:
	_problems.append("%s: %s" % [_campsite.id, problem])


func _is_solid(at: Vector2) -> bool:
	return SOLID_DRESSING.get(_campsite.id, []).any(func(spot: Vector2) -> bool: return spot.distance_to(at) < 0.1)


func _check_colliders(dressing: Node3D) -> void:
	for body: Node3D in dressing.find_children("*", "CollisionObject3D", true, false):
		var at: Vector2 = Vector2(body.global_position.x, body.global_position.z)
		if not _is_solid(at):
			_fail("dressing at %.1v has a collider: only those in SOLID_DRESSING may" % at)


## Without a collider a thing can be built on, so it has to join MakesWay.
func _check_makes_way(dressing: Array[Node]) -> void:
	for node in dressing:
		var thing: Node3D = node as Node3D
		if thing == null or thing is CollisionObject3D or MakesWay.of(thing) != null:
			continue
		var at: Vector2 = Vector2(thing.global_position.x, thing.global_position.z)
		var model: String = thing.scene_file_path.get_file().get_basename()
		if _in_play(at) and not _is_solid(at) and not STANDS_FAST.has(model):
			_fail("%s at %.1v can be built on, but does not make way" % [model if model != "" else String(thing.name), at])


func _check_plants(world: Node, resources: Array[Node], knee: float) -> void:
	var berry_bush: Node = world.get_node("Resources").get_children().filter(func(node: Node) -> bool:
		return node.scene_file_path.ends_with("BerryBush.tscn"))[0]
	var berry_model: MeshInstance3D = berry_bush.get_node("Visual").find_children("*", "MeshInstance3D", true, false)[0]
	var berry_height: float = (berry_model.global_transform * berry_model.mesh.get_aabb()).end.y
	var fields: Array[Node] = _host.get_tree().get_nodes_in_group(PlantField.GROUP)
	if fields.is_empty() or resources.is_empty():
		_fail("the world has no plants or nothing to gather, so its dressing was not checked")
	for field: PlantField in fields:
		var shape: AABB = field.multimesh.mesh.get_aabb()
		var reach: float = maxf(maxf(-shape.position.x, shape.end.x), maxf(-shape.position.z, shape.end.z))
		var tall: int = 0
		var close: int = 0
		var towering: int = 0
		for spot in field.spots:
			var at: Vector2 = Vector2(spot.origin.x, spot.origin.z)
			var size: float = spot.basis.get_scale().y
			if (at.length() < CampsiteDefinition.CAMP_RADIUS or _campsite.in_lane(at)) and shape.end.y * size > knee:
				tall += 1
			if resources.any(func(node: Node3D) -> bool:
					return Vector2(node.global_position.x, node.global_position.z).distance_to(at) - reach * size < RESOURCE_GAP):
				close += 1
			if String(field.name).contains("Bushes") and _in_play(at) and shape.end.y * size >= berry_height:
				towering += 1
		if tall > 0:
			_fail("%d %s in the yard or a mob lane stand over a hero's knee (%.2f m)" % [tall, field.name, knee])
		# Grass and ferns are nothing one would walk up to and gather.
		if close > 0 and not field.name in [&"Grass", &"DarkGrass", &"Ferns"]:
			_fail("%d %s crowd what can be gathered" % [close, field.name])
		if towering > 0:
			_fail("%d %s are as tall as the berry bush (%.2f m)" % [towering, field.name, berry_height])


## What one tells each grove by, for each campsite: plant -> the grove it
## belongs to, by its place in CampsiteDefinition.groves, how much of it at
## least grows there, and how many of them there are at least.
const GROVE_PLANTS: Dictionary = {
	&"hollow_wood": {"Ferns": [0, 0.5, 40], "Reeds": [1, 1.0, 15], "LilyPads": [1, 1.0, 5], "Toadstools": [3, 0.7, 12]},
	&"lakeshore": {"Reeds": [0, 0.8, 25], "LilyPads": [0, 1.0, 5]},
}


func _check_groves(dressing: Node) -> void:
	var expected: Dictionary = GROVE_PLANTS.get(_campsite.id, {})
	for kind: String in expected:
		var field: PlantField = dressing.get_node_or_null(kind) as PlantField
		if field == null:
			_fail("groves: there are no %s" % kind)
			continue
		var grove: CampsiteGrove = _campsite.groves[expected[kind][0]]
		var at_home: int = field.spots.filter(func(spot: Transform3D) -> bool:
			return Vector2(spot.origin.x, spot.origin.z).distance_to(grove.centre) < grove.radius + 2.0).size()
		if field.spots.size() < expected[kind][2] or at_home < field.spots.size() * float(expected[kind][1]):
			_fail("groves: %d of the %d %s grow in their own grove" % [at_home, field.spots.size(), kind])


## The camp's own props end here, in metres from the fire; past it a mob
## lane is open ground to where the mobs rise.
const LANE_START: float = 8.0
const LANE_END: float = 16.0
## From a mob to the camera, which looks north and down (CameraFollow).
const TO_CAMERA: Vector3 = Vector3(0.0, 0.669, 0.743)
## An imp's chest.
const CHEST: float = 0.5


## Nothing of the dressing stands over the knee in a mob lane, or outside
## it in a way that hides who comes in.
func _check_lanes(dressing: Node3D, knee: float) -> void:
	var models: Array[Node] = dressing.find_children("*", "MeshInstance3D", true, false)
	var tall: Dictionary = {}  # what stands over the knee: its box -> its triangles
	for model: MeshInstance3D in models:
		var box: AABB = model.global_transform * model.get_aabb()
		if box.end.y <= knee:
			continue
		tall[model] = box
		var at: Vector2 = Vector2(model.global_position.x, model.global_position.z)
		if _campsite.in_lane(at) and at.length() > LANE_START and maxf(absf(at.x), absf(at.y)) < LANE_END + 8.0:
			_fail("lanes: %s at %.1v stands %.2f m tall in a mob lane" % [model.name, at, box.end.y])
	if tall.is_empty():
		_fail("the world has no trees, so what they hide was not checked")
	for lane in _campsite.lanes:
		var out: Vector2 = lane.direction()
		var hidden: PackedStringArray = []
		var along: float = LANE_START
		while along <= LANE_END:
			for side: float in [-1.0, 0.0, 1.0]:
				var at: Vector2 = out * along + out.orthogonal() * side
				var chest: Vector3 = Vector3(at.x, CHEST, at.y)
				for model: MeshInstance3D in tall:
					if (tall[model] as AABB).intersects_ray(chest, TO_CAMERA) != null and _is_hit(model, chest, TO_CAMERA):
						hidden.append("%.1v by %s" % [at, model.name])
			along += 1.0
		if not hidden.is_empty():
			_fail("lanes: a mob would be hidden at %s" % ", ".join(hidden))


func _is_hit(model: MeshInstance3D, from: Vector3, towards: Vector3) -> bool:
	var to_own: Transform3D = model.global_transform.affine_inverse()
	var faces: PackedVector3Array = model.mesh.get_faces()
	for i in range(0, faces.size(), 3):
		if Geometry3D.ray_intersects_triangle(to_own * from, to_own.basis * towards, faces[i], faces[i + 1], faces[i + 2]) != null:
			return true
	return false


## What is lower than this is stepped over: flagstones, pebbles, boards.
const FLAT: float = 0.1
## Metres from a thing in the yard to the prop it belongs to, middle to
## middle.
const BESIDE: float = 1.9


## The small things of the yard (YardThings).
func _check_yard(dressing: Node3D, resources: Array[Node], knee: float) -> void:
	var things: Array[Node] = dressing.find_children("*", "YardThings", true, false)
	if things.is_empty():
		_fail("the camp yard is bare, so its things were not checked")
	var props: Array[Node] = dressing.get_children().filter(func(node: Node) -> bool: return node.scene_file_path != "")
	for kind: YardThings in things:
		var shape: AABB = kind.multimesh.mesh.get_aabb()
		if kind.spots.is_empty() or MakesWay.of(kind) == null:
			_fail("yard: %s lies nowhere, or does not make way for buildings" % kind.name)
		for spot in kind.spots:
			var at: Vector2 = Vector2(spot.origin.x, spot.origin.z)
			var top: float = spot.origin.y + shape.end.y * spot.basis.get_scale().y
			var reach: float = maxf(shape.size.x, shape.size.z) * 0.5 * spot.basis.get_scale().x
			if top > knee:
				_fail("yard: %s at %.1v stands over a hero's knee (%.2f m, not %.2f)" % [kind.name, at, top, knee])
			if at.distance_to(CampsiteDefinition.OPEN_FLOOR) < CampsiteDefinition.OPEN_FLOOR_REACH + reach:
				_fail("yard: %s at %.1v lies on the open floor" % [kind.name, at])
			if top > FLAT and not props.any(func(prop: Node3D) -> bool:
					return Vector2(prop.position.x, prop.position.z).distance_to(at) < BESIDE):
				_fail("yard: %s at %.1v belongs to nothing beside it" % [kind.name, at])
			if resources.any(func(node: Node3D) -> bool:
					return Vector2(node.global_position.x, node.global_position.z).distance_to(at) - reach < RESOURCE_GAP):
				_fail("yard: %s at %.1v crowds what can be gathered" % [kind.name, at])
	var again: Node = _open_world()
	if _small_things(again) != _small_things(dressing):
		_fail("the yard's things or the plants stand elsewhere the second time the world is built")
	again.free()


func _small_things(world: Node) -> Dictionary:
	var plan: Dictionary = {}
	for kind: YardThings in world.find_children("*", "YardThings", true, false):
		plan[kind.name] = kind.spots
	for kind: PlantField in world.find_children("*", "PlantField", true, false):
		plan[kind.name] = kind.spots
	return plan


## Inside the forest wall, where the player can walk.
func _in_play(at: Vector2) -> bool:
	return maxf(absf(at.x), absf(at.y)) < 18.0


## Metres from the ground to the knee of the smallest hero.
func _lowest_knee() -> float:
	var lowest: float = INF
	for hero in HeroRoster.all():
		var model: Node3D = hero.model_scene.instantiate() as Node3D
		_host.add_child(model)
		var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var knee: Transform3D = skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone("lowerleg.l"))
		lowest = minf(lowest, knee.origin.y * hero.model_scale)
		model.free()
	return lowest
