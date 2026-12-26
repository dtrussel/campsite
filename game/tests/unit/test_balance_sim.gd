extends "res://tests/unit/unit_test.gd"

## The balance sim's pure parts: what a prepared camp has on each night,
## and the summary of a batch of runs. The sim itself is a tuning aid and
## is not tested here.

const Prep = preload("res://tests/sim/sim_prep.gd")
const Report = preload("res://tests/sim/sim_report.gd")


func test_prepared_camp_builds_up_to_the_agreed_one_by_night_3() -> void:
	check_eq(Prep.camp_for(3), {"fences": 4, "traps": 1, "torches": 2, "tool_tier": 1}, "night 3 has the modest camp")
	for item in Prep.camp_for(3).keys():
		check(Prep.camp_for(1)[item] <= Prep.camp_for(2)[item] and Prep.camp_for(2)[item] <= Prep.camp_for(3)[item],
			"%s never go down over the days" % item)
	check(Prep.camp_for(1) != Prep.camp_for(3), "night 1 has less than night 3")
	check_eq(Prep.camp_for(6), Prep.camp_for(3), "later nights keep the modest camp")


func test_summary_counts_wins_and_says_where_runs_were_lost() -> void:
	var text: String = Report.summary([
		_run("leo", 1, true, "won", [_night(1, 60.0, true), _night(2, 80.0, true)]),
		_run("leo", 2, false, "The campfire went out.", [_night(1, 70.0, true), _night(2, 33.0, false)]),
		_run("leo", 3, false, "The campfire went out.", [_night(1, 80.0, true), _night(2, 35.0, false)]),
		_run("leo", 4, false, "You were knocked out.", [_night(1, 9.0, false)]),
	])
	check(text.contains("leo: won 1 of 4 (25%)"), "wins")
	check(text.contains("lost on night 1: 1 x You were knocked out."), "a loss on night 1")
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


func test_summary_keeps_setups_apart() -> void:
	var text: String = Report.summary([
		_run("leo", 1, true, "won", [_night(1, 60.0, true)]),
		_run("nela", 1, false, "You were knocked out.", [_night(1, 60.0, false)]),
	])
	check(text.contains("leo: won 1 of 1 (100%)"), "the first setup")
	check(text.contains("nela: won 0 of 1 (0%)"), "the second setup")


func _run(setup: String, seed_number: int, won: bool, reason: String, nights: Array) -> Dictionary:
	return {"setup": setup, "seed": seed_number, "won": won, "reason": reason, "nights": nights}


func _night(number: int, seconds: float, dawned: bool) -> Dictionary:
	return {"night": number, "seconds": seconds, "dawned": dawned, "fire": 100, "hero": 40, "sibling": 30,
		"planned": 4, "arrived": 4, "level": 1}
