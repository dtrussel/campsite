extends "res://tests/automated/smoke_scenario.gd"

## Where the grass grows (GrassField): over the meadows and along the
## dirt, never in the way of the yard, the pond or what can be gathered.


func run() -> void:
	print("smoke: --- grass scenario ---")
	await _start_fresh_run()
	var spots: Array[Vector2] = []
	for field: PlantField in get_tree().get_nodes_in_group(PlantField.GROUP):
		if not field.is_in_group(GraphicsQuality.GRASS):
			continue
		for spot in field.spots:
			spots.append(Vector2(spot.origin.x, spot.origin.z))
	_check(spots.size() > 1500, "the meadows are full of it (%d clumps)" % spots.size())
	_check(spots.all(func(p: Vector2) -> bool: return WorldLayout.dirt_edge(p) > -0.05), "none on the yard, a path or the road")
	_check(spots.all(func(p: Vector2) -> bool: return not WorldLayout.in_pond(p, 0.3)), "none in the pond")
	var gathered: Array[Node] = get_tree().root.find_children("*", "ResourceNode", true, false)
	_check(gathered.all(func(node: Node3D) -> bool:
		return spots.all(func(p: Vector2) -> bool: return p.distance_to(_flat(node.global_position)) > 0.7)),
		"none over what can be gathered")
	for place: Array in [["yard", Vector2(-5.0, 1.0)], ["road", Vector2(-0.5, 14.0)], ["pond path", Vector2(7.5, -5.9)]]:
		_check(spots.any(func(p: Vector2) -> bool: return WorldLayout.dirt_edge(p) < 0.3 and p.distance_to(place[1]) < 2.0),
			"it leans over the edge of the %s" % place[0])
