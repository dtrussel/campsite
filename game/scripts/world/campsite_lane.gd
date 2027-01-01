class_name CampsiteLane
extends Resource

## CampsiteLane
##
## A mob lane of a campsite (CampsiteDefinition): an open corridor from
## the forest to the campfire, along one of the axes.

## The side it comes from, by its point of the compass.
@export var side: StringName = &""
## Where its mobs rise.
@export var spawn: Vector2 = Vector2.ZERO
## Metres the dead trees at its mouth stand further back than elsewhere,
## so that none stands before the mobs.
@export var gate_set_back: float = 0.0


## From the campfire out to the forest.
func direction() -> Vector2:
	return spawn.normalized()


## Whether `p` is on its side of the campfire and nearer than `reach` to
## its middle line.
func is_near(p: Vector2, reach: float) -> bool:
	var out: Vector2 = direction()
	return p.dot(out) > 0.0 and absf(p.cross(out)) < reach
