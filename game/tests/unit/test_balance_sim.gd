extends "res://tests/unit/unit_test.gd"

## The balance sim's pure parts: what a prepared camp has on each night,
## when its player presses Space, and the summary of a batch of runs. The sim itself is a tuning aid and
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
