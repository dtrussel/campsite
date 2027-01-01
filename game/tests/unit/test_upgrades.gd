extends "res://tests/unit/unit_test.gd"

## Upgrades: what one costs, and why it is off.

const CAMPFIRE: PackedScene = preload("res://scenes/base/CampfireCore.tscn")

var _fence: Building = null
var _fire: BaseCore = null
var _hero: Node = null


func _init() -> void:
	ResourceManager.reset()
	_fence = BuildManager.get_definition(&"wooden_fence").get_scene().instantiate() as Building
	_fence.current_hp = _fence.get_max_hp()  # as it has once in the camp
	_fire = CAMPFIRE.instantiate() as BaseCore
	(Engine.get_main_loop() as SceneTree).current_scene.add_child(_fire)


func after_each() -> void:
	_fence.free()
	_fire.free()
	if _hero != null:
		_hero.free()
	PerkManager.reset()
	BuildManager.clear_cost_cache()
	ResourceManager.reset()
	TimeManager.reset()


func test_a_fence_becomes_a_wall_for_the_difference() -> void:
	check_eq(_fence.definition.upgrades.size(), 1, "a fence has one upgrade")
	check_eq(_to_wall().result().id, &"reinforced_wall", "to the Reinforced Wall")
	check_eq(Upgrade.cost_of(_fence, _to_wall()), {&"stone": 3, &"clay": 2},
		"the wall's 3 Stone, 2 Clay and 1 Wood less the fence's 3 Wood, never below 0")


func test_the_difference_is_per_item() -> void:
	var option: UpgradeOption = UpgradeOption.new()
	option.becomes = &"reinforced_wall"
	var from: BuildingDefinition = BuildingDefinition.new()
	from.cost = {&"stone": 1, &"clay": 2, &"scrap": 4}
	check_eq(option.cost_from(from), {&"stone": 2, &"wood": 1}, "3 Stone less 1, 2 Clay less 2, and all of the Wood")


func test_an_upgrade_can_have_its_own_cost() -> void:
	check_eq(_own_cost().cost_from(_fence.definition), {&"wood": 4, &"scrap": 1}, "its own cost counts, not the difference")


func test_builders_knack_takes_wood_off() -> void:
	_hero = Node.new()
	_hero.add_to_group("player")
	(Engine.get_main_loop() as SceneTree).current_scene.add_child(_hero)
	PerkManager.take(_hero, &"builders_knack")
	check_eq(Upgrade.cost_of(_fence, _own_cost()), {&"wood": 3, &"scrap": 1}, "1 Wood less")
	check_eq(Upgrade.cost_of(_fence, _to_wall()), {&"stone": 3, &"clay": 2}, "and no change where there is no Wood")


func test_why_it_is_off() -> void:
	check_eq(Upgrade.reason_off(_fence, _to_wall()), "Needs camp rank 2", "at rank 1")
	_fire.raise_rank()
	check_eq(Upgrade.reason_off(_fence, _to_wall()), "You need more for it", "with an empty stash")
	ResourceManager.add(&"stone", 3)
	ResourceManager.add(&"clay", 2)
	check_eq(Upgrade.reason_off(_fence, _to_wall()), "", "on at rank 2 with 3 Stone and 2 Clay")
	TimeManager.current_phase = TimeManager.Phase.NIGHT
	check_eq(Upgrade.reason_off(_fence, _to_wall()), "", "at night too")
	_fence.build_progress = 0.5
	check_eq(Upgrade.reason_off(_fence, _to_wall()), "Not finished yet", "not for a blueprint")


func test_what_rank_3_upgrades_cost() -> void:
	var wall: BuildingDefinition = BuildManager.get_definition(&"reinforced_wall")
	check_eq(wall.upgrades[0].becomes, &"bramble_wall", "a wall becomes a Bramble Wall")
	check_eq(wall.upgrades[0].cost_from(wall), {&"wood": 4, &"scrap": 2}, "for 4 Wood and 2 Scrap")
	check_eq(wall.upgrades[0].result().max_hp, wall.max_hp, "which is as tough as the wall")
	var lantern: BuildingDefinition = BuildManager.get_definition(&"glow_lantern")
	check_eq(lantern.upgrades[0].becomes, &"big_lantern", "a Glow Lantern becomes a Big Lantern")
	check_eq(lantern.upgrades[0].cost_from(lantern), {&"glow_shards": 2, &"scrap": 2, &"clay": 1},
		"for 2 Glow Shards, 2 Scrap and 1 Clay")
	for option: UpgradeOption in [wall.upgrades[0], lantern.upgrades[0]]:
		check_eq(option.needs_camp_rank, 3, "%s needs rank 3" % option.becomes)
		check_eq(option.result().in_build_bar, false, "%s is not in the build bar" % option.becomes)


func _to_wall() -> UpgradeOption:
	return _fence.definition.upgrades[0]


func _own_cost() -> UpgradeOption:
	var option: UpgradeOption = UpgradeOption.new()
	option.becomes = &"reinforced_wall"
	option.cost = {&"wood": 4, &"scrap": 1}
	return option
