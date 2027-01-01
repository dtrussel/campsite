extends "res://tests/unit/unit_test.gd"

## Dismantling gives back half of what was paid, rounded down per item,
## as far as the stash has room, and only by day.

var _building: Building = null


func _init() -> void:
	ResourceManager.reset()


func after_each() -> void:
	if _building != null:
		_building.free()
	ResourceManager.reset()
	TimeManager.reset()


func test_half_comes_back_rounded_down_per_item() -> void:
	check_eq(Dismantle.share_of({&"wood": 5, &"stone": 2, &"scrap": 1}, 0.5), {&"wood": 2, &"stone": 1},
		"half of each item, and nothing of a single one")
	check_eq(Dismantle.share_of({}, 0.5), {}, "nothing back for a building that cost nothing")
	check_eq(Dismantle.share_of({&"wood": 5, &"stone": 2}, 0.25), {&"wood": 1}, "a quarter, as the data may have it")


func test_the_refund_follows_what_was_paid() -> void:
	_building = _fence({&"wood": 8, &"stone": 3})
	check_eq(Dismantle.refund_of(_building), {&"wood": 4, &"stone": 1}, "half of what was paid, not of the price")
	_building.current_hp = 1
	check_eq(Dismantle.refund_of(_building), {&"wood": 4, &"stone": 1}, "a damaged building gives back as much")


func test_an_unknown_price_counts_as_the_definitions_cost() -> void:
	_building = _fence(null)
	check_eq(_building.total_paid(), {&"wood": 3}, "a fence from an older save counts as having cost 3 Wood")
	check_eq(Dismantle.refund_of(_building), {&"wood": 1}, "and gives back 1")


func test_a_building_that_cost_nothing_gives_nothing() -> void:
	_building = _fence({})
	check_eq(Dismantle.refund_of(_building), {}, "a price of nothing is known, so nothing comes back")


func test_what_does_not_fit_in_the_stash_is_lost() -> void:
	_building = _fence({&"wood": 8, &"stone": 4})
	ResourceManager.add(&"wood", ResourceManager.get_cap(&"wood") - 1)
	check_eq(Dismantle.comes_back(_building), {&"wood": 1, &"stone": 2}, "only what fits comes back")
	ResourceManager.add(&"wood", 1)
	check_eq(Dismantle.comes_back(_building), {&"stone": 2}, "a full item is left out")


func test_only_by_day() -> void:
	_building = _fence(null)
	for phase in [TimeManager.Phase.DAY, TimeManager.Phase.SUNSET]:
		TimeManager.current_phase = phase
		check_eq(Dismantle.reason_off(_building), "", "on in the %s phase" % TimeManager.get_phase_name())
	for phase in [TimeManager.Phase.NIGHT, TimeManager.Phase.DAWN]:
		TimeManager.current_phase = phase
		check_eq(Dismantle.reason_off(_building), "By day only", "off in the %s phase" % TimeManager.get_phase_name())
		check(not Dismantle.dismantle(_building), "and does nothing then")


## A fence, not in the tree, paid for with `paid` (null when unknown).
func _fence(paid: Variant) -> Building:
	var fence: Building = BuildManager.get_definition(&"wooden_fence").get_scene().instantiate() as Building
	fence.current_hp = fence.get_max_hp()  # as it has once in the camp
	fence.set_paid_cost(paid)
	return fence
