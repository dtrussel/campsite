class_name MobSpawner
extends Node3D

## MobSpawner
##
## Lives in the world scene. On TimeManager.night_started, plays the
## night's wave. Stops if BaseCore is destroyed.
##
## Planning is apart from spawning. `build_wave(night)` says which mobs
## come: `get_wave_size()` imps with `get_heavy_count()` heavy mobs
## (Bramble Beasts) mixed into its second half and `get_sneak_count()`
## thieves (Mushroom Gremlins) in its first half. `plan_night(night)`
## cuts that into pushes (WavePush), each from one or two sides, which
## are this node's Marker3D children. Each push is warned of
## (`push_warned`), then its mobs come one by one while there is room
## under mob_cap. The next one starts `breather_seconds` after they are
## all beaten, or by its own `starts_by` if they are not. Mobs that still
## wait for room when it is warned of come with it, from its sides, so
## the marked sides are always the ones to watch. The last one beaten ends
## the night.
##
## The numbers live here only: the world scene sets the mobs, no numbers.
##
## Nights 1 to 3 are Chapter 1's. From night 4 each night presses the camp
## harder up to night 6, and then stays as it is: the mobs are tougher,
## quicker and bite the campfire harder (strength_on), and the pushes
## follow closer on each other. Not on the Moon-Eater's night.
##
## The night's omen (the run config's) changes the counts and the imps'
## HP; its own numbers are in its OmenDefinition.
##
## Chapter 2's last night is the Moon-Eater with a small
## escort, its eyes watch from the treeline the nights before, and it
## summons imp packs through summon() (never past mob_cap).
## Endless: each night past nights_to_win gives mobs
## `endless_hp_per_night` more HP and turns one imp into a heavy and one
## into a thief, so the tough ones take a growing share of the wave.

signal wave_started(night_number: int, mob_count: int)
signal wave_ended
## A push comes in `seconds`, from `points` (where its mobs will rise).
signal push_warned(points: Array[Vector3], seconds: float)
signal mob_spawned(mob: Node3D, definition: MobDefinition)

@export var mob_definition: MobDefinition
## Mobs per night, indexed by night - 1. Nights past the end of the
## list reuse the last entry plus per_night_extra for each extra night.
@export var wave_sizes: PackedInt32Array = PackedInt32Array([4, 9, 28])
@export var per_night_extra: int = 2
## Heavy mobs per night (index = night - 1); nights past the list add
## heavy_per_night_extra each.
@export var heavy_definition: MobDefinition
@export var heavy_counts: PackedInt32Array = PackedInt32Array([0, 1, 5])
@export var heavy_per_night_extra: int = 1
## Thieves (Mushroom Gremlins) per night, mixed into the
## first half so they sneak in while the imps keep the kids busy.
@export var sneak_definition: MobDefinition
@export var sneak_counts: PackedInt32Array = PackedInt32Array([0, 1, 1])
@export var sneak_per_night_extra: int = 1
## The Moon-Eater: the last night of Chapter 2 is the boss
## and `boss_escort` imps; from `eyes_from_night` its eyes watch from
## the treeline. It rises at the spawn point named `boss_spawn_point`.
@export var boss_definition: MobDefinition
@export var boss_escort: int = 4
@export var eyes_from_night: int = 5
@export var boss_spawn_point: StringName = &"SpawnPointN"
## It rises this many seconds into its night, and its escort follows one
## at a time.
@export var boss_delay_seconds: float = 2.0
@export var boss_interval_seconds: float = 2.5
## Endless: extra HP per night past nights_to_win (0.1 = +10% each).
@export var endless_hp_per_night: float = 0.1
## The most mobs on the field: a push's mobs wait for room, and summons
## bring no more than fit.
@export var mob_cap: int = 14
@export_group("Later nights")
## Factors on the mobs' numbers per night (index = night - 1; later nights
## reuse the last): HP, speed, and damage to the campfire and to heroes.
## Tougher mobs get to bite more often, so each bite hurts a hero less.
## Thieves, who bite nobody, stay as they are and can be caught.
@export var hp_factors: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.4, 2.5, 3.8])
@export var speed_factors: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.2, 1.4, 1.6])
@export var campfire_damage_factors: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 2.0, 2.75, 3.5])
@export var hero_damage_factors: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 0.8, 0.6, 0.45])
@export_group("Pushes")
## Pushes per night (index = night - 1); later nights reuse the last.
@export var push_counts: PackedInt32Array = PackedInt32Array([2, 3])
## The fewest sides each push of a night comes from (index = night - 1;
## later nights reuse the last), never more than two. With 2, one hero
## cannot meet the whole push, so what is built has to hold the other side.
@export var least_push_sides: PackedInt32Array = PackedInt32Array([1, 1, 2])
## The first push starts this many seconds into the night, and each other
## one at most this much (`push_gap_seconds`, index = night - 1; later
## nights reuse the last) after the latest start of the one before. The
## night lasts 120 s, so the last must leave time to fight.
@export var first_push_seconds: float = 7.0
@export var push_gap_seconds: PackedFloat32Array = PackedFloat32Array([38.0, 38.0, 38.0, 30.0, 25.0, 20.0])
## A beaten push is followed by the next one this much later (unless its
## latest start comes first), per night as above. Not under
## `warning_seconds`, or the warning would be cut short.
@export var breather_seconds: PackedFloat32Array = PackedFloat32Array([12.0, 12.0, 12.0, 6.0, 5.0])
## Each push is warned of this long before it starts.
@export var warning_seconds: float = 5.0
## Mobs of one push come this far apart.
@export var mob_interval_seconds: float = 0.5

var _spawn_points: Array[Marker3D] = []
var _alive_mobs: Array[Node] = []
var _wave_active: bool = false
var _remaining_to_spawn: int = 0
## Seconds into the night.
var _clock: float = 0.0
## The night's pushes still to start, and when the first of them does.
var _pushes: Array[WavePush] = []
var _push_at: float = 0.0
var _push_warned: bool = false
## The mobs of the pushes that have started, still to come.
var _arriving: Array[WavePush.Arrival] = []
var _next_spawn_in: float = 0.0
var _base_destroyed: bool = false
var _eyes: Node3D = null


func _ready() -> void:
	add_to_group("mob_spawner")
	for child in get_children():
		if child is Marker3D:
			_spawn_points.append(child)
	if _spawn_points.is_empty():
		push_warning("MobSpawner has no Marker3D children; using own position")
	if TimeManager and not TimeManager.night_started.is_connected(_on_night_started):
		TimeManager.night_started.connect(_on_night_started)
	if TimeManager and not TimeManager.dawn_started.is_connected(_on_dawn_started):
		TimeManager.dawn_started.connect(_on_dawn_started)
	# Connect to base core's destroyed signal once it's available.
	call_deferred("_connect_to_base_core")


func _process(delta: float) -> void:
	if not _wave_active:
		return
	if _base_destroyed:
		return
	_clock += delta
	_next_spawn_in -= delta
	if not _pushes.is_empty():
		_step_push()
	if not _arriving.is_empty():
		if _next_spawn_in <= 0.0 and _room_for_mobs() > 0:
			_spawn_next()
		return
	_alive_mobs = _alive_mobs.filter(func(m): return m != null and is_instance_valid(m))
	if not _alive_mobs.is_empty():
		return
	if not _pushes.is_empty():
		# All beaten so far. Later frames only ask for a later start, so
		# the first one's stands.
		_push_at = minf(_push_at, _clock + breather_on(TimeManager.day_number))
		return
	_end_wave()
	# Whole wave defeated: dawn comes early (roadmap Phase 5 rule).
	if TimeManager.is_night():
		TimeManager.skip_phase()


## Warns of the next push, which takes over any mobs still waiting to
## come, then starts it.
func _step_push() -> void:
	var push: WavePush = _pushes[0]
	if not _push_warned and _clock >= _push_at - warning_seconds and not push.sides.is_empty():
		_push_warned = true
		push.take_over(_arriving)
		_arriving.clear()
		var points: Array[Vector3] = []
		for side in push.sides:
			points.append(_side_position(side))
		PlaytestLog.write("push_warned sides=%s mobs=%d" % [push.sides, push.arrivals.size()])
		push_warned.emit(points, _push_at - _clock)
	if _clock >= _push_at:
		_arriving = push.arrivals
		_pushes.pop_front()
		_line_up_next_push()


func _line_up_next_push() -> void:
	_push_warned = false
	if not _pushes.is_empty():
		_push_at = _pushes[0].starts_by


func _spawn_next() -> void:
	var arrival: WavePush.Arrival = _arriving.pop_front()
	_spawn_one(arrival.definition, arrival.side, arrival.carries_loot)
	_remaining_to_spawn -= 1
	_next_spawn_in = boss_interval_seconds if is_boss_night(TimeManager.day_number) else mob_interval_seconds


## Nothing more of the wave comes.
func _drop_waiting() -> void:
	_pushes.clear()
	_arriving.clear()
	_remaining_to_spawn = 0


func _on_night_started(day_number: int) -> void:
	if _base_destroyed or mob_definition == null:
		return
	_wave_active = true
	_clock = 0.0
	_next_spawn_in = 0.0
	_arriving.clear()
	_pushes = plan_night(day_number)
	_line_up_next_push()
	_remaining_to_spawn = 0
	for push in _pushes:
		_remaining_to_spawn += push.arrivals.size()
	_alive_mobs.clear()
	PlaytestLog.write("wave_started night=%d mobs=%d omen=%s" % [day_number, _remaining_to_spawn,
		RunSession.config.omen_effects(day_number).id])
	wave_started.emit(day_number, _remaining_to_spawn)
	if is_eyes_night(day_number):
		_show_eyes()


## The night the Moon-Eater comes (the run config's).
func is_boss_night(night: int) -> bool:
	return boss_definition != null and RunSession.config.is_moon_eater_night(night)


## Whether its eyes watch from the treeline on `night`: from
## eyes_from_night until its own night, in a run with a Moon-Eater.
func is_eyes_night(night: int) -> bool:
	var run: RunConfig = RunSession.config
	return boss_definition != null and run.has_moon_eater() \
		and night >= eyes_from_night and night < run.nights_to_win


func _show_eyes() -> void:
	var parent: Node = get_tree().current_scene
	if parent == null:
		return
	_eyes = MoonEaterEyes.new()
	parent.add_child(_eyes)
	_eyes.global_position = _boss_point() * 1.25 + Vector3(0, MoonEaterEyes.HEIGHT, 0)


func _boss_point() -> Vector3:
	return _side_position(boss_spawn_point)


## Imps on a night, as its omen has it.
func get_wave_size(night: int) -> int:
	return roundi(_plain_imps(night) * RunSession.config.omen_effects(night).imp_count_factor)


## Imps on a night without its omen (in endless, less the ones turned
## into heavies and thieves).
func _plain_imps(night: int) -> int:
	if wave_sizes.is_empty():
		return 3
	var index: int = night - 1
	var imps: int
	if index < wave_sizes.size():
		imps = wave_sizes[max(0, index)]
	else:
		imps = wave_sizes[wave_sizes.size() - 1] + per_night_extra * (index - wave_sizes.size() + 1)
	return maxi(0, imps - _endless_bonus(heavy_definition, night) - _endless_bonus(sneak_definition, night))


func get_heavy_count(night: int) -> int:
	if heavy_definition == null:
		return 0
	return _count_for(heavy_counts, heavy_per_night_extra, night) + _endless_bonus(heavy_definition, night) \
		+ RunSession.config.omen_effects(night).extra_beasts


func get_sneak_count(night: int) -> int:
	if sneak_definition == null:
		return 0
	return _count_for(sneak_counts, sneak_per_night_extra, night) + _endless_bonus(sneak_definition, night) \
		+ RunSession.config.omen_effects(night).extra_thieves


## Nights past the story's last in an endless run (0 otherwise).
func endless_nights_past(night: int) -> int:
	return RunSession.config.nights_past_story(night)


## What `night` makes of a `definition`'s numbers: those of the later
## nights, more HP past the story in endless, and for an imp what the omen
## makes of its HP.
func strength_on(night: int, definition: MobDefinition) -> MobStrength:
	var strength: MobStrength = MobStrength.new()
	var is_thief: bool = definition != null and definition.steals_resources
	if not is_thief and not is_boss_night(night):
		strength.hp = _of_night(hp_factors, night)
		strength.speed = _of_night(speed_factors, night)
		strength.campfire_damage = _of_night(campfire_damage_factors, night)
		strength.hero_damage = _of_night(hero_damage_factors, night)
	strength.hp *= 1.0 + endless_hp_per_night * endless_nights_past(night)
	if definition != null and definition == mob_definition:
		strength.hp *= RunSession.config.omen_effects(night).imp_hp_factor
	return strength


## Seconds from a beaten push to the next on `night`.
func breather_on(night: int) -> float:
	return _of_night(breather_seconds, night)


## The entry for `night` of a list by night; past its end, the last.
static func _of_night(by_night: PackedFloat32Array, night: int) -> float:
	return by_night[clampi(night - 1, 0, by_night.size() - 1)]


## Imps turned into one `definition` each (heavy or thief) in endless:
## one a night past the story, if that kind is set.
func _endless_bonus(definition: MobDefinition, night: int) -> int:
	return endless_nights_past(night) if definition != null else 0


func _count_for(counts: PackedInt32Array, extra: int, night: int) -> int:
	if counts.is_empty():
		return 0
	var index: int = night - 1
	if index < counts.size():
		return counts[max(0, index)]
	return counts[counts.size() - 1] + extra * (index - counts.size() + 1)


## A night's wave as the pushes it arrives in: `build_wave`'s mobs, cut
## up in order, with sides from the run config's seed, so asking again
## gives the same plan. The Moon-Eater's night is one group from any
## side, with no warning.
func plan_night(night: int) -> Array[WavePush]:
	var wave: Array[MobDefinition] = build_wave(night)
	if is_boss_night(night):
		return [WavePush.new(wave, [], boss_delay_seconds)]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([RunSession.config.wave_seed, night])
	var count: int = push_counts[clampi(night - 1, 0, push_counts.size() - 1)]
	var least_sides: int = least_push_sides[clampi(night - 1, 0, least_push_sides.size() - 1)]
	var pushes: Array[WavePush] = WavePush.split(wave, count, _sides(), least_sides, rng,
		first_push_seconds, _of_night(push_gap_seconds, night))
	_share_out_loot(pushes, _plain_imps(night))
	return pushes


## Lets only `count` of the imps in `pushes` drop loot, spread evenly over
## the night, so an omen's extra imps bring no extra Glow Shards.
func _share_out_loot(pushes: Array[WavePush], count: int) -> void:
	var imps: Array[WavePush.Arrival] = []
	for push in pushes:
		for arrival in push.arrivals:
			if arrival.definition == mob_definition:
				imps.append(arrival)
	if imps.size() <= count:
		return
	for i in imps.size():
		imps[i].carries_loot = (i + 1) * count / imps.size() > i * count / imps.size()


## The sides mobs come from: the names of the Marker3D children.
func _sides() -> Array[StringName]:
	var sides: Array[StringName] = []
	for child in get_children():
		if child is Marker3D:
			sides.append(child.name)
	return sides


## The mobs of a night in the order they come: imps first, heavies spread through the
## second half, so the camp gets a few easy imps before the big one.
func build_wave(night: int) -> Array[MobDefinition]:
	var wave: Array[MobDefinition] = []
	if is_boss_night(night):
		wave.append(boss_definition)
		for i in boss_escort:
			wave.append(mob_definition)
		return wave
	for i in get_wave_size(night):
		wave.append(mob_definition)
	var heavies: int = get_heavy_count(night)
	# Placed by the size the wave will have, so that however many heavies
	# there are, the first comes no earlier than halfway.
	var total: int = wave.size() + heavies
	for k in heavies:
		wave.insert(mini(total / 2 + k * (total - total / 2) / heavies, wave.size()), heavy_definition)
	var sneaks: int = get_sneak_count(night)
	for k in sneaks:
		var at_sneak: int = 1 + int(float(k) * wave.size() / float(sneaks * 2))
		wave.insert(clampi(at_sneak, 0, wave.size()), sneak_definition)
	return wave


func _on_dawn_started(_day_number: int) -> void:
	if _eyes != null and is_instance_valid(_eyes):
		_eyes.call("leave")
	_eyes = null
	if not _wave_active:
		return
	# Cleanup: free any leftover mobs at dawn so day starts fresh.
	for mob in _alive_mobs:
		if mob != null and is_instance_valid(mob):
			mob.queue_free()
	_alive_mobs.clear()
	_drop_waiting()
	_end_wave()


## Brings one `definition` in from `side`, or from any side for &"".
func _spawn_one(definition: MobDefinition, side: StringName = &"", carries_loot: bool = true) -> void:
	if definition == null or definition.get_scene() == null:
		return
	var parent: Node = get_tree().current_scene
	if parent == null:
		return
	var instance: Node = definition.get_scene().instantiate()
	if instance is Mob:
		(instance as Mob).strength = strength_on(TimeManager.day_number, definition)
		(instance as Mob).carries_loot = carries_loot
	var mob: Node3D = instance as Node3D
	if mob == null:
		instance.queue_free()
		return
	parent.add_child(mob)
	mob.global_position = _boss_point() if definition.is_boss else _side_position(side)
	_alive_mobs.append(mob)
	mob_spawned.emit(mob, definition)
	if instance.has_signal("defeated"):
		instance.defeated.connect(_on_mob_defeated)
	if instance is BossController:
		# Calmed: the moon is back, so no more of its escort comes.
		(instance as BossController).calmed.connect(func(_boss: Node3D) -> void: _drop_waiting())


## The Moon-Eater's summons: up to `count` of `definition`
## from random lanes, never past mob_cap. They count toward the wave.
## Returns how many came.
func summon(definition: MobDefinition, count: int) -> int:
	if _base_destroyed:
		return 0
	var came: int = 0
	for i in mini(count, _room_for_mobs()):
		_spawn_one(definition)
		came += 1
	return came


## How many more mobs may come onto the field.
func _room_for_mobs() -> int:
	return mob_cap - get_tree().get_nodes_in_group("mobs").size()


func _side_position(side: StringName) -> Vector3:
	var point: Marker3D = get_node_or_null(NodePath(String(side))) as Marker3D if side != &"" else null
	return point.global_position if point != null else _pick_spawn_position()


func _pick_spawn_position() -> Vector3:
	if _spawn_points.is_empty():
		return global_position
	var point: Marker3D = _spawn_points[randi() % _spawn_points.size()]
	return point.global_position


func _on_mob_defeated(mob: Node) -> void:
	_alive_mobs.erase(mob)


func _end_wave() -> void:
	if not _wave_active:
		return
	_wave_active = false
	PlaytestLog.write("wave_ended")
	wave_ended.emit()


func _connect_to_base_core() -> void:
	var nodes: Array = get_tree().get_nodes_in_group("base_core")
	for node in nodes:
		if node.has_signal("destroyed") and not node.destroyed.is_connected(_on_base_destroyed):
			node.destroyed.connect(_on_base_destroyed)


func _on_base_destroyed() -> void:
	_base_destroyed = true
	for mob in _alive_mobs:
		if mob != null and is_instance_valid(mob):
			mob.queue_free()
	_alive_mobs.clear()
	_drop_waiting()
	_end_wave()
