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


func _init(caption: String, picture: String, on_run: Callable) -> void:
	label = caption
	glyph = picture
	run = on_run


## Everything the card offers for `building`, in its order.
static func of(building: Building) -> Array[BuildingAction]:
	return [_move(building), _dismantle(building)]


## Whether the card would show `other` just the same.
func looks_like(other: BuildingAction) -> bool:
	return label == other.label and glyph == other.glyph and items == other.items \
		and items_word == other.items_word and note == other.note and reason_off == other.reason_off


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
