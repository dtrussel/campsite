extends "res://tests/unit/unit_test.gd"

## The mob spawner's plan of a night: which mobs come, in which pushes,
## from which sides and by when. Asked of the world scene's own spawner,
## so its mobs and settings are the ones the game plays.

var world: Node = null
var spawner: MobSpawner = null


func _init() -> void:
	# Never enters the tree: only the plan is asked for.
	world = (load("res://scenes/world/TestWorld.tscn") as PackedScene).instantiate()
	spawner = world.get_node("MobSpawner") as MobSpawner


func after_each() -> void:
	world.free()
	RunSession.forget_last_run()


func test_a_plan_has_every_mob_of_the_night() -> void:
	RunSession.reset(RunConfig.for_chapter(1))
	# Imps, Bramble Beasts and Mushroom Gremlins, from the design doc.
	var expected: Dictionary = {1: [4, 0, 0], 2: [7, 1, 1], 3: [11, 2, 1], 6: [17, 5, 4]}
	for night in expected.keys():
		check_eq(_counts(spawner.plan_night(night)), expected[night], "night %d: imps, beasts and gremlins" % night)
	RunSession.reset(RunConfig.for_endless())
	check_eq(_counts(spawner.plan_night(12)), [19, 16, 15], "endless night 12: imps, beasts and gremlins")


func test_two_pushes_on_night_1_and_three_later() -> void:
	RunSession.reset(RunConfig.for_endless())
	check_eq(spawner.plan_night(1).size(), 2, "night 1 has two pushes")
	for night in [2, 3, 4, 5, 6, 7, 12]:
		check_eq(spawner.plan_night(night).size(), 3, "night %d has three pushes" % night)


func test_each_push_comes_from_one_or_two_sides() -> void:
	var sides_seen: Dictionary = {}
	var amounts_seen: Dictionary = {}
	var wrong: Array = []
	for wave_seed in 20:
		_endless_with(wave_seed)
		for night in [1, 2, 3, 7, 12]:
			for push in spawner.plan_night(night):
				var from: Dictionary = {}
				for arrival in push.arrivals:
					from[arrival.side] = true
					sides_seen[arrival.side] = true
				amounts_seen[push.sides.size()] = true
				if push.sides.size() < 1 or push.sides.size() > 2 or from.size() != push.sides.size() \
						or not from.has_all(push.sides):
					wrong.append([wave_seed, night, push.sides, from.keys()])
	check_eq(wrong, [], "a push's mobs come from all of its one or two sides and no other")
	check(amounts_seen.has(1) and amounts_seen.has(2), "some pushes have one side and some two")
	check_eq(sides_seen.size(), 4, "every side of the camp gets its turn")


func test_thieves_come_early_and_beasts_late() -> void:
	RunSession.reset(RunConfig.for_endless())
	for night in [2, 3, 4, 5, 6, 7, 12]:
		var pushes: Array[WavePush] = spawner.plan_night(night)
		check_eq(_count(pushes[0], spawner.heavy_definition), 0, "night %d: no beast in the first push" % night)
		check_eq(_count(pushes[2], spawner.sneak_definition), 0, "night %d: no thief in the last push" % night)


func test_every_push_starts_by_85_seconds() -> void:
	RunSession.reset(RunConfig.for_endless())
	for night in [1, 2, 3, 4, 5, 6, 7, 12]:
		var starts: Array = spawner.plan_night(night).map(func(push: WavePush) -> float: return push.starts_by)
		var ordered: Array = starts.duplicate()
		ordered.sort()
		check(starts == ordered and starts.max() <= 85.0, "night %d: its pushes start by 85 s (%s)" % [night, starts])


func test_the_run_configs_seed_fixes_the_sides() -> void:
	_endless_with(5)
	var first: Array = _sides(spawner.plan_night(7))
	_endless_with(5)
	check_eq(_sides(spawner.plan_night(7)), first, "the same seed plans the same sides")
	var others: Dictionary = {}
	for wave_seed in 10:
		_endless_with(wave_seed)
		others[_sides(spawner.plan_night(7))] = true
	check(others.size() > 1, "other seeds plan other sides")


func test_the_moon_eaters_night_is_not_split() -> void:
	RunSession.reset(RunConfig.for_chapter(2))
	var pushes: Array[WavePush] = spawner.plan_night(7)
	check(pushes.size() == 1 and pushes[0].sides.is_empty(), "the Moon-Eater's night is one group with no side to warn of")
	check(pushes[0].arrivals.size() == 5 and pushes[0].arrivals[0].definition.is_boss, "the Moon-Eater comes first, then 4 imps")


## The scene picks the mobs; numbers live in the script alone, so tuning
## them there takes effect.
func test_the_world_scene_overrides_no_number() -> void:
	var defaults: MobSpawner = MobSpawner.new()
	var overridden: Array = []
	for property in spawner.get_script().get_script_property_list():
		if property["usage"] & PROPERTY_USAGE_STORAGE and not property["type"] == TYPE_OBJECT \
				and spawner.get(property["name"]) != defaults.get(property["name"]):
			overridden.append(property["name"])
	defaults.free()
	check_eq(overridden, [], "the world scene leaves the spawner's numbers to the script")


func _endless_with(wave_seed: int) -> void:
	var config: RunConfig = RunConfig.for_endless()
	config.wave_seed = wave_seed
	RunSession.reset(config)


func _sides(pushes: Array[WavePush]) -> Array:
	return pushes.map(func(push: WavePush) -> Array: return push.sides)


func _count(push: WavePush, definition: MobDefinition) -> int:
	return push.arrivals.filter(func(arrival: WavePush.Arrival) -> bool: return arrival.definition == definition).size()


## A plan's imps, beasts and gremlins, over all its pushes.
func _counts(pushes: Array[WavePush]) -> Array:
	var counts: Array = [0, 0, 0]
	for push in pushes:
		counts[0] += _count(push, spawner.mob_definition)
		counts[1] += _count(push, spawner.heavy_definition)
		counts[2] += _count(push, spawner.sneak_definition)
	return counts
