class_name PartyDiscount
extends RefCounted

## PartyDiscount
##
## What the party's Builder's Knack perk takes off the Wood price of all
## that is built or upgraded. The HUD asks for every building's price each
## frame, so the discount is kept until forget().

const WOOD_ID: StringName = &"wood"
const BUILDERS_KNACK: StringName = &"builders_knack"

## In Wood, or -1 when it must be worked out again.
var _wood_off: int = -1


func forget() -> void:
	_wood_off = -1


## `price` less the discount, never below 0; an item that drops to 0 is
## left out.
func off(price: Dictionary, tree: SceneTree) -> Dictionary:
	if _wood_off < 0:
		_wood_off = _party_wood_discount(tree)
	var cost: Dictionary = price.duplicate()
	if _wood_off > 0:
		for key in cost.keys():
			if StringName(key) == WOOD_ID:
				var left: int = maxi(0, int(cost[key]) - _wood_off)
				if left > 0:
					cost[key] = left
				else:
					cost.erase(key)
	return cost


func _party_wood_discount(tree: SceneTree) -> int:
	var party: Array[Node] = tree.get_nodes_in_group("player")
	party.append_array(tree.get_nodes_in_group("companions"))
	for member in party:
		if PerkManager.has_flag(member, BUILDERS_KNACK):
			var perk: PerkDefinition = PerkManager.get_definition(BUILDERS_KNACK)
			return roundi(perk.value) if perk != null else 0
	return 0
