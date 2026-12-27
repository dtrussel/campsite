class_name WavePush
extends RefCounted

## WavePush
##
## One group of mobs within a night's wave: which mobs, from which one or
## two sides, and by when it starts. The mob spawner plans a night as a
## list of these (MobSpawner.plan_night) and then plays them.


## One mob of a push and the side it comes from.
class Arrival:
	var definition: MobDefinition
	var side: StringName = &""
	## Whether it may drop its loot when beaten.
	var carries_loot: bool = true

	func _init(definition_: MobDefinition) -> void:
		definition = definition_


## The mobs in the order they come.
var arrivals: Array[Arrival] = []
## The sides they come from (the spawner's Marker3D names), one or two;
## none when they come from anywhere, unannounced (the Moon-Eater's
## night).
var sides: Array[StringName] = []
## Seconds into the night by which the push starts, however the one
## before it is going. It starts sooner when that one is beaten.
var starts_by: float = 0.0


## Takes `mobs`, which come from `from_sides` in turn.
func _init(mobs: Array[MobDefinition], from_sides: Array[StringName], latest_start: float) -> void:
	sides = from_sides
	starts_by = latest_start
	for mob in mobs:
		arrivals.append(Arrival.new(mob))
	_share_out_sides()


## Puts `late` (mobs of the push before that have not come yet) in front:
## they come with this push, from its sides.
func take_over(late: Array[Arrival]) -> void:
	arrivals = late + arrivals
	_share_out_sides()


## The mobs come from the push's sides in turn.
func _share_out_sides() -> void:
	for i in arrivals.size():
		arrivals[i].side = sides[i % sides.size()] if not sides.is_empty() else &""


## Cuts `wave` into `count` pushes, in order; the last ones get the mobs
## left over. `rng` picks each push's one or two of `all_sides`, at least
## `least_sides` of them. The
## first starts by `first_start`, each other one by `gap` later.
static func split(wave: Array[MobDefinition], count: int, all_sides: Array[StringName],
		least_sides: int, rng: RandomNumberGenerator, first_start: float, gap: float) -> Array[WavePush]:
	var pushes: Array[WavePush] = []
	count = mini(count, wave.size())
	for i in count:
		var mobs: Array[MobDefinition] = wave.slice(i * wave.size() / count, (i + 1) * wave.size() / count)
		pushes.append(WavePush.new(mobs, _pick_sides(all_sides, least_sides, mobs.size(), rng), first_start + gap * i))
	return pushes


## `least` to two of `all_sides`, never more than there are mobs to come.
static func _pick_sides(all_sides: Array[StringName], least: int, mob_count: int, rng: RandomNumberGenerator) -> Array[StringName]:
	var left: Array[StringName] = all_sides.duplicate()
	var picked: Array[StringName] = []
	for i in mini(rng.randi_range(least, 2), mini(mob_count, left.size())):
		picked.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
	return picked
