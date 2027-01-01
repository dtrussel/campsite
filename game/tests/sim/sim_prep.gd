extends RefCounted

## The balance sim's players who build: what their camps have when each
## night falls, and where it stands on the campsite played. "Modestly prepared" is the night 3 camp; the nights before
## it build up to that, and later nights keep it. The upgraded camp is the
## same one up to night 3 and then grows on, to camp rank 3 and upgrades.
## The walled camp spends more on its fences from day 2 on: by night 3 it is
## the prepared camp with every fence a Reinforced Wall.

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
## The walled camp on nights 2 and 3. After that it is the upgraded one a
## night early, which never takes a wall down.
const WALLED_CAMPS: Array[Dictionary] = [
	{"camp_rank": 2, "torches": 2, "tool_tier": 0, "traps": 0,
		"fences": [&"reinforced_wall", &"reinforced_wall", &"wooden_fence", &"wooden_fence"]},
	{"camp_rank": 2, "torches": 2, "tool_tier": 1, "traps": 1,
		"fences": [&"reinforced_wall", &"reinforced_wall", &"reinforced_wall", &"reinforced_wall"]},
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
## the lanes the mobs walk in by, in the campsite's order, the trap in
## front of the first one, and the torches between lanes, so each lights two
## fences. With fewer lanes than fences, the rest make the lines longer. The
## Watch Posts take the other two corners, and the lantern stands behind
## a torch.
const GROUPS: Array[String] = ["fences", "traps", "posts", "lanterns"]
## Metres from the fire.
const FENCES_OUT: float = 4.5
const TRAP_OUT: float = 6.0
## As long as a fence or wall, so that a line has no gap.
const FENCE_LENGTH: float = 1.6
const POST_SPOTS: Array[Vector3] = [Vector3(2.8, 0, 2.8), Vector3(-3, 0, -2.8)]
const LANTERN_SPOTS: Array[Vector3] = [Vector3(3.3, 0, -3.3)]
## What a group counted in numbers is made of.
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


## The same for the player who walls it early.
static func walled_camp_for(night: int) -> Dictionary:
	if night <= 1:
		return camp_for(night)
	if night <= 1 + WALLED_CAMPS.size():
		return WALLED_CAMPS[night - 2]
	return upgraded_camp_for(night + 1)


## What stands where in `camp`'s `group` (one of GROUPS) on `campsite`:
## spot -> building id.
static func buildings(camp: Dictionary, group: String, campsite: CampsiteDefinition) -> Dictionary:
	var what: Variant = camp.get(group, 0)
	var out: Dictionary = {}
	for i in (what.size() if what is Array else int(what)):
		out[_spot(group, i, campsite)] = what[i] if what is Array else PLAIN[group]
	return out


static func _spot(group: String, index: int, campsite: CampsiteDefinition) -> Vector3:
	match group:
		"fences":
			var out: Vector2 = campsite.lanes[index % campsite.lanes.size()].direction()
			var beside: float = FENCE_LENGTH * (index / campsite.lanes.size())
			return _on_ground(out * FENCES_OUT + out.orthogonal() * beside)
		"traps":
			return _on_ground(campsite.lanes[index].direction() * TRAP_OUT)
		"posts":
			return POST_SPOTS[index]
	return LANTERN_SPOTS[index]


static func _on_ground(at: Vector2) -> Vector3:
	return Vector3(at.x, 0.0, at.y)


## What `id` is built as and then becomes, in order, up to `id`; with
## `without`, no further than before that one.
static func path_to(id: StringName, without: StringName = &"") -> Array[StringName]:
	var path: Array[StringName] = [id]
	while UPGRADED_FROM.has(path[0]):
		path.push_front(UPGRADED_FROM[path[0]])
	return path.slice(0, path.find(without)) if path.has(without) else path
