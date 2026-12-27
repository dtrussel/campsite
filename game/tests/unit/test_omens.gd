extends "res://tests/unit/unit_test.gd"

## Which omen the run config gives each night: which nights have one, how
## they are dealt, and what a save, Continue and Again do to them.

const V2_SAVE_FIXTURE: String = "res://tests/fixtures/save_v2_day1.json"
const ALL: Array = ["dark", "stomping", "swarm", "thieves"]


func after_each() -> void:
	RunSession.forget_last_run()


func test_no_omen_on_night_1_or_the_moon_eaters_night() -> void:
	var wrong: Array = []
	for number in 50:
		for run in [_seeded(RunConfig.for_chapter(1), number), _seeded(RunConfig.for_chapter(2), number), _seeded(RunConfig.for_endless(), number)]:
			if run.omen_on(1) != null:
				wrong.append([number, 1])
			for night in range(2, run.nights_to_win + 1):
				if (run.omen_on(night) == null) != (run.chapter == 2 and not run.endless and night == 7):
					wrong.append([number, night])
	check_eq(wrong, [], "every night has an omen but night 1 and the Moon-Eater's")


func test_chapter_1_starts_with_an_easy_omen() -> void:
	var seen: Dictionary = {}
	for number in 60:
		seen[_seeded(RunConfig.for_chapter(1), number).omen_on(2).id] = true
	check_eq(_sorted(seen.keys()), ["swarm", "thieves"], "Chapter 1's night 2 is Swarm or Thieves' Night, each at times")
	seen.clear()
	for number in 60:
		seen[_seeded(RunConfig.for_chapter(1), number).omen_on(3).id] = true
	check_eq(_sorted(seen.keys()), ALL, "Chapter 1's night 3 can be any of them")
	seen.clear()
	for number in 60:
		seen[_seeded(RunConfig.for_chapter(2), number).omen_on(2).id] = true
	check_eq(_sorted(seen.keys()), ALL, "Chapter 2's night 2 can be any of them")


func test_no_omen_repeats_until_all_are_used() -> void:
	var wrong: Array = []
	for number in 50:
		var omens: Array = _omens(_seeded(RunConfig.for_endless(), number), 21)
		for deal in 5:
			if _sorted(omens.slice(deal * 4, deal * 4 + 4)) != ALL:
				wrong.append([number, "deal %d" % deal, omens])
		for i in range(1, omens.size()):
			if omens[i] == omens[i - 1]:
				wrong.append([number, "night %d repeats" % (i + 2), omens])
	check_eq(wrong, [], "each four omen nights in endless use all four, and none comes twice running")


func test_the_seed_decides_the_omens() -> void:
	var first: Array = _omens(_seeded(RunConfig.for_endless(), 5), 12)
	check_eq(_omens(_seeded(RunConfig.for_endless(), 5), 12), first, "the same seed gives the same omens")
	var others: Dictionary = {}
	for number in 10:
		others[_omens(_seeded(RunConfig.for_endless(), number), 12)] = true
	check(others.size() > 5, "other seeds give other omens")


func test_a_save_keeps_the_omens() -> void:
	var run: RunConfig = RunConfig.for_endless()
	var data: Dictionary = {"version": SaveManager.VERSION, "day": 3}
	run.write_save(data)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(data))
	check_eq(_omens(RunConfig.from_save(saved), 12), _omens(run, 12), "every later night has the same omen after a save and load")
	# Continue may be given seeds; the omens are still the save's.
	RunSession.continue_from(saved, RunConfig.for_endless(), false)
	check_eq(_omens(RunSession.config, 12), _omens(run, 12), "the given config's seeds do not change them")


## Loaded again without playing on, it has the same omens: tonight's was
## already announced.
func test_a_save_from_before_omens_always_gets_the_same_seed() -> void:
	var data: Dictionary = SaveManager.parse(FileAccess.get_file_as_string(V2_SAVE_FIXTURE))
	check(not data.has("omen_seed"), "the v2 save has no omen seed")
	var run: RunConfig = RunConfig.from_save(data)
	check(run.omen_on(2) != null, "a run from it has omens")
	check_eq(RunConfig.from_save(SaveManager.parse(FileAccess.get_file_as_string(V2_SAVE_FIXTURE))).omen_seed, run.omen_seed,
		"loaded again, it gets the same seed")
	check(run.again().omen_seed != run.omen_seed, "Again after it has a fresh one")
	var other: Dictionary = data.duplicate(true)
	other["day"] = int(data["day"]) + 1
	check(RunConfig.from_save(other).omen_seed != run.omen_seed, "another save gets another seed")
	run.write_save(data)
	check_eq(_omens(RunConfig.from_save(JSON.parse_string(JSON.stringify(data))), 12), _omens(run, 12), "saved again, it keeps them")


func test_again_deals_new_omens() -> void:
	var run: RunConfig = RunConfig.for_chapter(1)
	check(run.again().omen_seed != run.omen_seed, "Again has a fresh omen seed")


func test_an_omen_can_be_forced_or_switched_off() -> void:
	var run: RunConfig = RunConfig.for_chapter(2)
	run.omen_override = &"dark"
	check(run.omen_on(1) == null and run.omen_on(7) == null, "a forced omen leaves night 1 and the Moon-Eater's night alone")
	check_eq(_omens(run, 6), [&"dark", &"dark", &"dark", &"dark", &"dark"], "and is every other night's")
	run.omen_override = RunConfig.NO_OMEN
	check(range(1, 8).all(func(night: int) -> bool: return run.omen_on(night) == null), "switched off, no night has one")


func _seeded(run: RunConfig, number: int) -> RunConfig:
	run.omen_seed = number
	return run


## The omen ids of nights 2 to `last`.
func _omens(run: RunConfig, last: int) -> Array:
	return range(2, last + 1).map(func(night: int) -> StringName: return run.omen_on(night).id)


func _sorted(ids: Array) -> Array:
	var out: Array = ids.map(func(id: Variant) -> String: return String(id))
	out.sort()
	return out
