class_name Ground
extends RefCounted

## Ground
##
## Measuring on the ground plane, where height does not count.


## Metres from `a` to `b`, seen from above.
static func distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
