class_name BuildingAction
extends RefCounted

## BuildingAction
##
## One thing the player can do with a finished building, as its card shows
## it. `of()` is the list for a building: a new action is one more line
## there. The rules stay in the action's own module (Dismantle).

## The caption on its button, and the picture (a HudWidgets.Glyph kind).
var label: String = ""
var glyph: String = ""
## A picture to show instead of the glyph, if there is one.
var picture: Texture2D = null
## Items shown on the card, with the word before them: what it costs, or
## what comes back.
var items: Dictionary = {}
var items_word: String = ""
## A line on what it does, if it needs one.
var note: String = ""
## Why it is off now; "" while it can be done.
var reason_off: String = ""
## Does it. The module checks its rules again itself.
var run: Callable = Callable()


func _init(caption: String, glyph_kind: String, on_run: Callable) -> void:
	label = caption
	glyph = glyph_kind
	run = on_run


## Everything the card offers for `building`, in its order.
static func of(building: Building) -> Array[BuildingAction]:
	var actions: Array[BuildingAction] = []
	if building.upgrade != null:
		actions.append(_take_back(building))
	else:
		for option in building.definition.upgrades:
			actions.append(_upgrade(building, option))
	actions.append(_move(building))
	actions.append(_dismantle(building))
	return actions


## Whether the card would show `other` just the same.
func looks_like(other: BuildingAction) -> bool:
	return label == other.label and glyph == other.glyph and picture == other.picture and items == other.items \
		and items_word == other.items_word and note == other.note and reason_off == other.reason_off


static func _upgrade(building: Building, option: UpgradeOption) -> BuildingAction:
	var action: BuildingAction = BuildingAction.new(option.result().display_name, "hammer",
		Upgrade.order.bind(building, option))
	action.picture = option.result().icon
	action.items = Upgrade.cost_of(building, option)
	action.items_word = "Upgrade:"
	action.note = option.effect
	action.reason_off = Upgrade.reason_off(building, option)
	return action


static func _take_back(building: Building) -> BuildingAction:
	var action: BuildingAction = BuildingAction.new("Take back", "close", building.upgrade.take_back)
	var paid: Dictionary = building.upgrade.paid()
	action.items = Dismantle.what_fits(paid)
	action.items_word = "Back:"
	action.note = "Becoming: %s" % building.upgrade.option.result().display_name
	if action.items != paid:
		action.note += "\nStash full: the rest is lost"
	action.reason_off = building.upgrade.reason_not_taken_back()
	return action


static func _move(building: Building) -> BuildingAction:
	var action: BuildingAction = BuildingAction.new("Move", "footsteps", BuildManager.start_move.bind(building))
	action.reason_off = BuildingMove.reason_off(building)
	return action


static func _dismantle(building: Building) -> BuildingAction:
	var action: BuildingAction = BuildingAction.new("Dismantle", "hammer", Dismantle.dismantle.bind(building))
	action.items = Dismantle.comes_back(building)
	action.items_word = "Back:" if not action.items.is_empty() else "Nothing comes back"
	if action.items != Dismantle.refund_of(building):
		action.note = "Stash full: the rest is lost"
	action.reason_off = Dismantle.reason_off(building)
	return action
