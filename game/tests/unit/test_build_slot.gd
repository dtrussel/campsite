extends "res://tests/unit/unit_test.gd"

## A building's slot on the build bar while it is not on offer yet.

const REASON: String = "Needs camp rank 2"

var _slot: BuildSlot = BuildSlot.new(BuildManager.get_definition(&"watch_post"), "3")


func after_each() -> void:
	_slot.free()
	ResourceManager.reset()


func test_a_locked_building_wears_a_padlock_and_says_why() -> void:
	ResourceManager.add(&"wood", 20)
	ResourceManager.add(&"stone", 20)
	_slot.refresh(false, REASON)
	check(_slot.is_locked() and _slot.is_dimmed(), "locked, it is dimmed however full the stash is")
	check(_slot.tooltip_text.contains(REASON), "its tooltip says why")
	_slot.refresh(false)
	check(not _slot.is_locked() and not _slot.is_dimmed(), "on offer, it is open and lit")
	check(not _slot.tooltip_text.contains(REASON), "and the reason is gone")
