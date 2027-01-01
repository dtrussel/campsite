extends "res://tests/unit/unit_test.gd"

## The balance sim's pure parts: what a prepared camp has on each night
## and where, when its player presses Space, and the summary of a batch of runs. The sim itself is a tuning aid and
## is not tested here.

const Prep = preload("res://tests/sim/sim_prep.gd")
const Report = preload("res://tests/sim/sim_report.gd")
const Reflex = preload("res://tests/sim/sim_reflex.gd")


func test_prepared_camp_builds_up_to_the_agreed_one_by_night_3() -> void:
	check_eq(Prep.camp_for(3), {"camp_rank": 2, "fences": 4, "traps": 1, "torches": 2, "tool_tier": 1}, "night 3 has the modest camp")
	for item in Prep.camp_for(3).keys():
		check(Prep.camp_for(1)[item] <= Prep.camp_for(2)[item] and Prep.camp_for(2)[item] <= Prep.camp_for(3)[item],
			"%s never go down over the days" % item)
	check(Prep.camp_for(1) != Prep.camp_for(3), "night 1 has less than night 3")
	check_eq(Prep.camp_for(6), Prep.camp_for(3), "later nights keep the modest camp")


func test_upgraded_camp_grows_from_the_prepared_one_after_night_3() -> void:
	for night in [1, 2, 3]:
		check_eq(Prep.upgraded_camp_for(night), Prep.camp_for(night), "night %d: the same as the prepared camp" % night)
	check_eq(Prep.upgraded_camp_for(4)["camp_rank"], 3, "night 4: camp rank 3")
	var wood: CampsiteDefinition = Campsites.hollow_wood()
	for night in [4, 5, 6, 7]:
		var before: Dictionary = Prep.upgraded_camp_for(night - 1)
		var camp: Dictionary = Prep.upgraded_camp_for(night)
		check(Prep.GROUPS.all(func(group: String) -> bool: return Prep.buildings(camp, group, wood).size() >= Prep.buildings(before, group, wood).size()),
			"night %d has no fewer buildings than the night before" % night)
		check(camp["torches"] == 2 and camp["tool_tier"] == 1, "night %d: torches and tools stay, so only the camp differs" % night)
	var last: Array = []
	for group in Prep.GROUPS:
		last.append_array(Prep.buildings(Prep.upgraded_camp_for(6), group, wood).values())
	for id in [&"reinforced_wall", &"bramble_wall", &"wide_trap", &"long_sling_post", &"boulder_sling_post", &"big_lantern"]:
		check(last.has(id), "night 6 has a %s" % id)
	check_eq(Prep.upgraded_camp_for(10), Prep.upgraded_camp_for(7), "from night 7 it stays as it is")


func test_walled_camp_is_the_prepared_one_with_upgraded_fences() -> void:
	check_eq(Prep.walled_camp_for(1), Prep.camp_for(1), "night 1: the same camp")
	var wood: CampsiteDefinition = Campsites.hollow_wood()
	check_eq(Prep.buildings(Prep.walled_camp_for(3), "fences", wood).values(), [&"reinforced_wall", &"reinforced_wall", &"reinforced_wall", &"reinforced_wall"],
		"night 3: each of its 4 fences is a wall")
	for item in ["camp_rank", "traps", "torches", "tool_tier"]:
		check_eq(Prep.walled_camp_for(3)[item], Prep.camp_for(3)[item], "night 3: %s as prepared, so only the walls differ" % item)
	check_eq(Prep.walled_camp_for(2)["camp_rank"], 2, "night 2: camp rank 2, which walls need")
	for night in [2, 3, 4, 5, 6, 7]:
		for group in Prep.GROUPS:
			var before: Dictionary = Prep.buildings(Prep.walled_camp_for(night - 1), group, wood)
			var now: Dictionary = Prep.buildings(Prep.walled_camp_for(night), group, wood)
			check(before.keys().all(func(spot: Vector3) -> bool: return now.has(spot) and Prep.path_to(now[spot]).has(before[spot])),
				"night %d: every one of its %s stays or is upgraded" % [night, group])


func test_hollow_woods_camp_stands_where_it_always_did() -> void:
	var wood: CampsiteDefinition = Campsites.hollow_wood()
	check_eq(Prep.buildings(Prep.camp_for(3), "fences", wood).keys(), [Vector3(0, 0, -4.5), Vector3(0, 0, 4.5), Vector3(4.5, 0, 0), Vector3(-4.5, 0, 0)],
		"a fence across each lane, north and south first")
	check_eq(Prep.buildings(Prep.camp_for(3), "traps", wood).keys(), [Vector3(0, 0, -6)], "the trap before the north one")


func test_the_lakeshores_camp_closes_its_own_lanes() -> void:
	var lakeshore: CampsiteDefinition = Campsites.get_campsite(&"lakeshore")
	var fences: Array = Prep.buildings(Prep.camp_for(3), "fences", lakeshore).keys()
	check_eq(fences.slice(0, 3), [Vector3(0, 0, 4.5), Vector3(4.5, 0, 0), Vector3(-4.5, 0, 0)], "south, east and west")
	check(fences.size() == 4 and is_equal_approx(fences[3].z, 4.5) and is_equal_approx(absf(fences[3].x), 1.6),
		"the fourth, as in Hollow Wood, makes the south's line longer, with no gap (%s)" % [fences.back()])
	check_eq(Prep.buildings(Prep.camp_for(3), "traps", lakeshore).keys(), [Vector3(0, 0, 6)], "the trap is in the south")


func test_every_camp_stands_on_dry_land() -> void:
	for campsite in Campsites.all():
		var spots: Array = Array(Prep.TORCH_SPOTS)
		for group in Prep.GROUPS:
			spots.append_array(Prep.buildings(Prep.upgraded_camp_for(7), group, campsite).keys())
		var wet: Array = spots.filter(func(spot: Vector3) -> bool: return campsite.in_water(Vector2(spot.x, spot.z), 0.8))
		check_eq(wet, [], "%s: nothing stands in the water" % campsite.id)


func test_upgrades_follow_the_games_own() -> void:
	check_eq(Prep.path_to(&"bramble_wall"), [&"wooden_fence", &"reinforced_wall", &"bramble_wall"], "a fence becomes a wall, then a Bramble Wall")
	check_eq(Prep.path_to(&"snap_trap"), [&"snap_trap"], "a Snap Trap is built as it is")
	for id in Prep.UPGRADED_FROM.keys():
		var from: BuildingDefinition = BuildManager.get_definition(Prep.UPGRADED_FROM[id])
		check(from.upgrades.any(func(option: UpgradeOption) -> bool: return option.becomes == id), "%s is an upgrade of %s in the game" % [id, from.id])


func test_a_camp_without_one_upgrade_stops_short_of_it() -> void:
	check_eq(Prep.path_to(&"bramble_wall", &"bramble_wall"), [&"wooden_fence", &"reinforced_wall"], "no Bramble Walls: walls")
	check_eq(Prep.path_to(&"bramble_wall", &"reinforced_wall"), [&"wooden_fence"], "no walls: fences")
	check_eq(Prep.path_to(&"wide_trap", &"bramble_wall"), [&"snap_trap", &"wide_trap"], "the others are upgraded as ever")


func test_summary_says_what_a_night_gives() -> void:
	var night: Dictionary = _night(4, 60.0, true)
	night.merge({"kill_xp": 120, "shards": 9})
	var other: Dictionary = _night(4, 60.0, true)
	other.merge({"kill_xp": 100, "shards": 6})
	check(Report.summary([_run("leo", 1, true, "", [night]), _run("leo", 2, true, "", [other])]).contains("gave 110 XP, 7.5 shards"), "means of both")


func test_summary_counts_wins_and_says_where_runs_were_lost() -> void:
	var text: String = Report.summary([
		_run("leo", 1, true, "won", [_night(1, 60.0, true), _night(2, 80.0, true)]),
		_run("leo", 2, false, "The campfire went out.", [_night(1, 70.0, true), _night(2, 33.0, false)]),
		_run("leo", 3, false, "The campfire went out.", [_night(1, 80.0, true), _night(2, 35.0, false)]),
		_run("leo", 4, false, "You both went down.", [_night(1, 9.0, false)]),
	])
	check(text.contains("leo: won 1 of 4 (25%)"), "wins")
	check(text.contains("lost on night 1: 1 x You both went down."), "a loss on night 1")
	check(text.contains("lost on night 2: 2 x The campfire went out."), "same losses are counted together")


func test_summary_averages_only_the_nights_that_dawned() -> void:
	var early: Dictionary = _night(1, 60.0, true)
	early["fire"] = 150
	var late: Dictionary = _night(1, 90.0, true)
	late["fire"] = 50
	var lost: Dictionary = _night(1, 5.0, false)
	lost["fire"] = 0
	var text: String = Report.summary([
		_run("leo", 1, true, "won", [early]), _run("leo", 2, true, "won", [late]),
		_run("leo", 3, false, "The campfire went out.", [lost]),
	])
	check(text.contains("night 1: 2 of 3 dawned"), "how many reached the dawn")
	check(text.contains("75 s (60-90)"), "night length: mean and range")
	check(text.contains("fire 100 (50-150)"), "fire HP at dawn: mean and range")


func test_summary_reports_mobs_that_never_arrived() -> void:
	var night: Dictionary = _night(6, 120.0, true)
	night["planned"] = 26
	night["arrived"] = 22
	check(Report.summary([_run("leo", 1, true, "won", [night])]).contains("never arrived 4.0 of 26"), "missed mobs")


func test_summary_splits_a_night_by_its_omen() -> void:
	var runs: Array = []
	for each in [["swarm", true], ["swarm", false], ["dark", true]]:
		var night: Dictionary = _night(3, 60.0, each[1])
		night["omen"] = each[0]
		runs.append(_run("leo", runs.size(), each[1], "", [_night(1, 60.0, true), night]))
	var text: String = Report.summary(runs)
	check(text.contains("  night 3, dark: 1 of 1 dawned") and text.contains("  night 3, swarm: 1 of 2 dawned"), "each omen of night 3 has a line")
	check(not text.contains("night 1,"), "a night with no omen has only its own line")


func test_the_player_reacts_to_a_bunch_late_and_aims_where_it_was() -> void:
	var reflex: Reflex = Reflex.new(1)
	check(not reflex.step(0.1, 3, Vector3.RIGHT), "no press the moment three mobs bunch up")
	var waited: float = 0.1
	while waited < 5.0 and not reflex.step(0.1, 3, Vector3.LEFT):
		waited += 0.1
	check(waited >= 0.3 and waited <= 1.2, "the press comes a moment later (after %.1f s)" % waited)
	check_eq(reflex.aim, Vector3.RIGHT, "and goes where the bunch was when it was seen")


func test_the_player_saves_the_move_for_a_bunch() -> void:
	var reflex: Reflex = Reflex.new(1)
	check(range(100).all(func(_i: int) -> bool: return not reflex.step(0.1, 2, Vector3.ZERO)), "two mobs are not worth it")
	reflex.step(0.1, 3, Vector3.ZERO)
	reflex.step(0.1, 1, Vector3.ZERO)
	check(not reflex.step(0.1, 3, Vector3.ZERO), "a bunch that broke up has to be seen again")


func test_summary_counts_moves_and_rescues_per_run() -> void:
	var busy: Dictionary = _night(1, 60.0, true)
	busy.merge({"hero_moves": 3, "sibling_moves": 1, "hero_rescues": 1, "sibling_rescues": 0})
	var lost: Dictionary = _night(2, 30.0, false)
	lost.merge({"hero_moves": 2, "sibling_moves": 0, "hero_rescues": 0, "sibling_rescues": 1})
	var text: String = Report.summary([_run("leo", 1, false, "", [busy, lost]), _run("leo", 2, true, "", [busy])])
	check(text.contains("moves a run: hero 4.0, sibling 1.0"), "signature moves, lost nights too")
	check(text.contains("rescues a run: hero 1.0, sibling 0.5"), "rescues")


func test_summary_keeps_setups_apart() -> void:
	var text: String = Report.summary([
		_run("leo", 1, true, "won", [_night(1, 60.0, true)]),
		_run("nela", 1, false, "You both went down.", [_night(1, 60.0, false)]),
	])
	check(text.contains("leo: won 1 of 1 (100%)"), "the first setup")
	check(text.contains("nela: won 0 of 1 (0%)"), "the second setup")


func _run(setup: String, seed_number: int, won: bool, reason: String, nights: Array) -> Dictionary:
	return {"setup": setup, "seed": seed_number, "won": won, "reason": reason, "nights": nights}


func _night(number: int, seconds: float, dawned: bool) -> Dictionary:
	return {"night": number, "seconds": seconds, "dawned": dawned, "fire": 100, "hero": 40, "sibling": 30,
		"planned": 4, "arrived": 4, "level": 1}
