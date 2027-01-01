extends RefCounted

## The validator's checks on what buildings can become, tried first on
## made-up buildings with one mistake each, so a check that lets a mistake
## through is caught too.


## What is wrong with the upgrades in the data. `item_ids` are the known
## items.
func problems(item_ids: Array) -> PackedStringArray:
	ResourceManager.reset()  # the stash holds what it does with no crate
	var out: PackedStringArray = _missed_mistakes(item_ids)
	out.append_array(_problems_in(BuildManager.get_all_definitions(), item_ids))
	return out


func _problems_in(buildings: Array[BuildingDefinition], item_ids: Array) -> PackedStringArray:
	var by_id: Dictionary = {}
	for building in buildings:
		by_id[building.id] = building
	var out: PackedStringArray = []
	var made: Dictionary = {}
	for building in buildings:
		for option in building.upgrades:
			var what: String = "%s's upgrade to '%s'" % [building.id, option.becomes if option != null else &"nothing"]
			if option == null or not by_id.has(option.becomes):
				out.append("%s: no such building" % what)
				continue
			if made.get(building.id, []).has(option.becomes):
				out.append("%s is listed twice" % what)
			made.get_or_add(building.id, []).append(option.becomes)
			if option.needs_camp_rank < 1 or option.needs_camp_rank > BaseCore.MAX_RANK:
				out.append("%s needs camp rank %d; there are ranks 1 to %d" % [what, option.needs_camp_rank, BaseCore.MAX_RANK])
			if option.effect == "":
				out.append("%s does not say what gets better" % what)
			_check_cost(option, building, by_id[option.becomes], item_ids, what, out)
	for building in buildings:
		if _leads_to(building.id, building.id, made, []):
			out.append("%s's upgrades lead in a circle" % building.id)
		if not building.in_build_bar and not made.values().any(func(ids: Array) -> bool: return ids.has(building.id)):
			out.append("%s is not in the build bar, and nothing becomes it" % building.id)
	return out


func _check_cost(option: UpgradeOption, from: BuildingDefinition, to: BuildingDefinition, item_ids: Array,
		what: String, out: PackedStringArray) -> void:
	# The result's own cost has its items checked with its building.
	var cost: Dictionary = option.cost if not option.cost.is_empty() else to.cost
	var is_free: bool = option.cost.is_empty()
	for id in cost:
		var amount: int = int(cost[id])
		is_free = is_free and amount <= int(from.cost.get(id, 0))
		if not item_ids.has(StringName(id)):
			out.append("%s costs unknown item '%s'" % [what, id])
		elif amount <= 0:
			out.append("%s has a non-positive amount of %s" % [what, id])
		elif amount > ResourceManager.get_cap(StringName(id)):
			out.append("%s costs %d %s, more than a stash holds (%d)" % [what, amount, id, ResourceManager.get_cap(StringName(id))])
	if is_free:
		out.append("%s costs nothing" % what)


func _leads_to(from: StringName, goal: StringName, made: Dictionary, seen: Array) -> bool:
	for next: StringName in made.get(from, []):
		if next == goal:
			return true
		if not seen.has(next):
			seen.append(next)
			if _leads_to(next, goal, made, seen):
				return true
	return false


## The mistakes the checks above do not catch, and a sound upgrade they
## turn down.
func _missed_mistakes(item_ids: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	var a: BuildingDefinition = _probe(&"a")
	var b: BuildingDefinition = _probe(&"b")
	a.upgrades = [_option(&"b", {&"wood": 20})]
	var sound: PackedStringArray = _problems_in([a, b], item_ids)
	if not sound.is_empty():
		out.append("the upgrade checks turn down a sound upgrade: %s" % ", ".join(sound))
	_expect("no such building", [_option(&"nowhere", {&"wood": 1})], [], item_ids, out)
	_expect("lead in a circle", [_option(&"b", {&"wood": 1})], [_option(&"a", {&"wood": 1})], item_ids, out)
	_expect("unknown item", [_option(&"b", {&"no_such_item": 1})], [], item_ids, out)
	_expect("more than a stash holds", [_option(&"b", {&"wood": 21})], [], item_ids, out)
	return out


func _expect(problem: String, from_a: Array[UpgradeOption], from_b: Array[UpgradeOption], item_ids: Array,
		out: PackedStringArray) -> void:
	var a: BuildingDefinition = _probe(&"a")
	var b: BuildingDefinition = _probe(&"b")
	a.upgrades = from_a
	b.upgrades = from_b
	if not "\n".join(_problems_in([a, b], item_ids)).contains(problem):
		out.append("the upgrade checks let a mistake through: %s" % problem)


func _probe(id: StringName) -> BuildingDefinition:
	var building: BuildingDefinition = BuildingDefinition.new()
	building.id = id
	building.cost = {&"wood": 1}
	return building


func _option(becomes: StringName, cost: Dictionary) -> UpgradeOption:
	var option: UpgradeOption = UpgradeOption.new()
	option.becomes = becomes
	option.cost = cost
	option.effect = "Better"
	return option
