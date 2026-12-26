class_name Rescue
extends Node

## Rescue
##
## The rescue rules (GLOSSARY: Down, Rescue). A downed hero is helped up
## by the other one, who only has to stay beside them for a while: once a
## night for each hero, given back at dawn. While the player's hero is
## down and nobody is helping, a countdown runs. `lost` says that no
## rescue can come any more, and GameManager ends the run. Dawn gets
## whoever is still down up.
##
## One node in the camp (Main adds it). It owns when a rescue counts, not
## how anyone gets there: each role walks its own hero over
## (`target_of`), and the HUD draws `seconds_left` and `progress`.
## A bandage is not a rescue and does not use one up.

## The player's hero is down and no rescue can come; `reason` says why.
signal lost(reason: String)
## `hero` was helped up by the other one.
signal rescued(hero: Hero)

const GROUP: StringName = &"rescue"
const LOST_BOTH_DOWN: String = "You both went down."
const LOST_ALREADY_RESCUED: String = "You went down twice in one night."
const LOST_TOO_LATE: String = "Help did not come in time."

## Seconds beside a downed hero to get them up.
@export var rescue_seconds: float = 3.0
## Seconds the player's hero waits for a rescue to start.
@export var wait_seconds: float = 20.0
## The share of max HP a rescued hero gets up with.
@export_range(0.0, 1.0) var hp_share: float = 0.4
## Seconds a rescued hero cannot be hurt.
@export var safe_seconds: float = 2.0
## How close (m, on the ground) counts as beside.
@export var reach: float = 1.5

var _used: Dictionary = {}  # Hero -> true once rescued tonight
var _helped: Dictionary = {}  # Hero -> seconds of the rescue under way
var _waited: float = 0.0


## The camp's Rescue, or null outside a camp.
static func find(tree: SceneTree) -> Rescue:
	return tree.get_first_node_in_group(GROUP) as Rescue if tree != null else null


## The downed hero `rescuer` can help up now, or null.
static func target_of(rescuer: Hero) -> Hero:
	var rescue: Rescue = find(rescuer.get_tree())
	var other: Hero = Party.other(rescuer)
	return other if rescue != null and rescue.can_rescue(other) else null


## The downed hero `rescuer` is helping up now (beside them), or null.
static func helping(rescuer: Hero) -> Hero:
	var fallen: Hero = target_of(rescuer)
	return fallen if fallen != null and find(rescuer.get_tree()).is_beside(rescuer, fallen) else null


func _ready() -> void:
	add_to_group(GROUP)
	for hero in Party.heroes():
		hero.down_changed.connect(_on_down_changed.bind(hero))
	TimeManager.dawn_started.connect(_on_dawn_started)


## Whether `hero` is down and the other one can still get them up tonight.
func can_rescue(hero: Hero) -> bool:
	if hero == null or not hero.is_down() or _used.has(hero):
		return false
	var other: Hero = Party.other(hero)
	return other != null and not other.is_down()


func is_beside(rescuer: Hero, fallen: Hero) -> bool:
	var apart: Vector3 = rescuer.global_position - fallen.global_position
	return Vector2(apart.x, apart.z).length() <= reach


## Whether `hero` is being helped up right now.
func is_under_way(hero: Hero) -> bool:
	return can_rescue(hero) and is_beside(Party.other(hero), hero)


## How far `hero`'s rescue has got: 0 (nobody beside them) to 1 (up).
func progress(hero: Hero) -> float:
	return clampf(float(_helped.get(hero, 0.0)) / maxf(rescue_seconds, 0.01), 0.0, 1.0)


## Seconds the player's hero can still wait for a rescue to start.
func seconds_left() -> float:
	return maxf(0.0, wait_seconds - _waited)


func _physics_process(delta: float) -> void:
	if not GameManager.is_playing():
		return
	for hero in Party.heroes():
		if is_under_way(hero):
			_helped[hero] = float(_helped.get(hero, 0.0)) + delta
			if progress(hero) >= 1.0:
				_get_up(hero)
			continue
		_helped.erase(hero)
		if can_rescue(hero) and Party.role_of(hero) == Party.PLAYER and not _is_won():
			_waited += delta
			if seconds_left() <= 0.0:
				lost.emit(LOST_TOO_LATE)
				return


func _get_up(hero: Hero) -> void:
	_used[hero] = true
	_helped.erase(hero)
	hero.revive(roundi(hero.max_hp * hp_share))
	hero.make_invulnerable(safe_seconds)
	_show_up(hero)
	PlaytestLog.write("rescued who=%s hp=%d day=%d" % [BarkDirector.speaker_id(hero), hero.current_hp, TimeManager.day_number])
	rescued.emit(hero)


func _show_up(hero: Hero) -> void:
	Fx.float_text(hero, "+%d HP" % hero.current_hp, Color(0.5, 1, 0.5))
	Fx.burst(&"heal", hero.global_position)
	AudioManager.play_sfx(&"bandage", hero.global_position)


## A calmed Moon-Eater is only curling up by the fire: dawn, and the win,
## are seconds away, so nobody loses to the countdown now.
func _is_won() -> bool:
	var boss: BossController = BossController.find(get_tree())
	return boss != null and boss.phase == BossController.Phase.CALMED


func _on_down_changed(is_down: bool, hero: Hero) -> void:
	if not is_down:
		return
	_helped.clear()  # whoever was helping has stopped
	var other: Hero = Party.other(hero)
	if other == null or other.is_down():
		lost.emit(LOST_BOTH_DOWN)
	elif Party.role_of(hero) == Party.PLAYER:
		_waited = 0.0
		if _used.has(hero):
			lost.emit(LOST_ALREADY_RESCUED)


## Dawn: whoever is still down gets up at full health, and each hero can
## be rescued again. The dawn autosave comes after this (dawn_settled).
func _on_dawn_started(_day_number: int) -> void:
	_used.clear()
	_helped.clear()
	for hero in Party.heroes():
		if hero.is_down():
			hero.revive(hero.max_hp)
			Fx.burst(&"heal", hero.global_position)
