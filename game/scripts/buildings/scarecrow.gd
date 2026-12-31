class_name Scarecrow
extends Building

## Scarecrow
##
## Draws imps off the campfire: a mob that follows lures
## (MobDefinition.follows_lures) and comes within `lure_radius` goes for
## it until it falls. To any other mob it is a building like the rest.

const GROUP: StringName = &"scarecrows"

@export var lure_radius: float = 6.0


func _on_built() -> void:
	super()
	add_to_group(GROUP)


## The nearest finished scarecrow whose lure reaches `point`, or null.
static func luring(tree: SceneTree, point: Vector3) -> Scarecrow:
	var best: Scarecrow = null
	var best_d: float = INF
	for node in tree.get_nodes_in_group(GROUP):
		var scarecrow: Scarecrow = node as Scarecrow
		var d: float = Ground.distance(scarecrow.global_position, point)
		if scarecrow.is_standing() and d <= scarecrow.lure_radius and d < best_d:
			best_d = d
			best = scarecrow
	return best
