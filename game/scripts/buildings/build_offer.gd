class_name BuildOffer
extends RefCounted

## BuildOffer
##
## The one place that says what can be built now. The build bar, the
## number keys, placing and the HUD all ask it, so they never disagree.


## Why `definition` cannot be built yet, or "" when it is on offer.
## Whether the stash can pay for it is another question
## (BuildManager.cost_of).
static func reason_off(definition: BuildingDefinition) -> String:
	return rank_reason(definition.needs_camp_rank)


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


## The buildings that `rank` opens, in the order of the build bar.
static func opened_by(rank: int) -> Array[BuildingDefinition]:
	return BuildManager.get_known_definitions().filter(func(definition: BuildingDefinition) -> bool:
		return definition.needs_camp_rank == rank)
