class_name CraftingTable
extends Building

## CraftingTable
##
## A workbench. While one stands in the camp, the recipes
## marked `requires_table` can be made, and the crafting panel also
## opens next to it (not only at the campfire).

const GROUP: StringName = &"crafting_table"


func _on_built() -> void:
	super()
	add_to_group(GROUP)


## A second place to craft, like the campfire.
func errand() -> Errand:
	var kind: Errand = super()
	return Errand.USE if kind == Errand.NONE else kind


func take_right_click(player: Node3D) -> bool:
	if not super(player):
		player.command_campfire(self)
	return true


func card_hint() -> String:
	var hint: String = super()
	return hint if hint != "" else "Right-click it to craft"
