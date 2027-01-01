extends RefCounted

## The balance sim's two players who build: what their camps have when each
## night falls. "Modestly prepared" is the night 3 camp; the nights before
## it build up to that, and later nights keep it. The upgraded camp is the
## same one up to night 3 and then grows on, to camp rank 3 and upgrades.

const CAMPS: Array[Dictionary] = [
	{"camp_rank": 1, "fences": 2, "traps": 0, "torches": 1, "tool_tier": 0},
	{"camp_rank": 1, "fences": 4, "traps": 0, "torches": 2, "tool_tier": 0},
	{"camp_rank": 2, "fences": 4, "traps": 1, "torches": 2, "tool_tier": 1},
]

## The upgraded camp on night 4 and after; the last one stays. A group's
## list says what stands on its spots, in their order.
const UPGRADED_CAMPS: Array[Dictionary] = [
	{"camp_rank": 3, "torches": 2, "tool_tier": 1, "posts": [&"watch_post"], "traps": [&"wide_trap"],
		"fences": [&"reinforced_wall", &"reinforced_wall", &"wooden_fence", &"wooden_fence"]},
	{"camp_rank": 3, "torches": 2, "tool_tier": 1, "posts": [&"long_sling_post"], "traps": [&"wide_trap"],
		"fences": [&"reinforced_wall", &"reinforced_wall", &"reinforced_wall", &"reinforced_wall"], "lanterns": [&"glow_lantern"]},
	{"camp_rank": 3, "torches": 2, "tool_tier": 1, "posts": [&"long_sling_post", &"boulder_sling_post"], "traps": [&"wide_trap"],
		"fences": [&"bramble_wall", &"bramble_wall", &"reinforced_wall", &"reinforced_wall"], "lanterns": [&"big_lantern"]},
	{"camp_rank": 3, "torches": 2, "tool_tier": 1, "posts": [&"long_sling_post", &"boulder_sling_post"], "traps": [&"wide_trap"],
		"fences": [&"bramble_wall", &"bramble_wall", &"bramble_wall", &"bramble_wall"], "lanterns": [&"big_lantern"]},
]
## What each upgraded building is made from.
const UPGRADED_FROM: Dictionary = {
	&"reinforced_wall": &"wooden_fence",
	&"bramble_wall": &"reinforced_wall",
	&"wide_trap": &"snap_trap",
	&"long_sling_post": &"watch_post",
	&"boulder_sling_post": &"watch_post",
	&"big_lantern": &"glow_lantern",
}

## Where things go, in the order they are built. The fences stand across
## the four lanes the mobs walk in by, the trap in front of the first
## one, and the torches between lanes, so each lights two fences. The
## Watch Posts take the other two corners, and the lantern stands behind
## a torch.
const FENCE_SPOTS: Array[Vector3] = [Vector3(0, 0, -4.5), Vector3(0, 0, 4.5), Vector3(4.5, 0, 0), Vector3(-4.5, 0, 0)]
const TRAP_SPOTS: Array[Vector3] = [Vector3(0, 0, -6)]
const POST_SPOTS: Array[Vector3] = [Vector3(2.8, 0, 2.8), Vector3(-3, 0, -2.8)]
const LANTERN_SPOTS: Array[Vector3] = [Vector3(3.3, 0, -3.3)]
## Group -> its spots, and what a group counted in numbers is made of.
const SPOTS: Dictionary = {"fences": FENCE_SPOTS, "traps": TRAP_SPOTS, "posts": POST_SPOTS, "lanterns": LANTERN_SPOTS}
const PLAIN: Dictionary = {"fences": &"wooden_fence", "traps": &"snap_trap"}
const TORCH_SPOTS: Array[Vector3] = [Vector3(2.2, 0, -2.2), Vector3(-2.2, 0, 2.2)]


## The camp at the fall of `night`: its rank, how many fences, traps and
## torches, and the hero's tool tier.
static func camp_for(night: int) -> Dictionary:
	return CAMPS[clampi(night, 1, CAMPS.size()) - 1]


## The same for the player who goes on building after night 3.
static func upgraded_camp_for(night: int) -> Dictionary:
	if night <= CAMPS.size():
		return camp_for(night)
	return UPGRADED_CAMPS[mini(night - CAMPS.size(), UPGRADED_CAMPS.size()) - 1]


## What stands where in `camp`'s `group` ("fences", "traps", "posts" or
## "lanterns"): spot -> building id.
static func buildings(camp: Dictionary, group: String) -> Dictionary:
	var what: Variant = camp.get(group, 0)
	var out: Dictionary = {}
	for i in (what.size() if what is Array else int(what)):
		out[SPOTS[group][i]] = what[i] if what is Array else PLAIN[group]
	return out


## What `id` is built as and then becomes, in order, up to `id`; with
## `without`, no further than before that one.
static func path_to(id: StringName, without: StringName = &"") -> Array[StringName]:
	var path: Array[StringName] = [id]
	while UPGRADED_FROM.has(path[0]):
		path.push_front(UPGRADED_FROM[path[0]])
	return path.slice(0, path.find(without)) if path.has(without) else path
