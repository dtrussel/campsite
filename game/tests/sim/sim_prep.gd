extends RefCounted

## The balance sim's prepared player: what the camp has when each night
## falls. "Modestly prepared" is the night 3 camp; the nights before it
## build up to that, and later nights keep it.

const CAMPS: Array[Dictionary] = [
	{"camp_rank": 1, "fences": 2, "traps": 0, "torches": 1, "tool_tier": 0},
	{"camp_rank": 1, "fences": 4, "traps": 0, "torches": 2, "tool_tier": 0},
	{"camp_rank": 2, "fences": 4, "traps": 1, "torches": 2, "tool_tier": 1},
]

## Where things go, in the order they are built. The fences stand across
## the four lanes the mobs walk in by, the trap in front of the first
## one, and the torches between lanes, so each lights two fences.
const FENCE_SPOTS: Array[Vector3] = [Vector3(0, 0, -4.5), Vector3(0, 0, 4.5), Vector3(4.5, 0, 0), Vector3(-4.5, 0, 0)]
const TRAP_SPOTS: Array[Vector3] = [Vector3(0, 0, -6)]
const TORCH_SPOTS: Array[Vector3] = [Vector3(2.2, 0, -2.2), Vector3(-2.2, 0, 2.2)]


## The camp at the fall of `night`: its rank, how many fences, traps and
## torches, and the hero's tool tier.
static func camp_for(night: int) -> Dictionary:
	return CAMPS[clampi(night, 1, CAMPS.size()) - 1]
