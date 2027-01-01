extends RefCounted

## Sums up balance sim runs, one block per setup. A run is what
## balance_sim.gd prints as JSON after RUN_PREFIX: {setup, seed, won,
## reason, nights}, each night {night, seconds, dawned, fire, hero,
## sibling, level, planned, arrived}, its omen's id ("" for none), the XP
## its kills gave both heroes and the Glow Shards dropped, and how
## often each hero used their signature move and was rescued.

const RUN_PREFIX: String = "sim-run: "


## The summary of `runs`, setups in the order they first appear.
static func summary(runs: Array) -> String:
	var by_setup: Dictionary = {}
	for run in runs:
		if not by_setup.has(run["setup"]):
			by_setup[run["setup"]] = []
		(by_setup[run["setup"]] as Array).append(run)
	var lines: PackedStringArray = PackedStringArray()
	for setup in by_setup.keys():
		lines.append_array(_setup_lines(String(setup), by_setup[setup]))
	return "\n".join(lines)


static func _setup_lines(setup: String, runs: Array) -> PackedStringArray:
	var wins: int = 0
	var losses: Dictionary = {}
	var nights: Dictionary = {}
	for run in runs:
		for night in run["nights"]:
			var number: int = int(night["night"])
			if not nights.has(number):
				nights[number] = []
			(nights[number] as Array).append(night)
		if run["won"]:
			wins += 1
		else:
			var key: Array = [int(run["nights"][-1]["night"]), run["reason"]]
			losses[key] = int(losses.get(key, 0)) + 1
	var lines: PackedStringArray = PackedStringArray()
	lines.append("%s: won %d of %d (%d%%)" % [setup, wins, runs.size(), roundi(100.0 * wins / runs.size())])
	var numbers: Array = nights.keys()
	numbers.sort()
	for number in numbers:
		lines.append(_night_line("night %d" % number, nights[number]))
		lines.append_array(_omen_lines(number, nights[number]))
	lines.append("  moves a run: hero %.1f, sibling %.1f | rescues a run: hero %.1f, sibling %.1f" % [
		_per_run(runs, "hero_moves"), _per_run(runs, "sibling_moves"), _per_run(runs, "hero_rescues"), _per_run(runs, "sibling_rescues")])
	var lost: Array = losses.keys()
	lost.sort()
	for key in lost:
		lines.append("  lost on night %d: %d x %s" % [key[0], losses[key], key[1]])
	return lines


## How often `key` was counted in a run, over all its nights.
static func _per_run(runs: Array, key: String) -> float:
	var total: float = 0.0
	for run in runs:
		for night in run["nights"]:
			total += float(night.get(key, 0))
	return total / runs.size()


## One line per omen the night had in some of the runs.
static func _omen_lines(number: int, nights: Array) -> PackedStringArray:
	var by_omen: Dictionary = {}
	for night in nights:
		var omen: String = night.get("omen", "")
		if omen != "":
			if not by_omen.has(omen):
				by_omen[omen] = []
			(by_omen[omen] as Array).append(night)
	var omens: Array = by_omen.keys()
	omens.sort()
	var lines: PackedStringArray = PackedStringArray()
	for omen in omens:
		lines.append(_night_line("night %d, %s" % [number, omen], by_omen[omen]))
	return lines


## Night lengths and HP are of the nights that dawned: a lost night
## stops where it was lost.
static func _night_line(title: String, nights: Array) -> String:
	var dawned: Array = nights.filter(func(night: Dictionary) -> bool: return night["dawned"])
	var line: String = "  %s: %d of %d dawned" % [title, dawned.size(), nights.size()]
	if dawned.is_empty():
		return line
	var planned: float = 0.0
	var missed: float = 0.0
	for night in dawned:
		planned += float(night["planned"]) / dawned.size()
		missed += maxf(0.0, float(night["planned"]) - float(night["arrived"])) / dawned.size()
	line += ", %s s%s | at dawn: fire %s, hero %s, sibling %s, level %s | never arrived %.1f of %d" % [
		_mean(dawned, "seconds"), _range(dawned, "seconds"), _spread(dawned, "fire"), _spread(dawned, "hero"),
		_spread(dawned, "sibling"), _spread(dawned, "level"), missed, roundi(planned)]
	if dawned[0].has("kill_xp"):
		line += " | gave %s XP, %.1f shards" % [_mean(dawned, "kill_xp"), _per_night(dawned, "shards")]
	return line


static func _per_night(nights: Array, key: String) -> float:
	var total: float = 0.0
	for night in nights:
		total += float(night[key])
	return total / nights.size()


static func _spread(nights: Array, key: String) -> String:
	return _mean(nights, key) + _range(nights, key)


static func _mean(nights: Array, key: String) -> String:
	var total: float = 0.0
	for night in nights:
		total += float(night[key])
	return "%d" % roundi(total / nights.size())


static func _range(nights: Array, key: String) -> String:
	var values: Array = nights.map(func(night: Dictionary) -> float: return float(night[key]))
	return " (%d-%d)" % [roundi(values.min()), roundi(values.max())]
