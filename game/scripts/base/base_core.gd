class_name BaseCore
extends StaticBody3D

## BaseCore
##
## Heart of the camp. Mobs prefer this as their final target. When HP
## reaches zero, the campsite is considered lost. Phase 0 left the
## campfire as a visual-only object; this script wires up health and
## the matching signals. No bar floats over it: the HUD's top strip shows
## its health.
##
## It holds the camp rank: each rank gives it more health and a look of
## its own. A saving system: its HP and rank go in the save file under
## "campfire".

signal damaged(new_hp: int)
## Whenever the HP or its maximum changes: hit, repaired, loaded, reset or
## raised in rank.
signal health_changed(new_hp: int, new_max_hp: int)
signal destroyed
## The player raised the camp rank to `rank` (not when a save brings it).
signal rank_raised(rank: int)

const MAX_RANK: int = 3
## What lies round the fire at each rank.
const RANK_LOOKS: Array[PackedScene] = [
	null, preload("res://assets/custom/stone_ring.glb"), preload("res://assets/custom/hearth_ring.glb"),
]

## Maximum HP at each rank, from rank 1.
@export var rank_hp: Array[int] = [150, 175, 225]
## HP restored by one hammer tap or one "Feed the fire".
@export var repair_per_tap: int = 20

## The camp rank, 1 to MAX_RANK. It never drops during a run.
var rank: int = 1
var max_hp: int = 0
var current_hp: int = 0
var is_destroyed: bool = false
var _last_logged_quarter: int = 4
var _look: Node3D = null


func _ready() -> void:
	add_to_group(Repair.GROUP)
	_set_rank(1)
	current_hp = max_hp


func take_damage(amount: int, _source: Node = null) -> void:
	if amount <= 0 or is_destroyed:
		return
	current_hp = max(0, current_hp - amount)
	damaged.emit(current_hp)
	health_changed.emit(current_hp, max_hp)
	Fx.flash(self)
	AudioManager.play_sfx(&"camp_hit", global_position)
	_log_quarters()
	if current_hp == 0:
		is_destroyed = true
		destroyed.emit()


## {"campfire": {"hp", "rank"}} for the save file.
func save_state() -> Dictionary:
	return {"campfire": {"hp": current_hp, "rank": rank}}


## Sets the saved rank and HP (at least 1), told to the top strip at
## once. A save from before camp ranks had every building on offer, so it
## goes on at the highest rank. A save without a campfire leaves it as it
## is.
func load_state(data: Dictionary) -> void:
	var saved: Variant = data.get("campfire")
	if not saved is Dictionary:
		return
	_set_rank(clampi(int((saved as Dictionary).get("rank", MAX_RANK)), 1, MAX_RANK))
	current_hp = clampi(int((saved as Dictionary).get("hp", max_hp)), 1, max_hp)
	health_changed.emit(current_hp, max_hp)


## A fresh campfire: rank 1, full HP, lit.
func reset() -> void:
	_set_rank(1)
	current_hp = max_hp
	is_destroyed = false
	_last_logged_quarter = 4
	health_changed.emit(current_hp, max_hp)


func _log_quarters() -> void:
	var quarter: int = int(ceil(float(current_hp) / float(max_hp) * 4.0))
	if quarter < _last_logged_quarter:
		_last_logged_quarter = quarter
		PlaytestLog.write("campfire_hp %d/%d day=%d" % [current_hp, max_hp, TimeManager.day_number])


func get_max_hp() -> int:
	return max_hp


func get_missing_hp() -> int:
	return 0 if is_destroyed else maxi(0, max_hp - current_hp)


func repair(amount: int) -> void:
	if amount <= 0 or is_destroyed:
		return
	current_hp = min(max_hp, current_hp + amount)
	health_changed.emit(current_hp, max_hp)


## Raises the camp by one rank: a tougher campfire, healed fully.
func raise_rank() -> void:
	if rank >= MAX_RANK or is_destroyed:
		return
	_set_rank(rank + 1)
	current_hp = max_hp
	_look.scale = Vector3(0.2, 0.2, 0.2)
	var tween: Tween = create_tween()
	tween.tween_property(_look, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.burst(&"level_up", global_position)
	health_changed.emit(current_hp, max_hp)
	rank_raised.emit(rank)
	PlaytestLog.write("camp_rank rank=%d day=%d" % [rank, TimeManager.day_number])


## What lies round the fire at `of_rank`, or null.
static func look_of(of_rank: int) -> Node3D:
	if RANK_LOOKS[of_rank - 1] == null:
		return null
	var look: Node3D = RANK_LOOKS[of_rank - 1].instantiate() as Node3D
	Stylize.apply(look, "prop")
	return look


func _set_rank(to: int) -> void:
	rank = to
	max_hp = rank_hp[rank - 1]
	if _look != null:
		_look.queue_free()
	_look = look_of(rank)
	if _look != null:
		add_child(_look)
