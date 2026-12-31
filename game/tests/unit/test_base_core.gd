extends "res://tests/unit/unit_test.gd"

## The campfire holds the camp rank: what each rank does to its health,
## and the rank through save, load and reset.

const CAMPFIRE: PackedScene = preload("res://scenes/base/CampfireCore.tscn")

var _fires: Array[BaseCore] = []


func after_each() -> void:
	for fire in _fires:
		fire.free()


func test_each_rank_makes_it_tougher_and_heals_it() -> void:
	var fire: BaseCore = _campfire()
	check_eq([fire.rank, fire.current_hp, fire.max_hp], [1, 150, 150], "a new camp is at rank 1 with 150 HP")
	fire.take_damage(100)
	fire.raise_rank()
	check_eq([fire.rank, fire.current_hp, fire.max_hp], [2, 175, 175], "rank 2 has 175 HP, healed fully")
	fire.take_damage(100)
	fire.raise_rank()
	check_eq([fire.rank, fire.current_hp, fire.max_hp], [3, 225, 225], "rank 3 has 225 HP, healed fully")
	fire.take_damage(100)
	fire.raise_rank()
	check_eq([fire.rank, fire.current_hp, fire.max_hp], [3, 125, 225], "there is no rank 4")


func test_the_rank_goes_through_a_save() -> void:
	for rank in [1, 2, 3]:
		var fire: BaseCore = _campfire()
		for i in rank - 1:
			fire.raise_rank()
		fire.take_damage(40)
		var loaded: BaseCore = _campfire()
		var told: Array[int] = []
		loaded.rank_raised.connect(func(to: int) -> void: told.append(to))
		loaded.load_state(JSON.parse_string(JSON.stringify(fire.save_state())))
		check_eq([loaded.rank, loaded.current_hp, loaded.max_hp], [rank, fire.max_hp - 40, fire.max_hp], "rank %d comes back with its HP" % rank)
		check(told.is_empty(), "and nobody is told again")


func test_a_reset_is_back_at_rank_1() -> void:
	var fire: BaseCore = _campfire()
	fire.raise_rank()
	fire.raise_rank()
	fire.reset()
	check_eq([fire.rank, fire.current_hp, fire.max_hp], [1, 150, 150], "rank 1 and its HP")


func test_a_save_without_a_rank_is_at_rank_3() -> void:
	for with_hearth in [true, false]:
		var fire: BaseCore = _campfire()
		fire.load_state({"campfire": {"hp": 90.0, "hearth": with_hearth}})
		check_eq([fire.rank, fire.current_hp, fire.max_hp], [3, 90, 225],
			"rank 3 with the saved HP, not healed (%s)" % ("with the hearth" if with_hearth else "without"))


func _campfire() -> BaseCore:
	var fire: BaseCore = CAMPFIRE.instantiate() as BaseCore
	(Engine.get_main_loop() as SceneTree).current_scene.add_child(fire)
	_fires.append(fire)
	return fire
