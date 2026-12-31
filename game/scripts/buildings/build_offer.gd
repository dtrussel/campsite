class_name BuildOffer
extends RefCounted

## BuildOffer
##
## The one place that says what can be built now. The build bar, the
## number keys, placing and the HUD all ask it, so they never disagree.

const NOT_OPEN: String = "Not unlocked yet"
const ONE_AT_A_TIME: String = "Only one at a time"


## Why `definition` cannot be built yet, or "" when it is on offer.
## Whether the stash can pay for it is another question
## (BuildManager.cost_of).
static func reason_off(definition: BuildingDefinition) -> String:
	if not BuildingUnlocks.is_open(definition.id):
		return NOT_OPEN
	var reason: String = rank_reason(definition.needs_camp_rank)
	if reason == "" and definition.one_at_a_time and _stands(definition):
		return ONE_AT_A_TIME
	return reason


static func is_on(definition: BuildingDefinition) -> bool:
	return reason_off(definition) == ""


## Why something that needs `rank` is not open yet, or "".
static func rank_reason(rank: int) -> String:
	return "" if camp_rank() >= rank else "Needs camp rank %d" % rank


## The camp's rank now; 1 with no campfire.
static func camp_rank() -> int:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var fire: BaseCore = tree.get_first_node_in_group("base_core") as BaseCore
	return fire.rank if fire != null else 1


## Whether a `definition` stands or is under construction.
static func _stands(definition: BuildingDefinition) -> bool:
	for node in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(Building.BUILDINGS_GROUP):
		var building: Building = node as Building
		if building.definition == definition and building.is_standing():
			return true
	return false


## The buildings that `rank` opens, in the order of the build bar.
static func opened_by(rank: int) -> Array[BuildingDefinition]:
	return BuildManager.get_known_definitions().filter(func(definition: BuildingDefinition) -> bool:
		return definition.needs_camp_rank == rank)


## What buildings can be upgraded to from `rank` on, by sort_order as
## on the build bar.
static func upgrades_opened_by(rank: int) -> Array[BuildingDefinition]:
	var out: Array[BuildingDefinition] = []
	for definition in BuildManager.get_all_definitions():
		for option in definition.upgrades:
			if option.needs_camp_rank == rank and not out.has(option.result()):
				out.append(option.result())
	out.sort_custom(func(a: BuildingDefinition, b: BuildingDefinition) -> bool: return a.sort_order < b.sort_order)
	return out
