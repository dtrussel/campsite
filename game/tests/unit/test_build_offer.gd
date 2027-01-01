extends "res://tests/unit/unit_test.gd"

## What can be built at each camp rank.

const CAMPFIRE: PackedScene = preload("res://scenes/base/CampfireCore.tscn")

var _fire: BaseCore = null


func _init() -> void:
	Profile.use_memory()


func after_each() -> void:
	Profile.use_memory()
	if _fire != null:
		_fire.free()


func test_with_no_campfire_only_rank_1_is_on_offer() -> void:
	check_eq(_on_offer(), [&"wooden_fence", &"gate", &"storage_crate", &"crafting_table"], "the first rank's buildings")


func test_each_rank_opens_more() -> void:
	_camp()
	check_eq(_on_offer(), [&"wooden_fence", &"gate", &"storage_crate", &"crafting_table"], "rank 1")
	_fire.raise_rank()
	check_eq(_on_offer(), [&"wooden_fence", &"gate", &"reinforced_wall", &"watch_post", &"snap_trap", &"storage_crate", &"crafting_table"], "rank 2")
	_fire.raise_rank()
	check_eq(_on_offer().size(), 8, "rank 3 has all eight")


func test_a_locked_building_says_which_rank_it_needs() -> void:
	_camp()
	check_eq(_reason(&"watch_post"), "Needs camp rank 2", "the Watch Post at rank 1")
	check_eq(_reason(&"glow_lantern"), "Needs camp rank 3", "the Glow Lantern at rank 1")
	_fire.raise_rank()
	check_eq(_reason(&"watch_post"), "", "the Watch Post at rank 2")
	check_eq(_reason(&"glow_lantern"), "Needs camp rank 3", "the Glow Lantern at rank 2")


func test_what_a_rank_opened() -> void:
	check_eq(_ids(BuildOffer.opened_by(2)), [&"reinforced_wall", &"watch_post", &"snap_trap"], "rank 2")
	check_eq(_ids(BuildOffer.opened_by(3)), [&"glow_lantern"], "rank 3")
	Profile.record_chapter_won(1)
	check_eq(_ids(BuildOffer.opened_by(2)), [&"reinforced_wall", &"watch_post", &"snap_trap", &"scarecrow"], "rank 2 with the Scarecrow unlocked")


func test_which_upgrades_a_rank_opened() -> void:
	check_eq(BuildOffer.upgrades_opened_by(1).size(), 0, "none at rank 1")
	var second: Array = _ids(BuildOffer.upgrades_opened_by(2))
	var third: Array = _ids(BuildOffer.upgrades_opened_by(3))
	check(second.has(&"reinforced_wall") and not second.has(&"bramble_wall"), "a fence's at rank 2")
	check(third.has(&"bramble_wall") and third.has(&"big_lantern") and not third.has(&"reinforced_wall"),
		"the wall's and the lantern's at rank 3")


func _camp() -> void:
	_fire = CAMPFIRE.instantiate() as BaseCore
	(Engine.get_main_loop() as SceneTree).current_scene.add_child(_fire)


func _on_offer() -> Array:
	return _ids(BuildManager.get_known_definitions().filter(BuildOffer.is_on))


func _reason(id: StringName) -> String:
	return BuildOffer.reason_off(BuildManager.get_definition(id))


func _ids(definitions: Array) -> Array:
	return definitions.map(func(definition: BuildingDefinition) -> StringName: return definition.id)
