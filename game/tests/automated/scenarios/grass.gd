extends "res://tests/automated/smoke_scenario.gd"

## Where the grass grows (GrassField): over the meadows and along the
## dirt, never in the way of the yard, the pond or what can be gathered.
## On the dirt itself only a few tufts stand, at the feet of the camp's props.

const FEW: int = 12
const AT_ITS_FEET: float = 1.6  # metres from a prop's middle; the tent is the widest
## Where the heroes fight, south of the fire.
const OPEN_FLOOR: Vector2 = Vector2(0.4, 3.6)
const OPEN_FLOOR_REACH: float = 1.8


func run() -> void:
	print("smoke: --- grass scenario ---")
	await _start_fresh_run()
	var spots: Array[Vector2] = []
	for field: PlantField in get_tree().get_nodes_in_group(PlantField.GROUP):
		if not String(field.name).ends_with("Grass"):
			continue
		for spot in field.spots:
			spots.append(Vector2(spot.origin.x, spot.origin.z))
	_check(spots.size() > 1500, "the meadows are full of it (%d clumps)" % spots.size())
	var on_dirt: Array[Vector2] = spots.filter(func(p: Vector2) -> bool: return WorldLayout.dirt_edge(p) <= -0.05)
	var props: Array[Node] = get_tree().root.find_child("WorldDressing", true, false).get_children().filter(func(node: Node) -> bool:
		return node is Node3D and not node is MultiMeshInstance3D)
	props.append(MoonLantern.find(get_tree()))
	_check(on_dirt.size() <= FEW, "hardly any on the yard, a path or the road (%d clumps)" % on_dirt.size())
	_check(on_dirt.all(func(p: Vector2) -> bool:
		return props.any(func(prop: Node3D) -> bool: return p.distance_to(_flat(prop.global_position)) < AT_ITS_FEET)),
		"and those at the feet of the camp's props")
	_check(on_dirt.all(func(p: Vector2) -> bool: return p.distance_to(OPEN_FLOOR) > OPEN_FLOOR_REACH and WorldLayout.path_distance(p) > 0.0),
		"never on the open floor, a path or the road")
	_check(spots.all(func(p: Vector2) -> bool: return not WorldLayout.in_pond(p, 0.3)), "none in the pond")
	var gathered: Array[Node] = get_tree().root.find_children("*", "ResourceNode", true, false)
	_check(gathered.all(func(node: Node3D) -> bool:
		return spots.all(func(p: Vector2) -> bool: return p.distance_to(_flat(node.global_position)) > 0.7)),
		"none over what can be gathered")
	for place: Array in [["yard", Vector2(-5.0, 1.0)], ["road", Vector2(-0.5, 14.0)], ["pond path", Vector2(7.5, -5.9)]]:
		_check(spots.any(func(p: Vector2) -> bool: return WorldLayout.dirt_edge(p) < 0.3 and p.distance_to(place[1]) < 2.0),
			"it leans over the edge of the %s" % place[0])
