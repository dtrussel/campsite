class_name UpgradeOption
extends Resource

## UpgradeOption
##
## One thing a building can become where it stands, as data in its
## BuildingDefinition. What the new building does is its own scene's
## matter.

## The id of the building it becomes. An id, not the definition itself, as
## an upgrade can have upgrades of its own.
@export var becomes: StringName = &""
## What it costs. Empty: what the new building costs less what this one
## does, item by item and never below 0.
@export var cost: Dictionary = {}
## The camp rank that opens it.
@export_range(1, 3) var needs_camp_rank: int = 2
## One line on what gets better, for the card.
@export var effect: String = ""


func result() -> BuildingDefinition:
	return BuildManager.get_definition(becomes)


## What it costs as an upgrade of `from`, before the party's perks.
func cost_from(from: BuildingDefinition) -> Dictionary:
	if not cost.is_empty():
		return cost
	var difference: Dictionary = {}
	var full: Dictionary = result().cost
	for id in full:
		var left: int = int(full[id]) - int(from.cost.get(id, 0))
		if left > 0:
			difference[id] = left
	return difference
