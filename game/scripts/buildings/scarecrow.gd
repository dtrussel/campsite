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


func draws_mob_at(point: Vector3) -> bool:
	return Ground.distance(global_position, point) <= lure_radius


## The nearest finished scarecrow whose lure reaches `point`, or null.
static func luring(tree: SceneTree, point: Vector3) -> Scarecrow:
	return nearest_drawing(tree, GROUP, point) as Scarecrow
