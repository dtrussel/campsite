extends "res://tests/unit/unit_test.gd"

## How many sides a push may come from, and how many mobs a night has, on
## each campsite: its own numbers, asked of the spawner's plan of a night.

const WORLD: PackedScene = preload("res://scenes/world/TestWorld.tscn")
const SEEDS: int = 60

var _worlds: Array[CampWorld] = []


func after_each() -> void:
	for world in _worlds:
		world.free()
	RunSession.forget_last_run()


func test_the_lakeshore_is_pressed_from_more_sides_each_night() -> void:
	var spawner: MobSpawner = _spawner_at(_lakeshore())
	check_eq(_amounts(spawner, 1), [1], "night 1 stays gentle: each push has one side")
	check_eq(_amounts(spawner, 2), [2], "night 2: two")
	for night in [3, 4, 7, 12]:
		check_eq(_amounts(spawner, night), [2, 3], "night %d: two, or all three" % night)


func test_pushes_come_down_the_lakeshores_own_lanes() -> void:
	var spawner: MobSpawner = _spawner_at(_lakeshore())
	var seen: Dictionary = {}
	var uneven: Array = []
	for wave_seed in SEEDS:
		for push in _plan(spawner, wave_seed, 3):
			var from: Dictionary = {}
			for arrival in push.arrivals:
				from[arrival.side] = true
				seen[arrival.side] = true
			if from.size() != push.sides.size() or not from.has_all(push.sides):
				uneven.append([wave_seed, push.sides, from.keys()])
	check_eq(uneven, [], "its mobs come from every side of their push, and from no other")
	check(seen.size() == 3 and seen.has_all([&"east", &"south", &"west"]), "each of them gets its turn, and the lake none (%s)" % [seen.keys()])


## Written down from the game before campsites had their own numbers.
func test_hollow_woods_seeds_give_the_sides_they_always_gave() -> void:
	var spawner: MobSpawner = _spawner_at(Campsites.hollow_wood())
	var expected: Dictionary = {
		[0, 1]: [[&"south"], [&"west"]],
		[0, 2]: [[&"north"], [&"north"], [&"west", &"south"]],
		[0, 3]: [[&"east", &"south"], [&"south", &"west"], [&"north", &"west"]],
		[1, 1]: [[&"south", &"north"], [&"west", &"east"]],
		[2, 4]: [[&"east", &"west"], [&"north", &"east"], [&"east", &"south"]],
	}
	for which: Array in expected:
		check_eq(_plan(spawner, which[0], which[1]).map(func(push: WavePush) -> Array: return Array(push.sides, TYPE_NIL, &"", null)),
			expected[which], "seed %d, night %d" % which)
	check_eq(_amounts(spawner, 2), [1, 2], "night 2: one side or two")
	check_eq(_amounts(spawner, 7), [2], "and never more than two")


func test_a_push_has_no_more_sides_than_lanes_or_mobs() -> void:
	var greedy: CampsiteDefinition = _lakeshore().duplicate()
	greedy.least_push_sides = PackedInt32Array([9])
	greedy.most_push_sides = PackedInt32Array([9])
	var spawner: MobSpawner = _spawner_at(greedy)
	check_eq(_amounts(spawner, 3), [3], "three lanes, three sides")
	check_eq(_amounts(spawner, 1), [2], "two mobs, two sides")


func test_a_campsite_may_have_its_own_wave_sizes() -> void:
	var busy: CampsiteDefinition = _lakeshore().duplicate()
	busy.wave_sizes = PackedInt32Array([5, 12])
	var spawner: MobSpawner = _spawner_at(busy)
	check_eq([1, 2, 3].map(spawner.get_wave_size), [5, 12, 14], "its imps, and the shared 2 more on each night past its list")
	check_eq(spawner.get_heavy_count(3), 5, "the Bramble Beasts are everybody's")


func test_the_lakeshore_has_as_many_mobs_as_chapter_1() -> void:
	var spawner: MobSpawner = _spawner_at(_lakeshore())
	check_eq([1, 2, 3].map(spawner.get_wave_size), [4, 9, 28], "imps")


func _lakeshore() -> CampsiteDefinition:
	return Campsites.get_campsite(&"lakeshore")


func _spawner_at(campsite: CampsiteDefinition) -> MobSpawner:
	var world: CampWorld = WORLD.instantiate() as CampWorld
	_worlds.append(world)
	world.set_up(campsite)
	RunSession.reset(_run(0))
	return world.get_node("MobSpawner") as MobSpawner


## An endless run without omens: its nights never run out.
func _run(wave_seed: int) -> RunConfig:
	var run: RunConfig = RunConfig.for_endless()
	run.omen_override = RunConfig.NO_OMEN
	run.wave_seed = wave_seed
	return run


func _plan(spawner: MobSpawner, wave_seed: int, night: int) -> Array[WavePush]:
	RunSession.reset(_run(wave_seed))
	return spawner.plan_night(night)


## Every number of sides that the pushes of `night` have, over many seeds.
func _amounts(spawner: MobSpawner, night: int) -> Array:
	var seen: Dictionary = {}
	for wave_seed in SEEDS:
		for push in _plan(spawner, wave_seed, night):
			seen[push.sides.size()] = true
	var amounts: Array = seen.keys()
	amounts.sort()
	return amounts
