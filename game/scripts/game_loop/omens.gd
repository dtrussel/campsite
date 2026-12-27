class_name Omens
extends RefCounted

## Omens
##
## Every OmenDefinition under res://resources/omens/ and how they are
## dealt over a run's nights: like cards, all of them once before any
## comes again, and never the same one twice running.

const OMENS_DIR: String = "res://resources/omens/"

static var _definitions: Array[OmenDefinition] = []
static var _plain: OmenDefinition = null


## Every omen, in a fixed order (by file name).
static func definitions() -> Array[OmenDefinition]:
	if _definitions.is_empty():
		for res in DefinitionLoader.load_all(OMENS_DIR):
			if res is OmenDefinition:
				_definitions.append(res as OmenDefinition)
		_definitions.sort_custom(func(a: OmenDefinition, b: OmenDefinition) -> bool:
			return a.resource_path < b.resource_path)
	return _definitions


## The omen with `id`, or null.
static func get_omen(id: StringName) -> OmenDefinition:
	for omen in definitions():
		if omen.id == id:
			return omen
	return null


## What a night without an omen has: its numbers change nothing, and its id
## is RunConfig.NO_OMEN. Never dealt, and not among definitions().
static func plain() -> OmenDefinition:
	if _plain == null:
		_plain = OmenDefinition.new()
		_plain.id = RunConfig.NO_OMEN
	return _plain


## The first `count` omens `omen_seed` deals. With `easy_start` the very
## first is one that may open Chapter 1.
static func deal(omen_seed: int, count: int, easy_start: bool) -> Array[OmenDefinition]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = omen_seed
	var dealt: Array[OmenDefinition] = []
	while dealt.size() < count and not definitions().is_empty():
		var left: Array[OmenDefinition] = definitions().duplicate()
		while not left.is_empty():
			var fitting: Array[OmenDefinition] = left.filter(func(omen: OmenDefinition) -> bool:
				return omen.opens_chapter_1 or not easy_start if dealt.is_empty() else omen != dealt[-1])
			if fitting.is_empty():
				fitting = left
			var omen: OmenDefinition = fitting[rng.randi_range(0, fitting.size() - 1)]
			dealt.append(omen)
			left.erase(omen)
	return dealt.slice(0, count)
