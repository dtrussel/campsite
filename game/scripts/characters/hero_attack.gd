class_name HeroAttack
extends RefCounted

## HeroAttack
##
## The timing of a hero's attacks, the same in either role (Hero composes
## one and answers for it: `attack`, `is_attack_ready`, `is_attacking`
## and the rest). It owns the cooldown, the wind-up to the attack clip's
## contact frame and the melee vs pebble branch there; HeroHits stays the
## perk math underneath (every hit goes through its strike()).
## The hit lands on the attack clip's contact frame (the definition's
## `attack_contact_time`, as the visual reports it), after a short
## wind-up; a hero without one hits the moment the attack starts. The
## hero's own hit-stop comes once per attack (`stop_once`).

## Seconds until the next attack is ready.
var cooldown_remaining: float = 0.0
## What the last attack was aimed at (for `is_attacking`).
var target: Node3D = null

var _hero: Hero = null
## Pebbles shot this run, for the Double Sling's every-third double.
var _shot_count: int = 0
## The wind-up to the contact frame of the attack in flight (null: none).
var _wind_up: Tween = null
## True once the attack in flight has hit-stopped the hero: an attack
## that strikes several mobs (Big Swing, a bounce) freezes the hero once.
var _stopped: bool = false


func _init(hero: Hero) -> void:
	_hero = hero


## Starts an attack at `at` (Hero has checked it can be hit): the
## cooldown, the role's attack animation and `attacked`, then the hit at
## the clip's contact frame, as `visual` reports it (at once for none).
func start(at: Node3D, visual: CharacterVisual) -> void:
	cooldown_remaining = _hero.attack_cooldown_seconds
	target = at
	_stopped = false
	cancel_wind_up()
	_hero._show_attack(at)
	_hero.attacked.emit(at)
	var wind_up: float = visual.action_contact_in()
	if wind_up <= 0.0:
		_on_contact_frame(at)
		return
	_wind_up = _hero.create_tween()
	_wind_up.tween_interval(wind_up)
	_wind_up.tween_callback(_on_contact_frame.bind(at))


## Every physics frame: runs the cooldown.
func tick(delta: float) -> void:
	cooldown_remaining = maxf(0.0, cooldown_remaining - delta)


## True while an attack waits for its contact frame.
func is_winding_up() -> bool:
	return _wind_up != null and _wind_up.is_valid()


## Drops the attack in its wind-up, if any (going down, a reset).
func cancel_wind_up() -> void:
	if _wind_up != null and _wind_up.is_valid():
		_wind_up.kill()
	_wind_up = null


## Another move of the hero's takes over: the attack in its wind-up is
## dropped, and the first hit of the move hit-stops the hero again.
func give_way() -> void:
	cancel_wind_up()
	_stopped = false


## The mob being fought, or null: the last attack's target while the
## cooldown runs.
func fight_target() -> Node3D:
	if cooldown_remaining > 0.0 and is_instance_valid(target):
		return target
	return null


## The hero's hit-stop for the attack in flight, once per attack.
func stop_once(visual: CharacterVisual) -> void:
	if not _stopped:
		_stopped = true
		visual.hit_stop()


## A fresh run: no pebbles shot yet, nothing winding up.
func reset() -> void:
	_shot_count = 0
	cancel_wind_up()


## The attack's contact frame: the pebble flies toward where the target
## is now, or the swing lands if the target is still there and in reach
## (else it misses quietly).
func _on_contact_frame(at: Node3D) -> void:
	_wind_up = null
	if _hero.is_down() or not is_instance_valid(at) or (at.has_method("is_alive") and not at.call("is_alive")):
		return
	var definition: HeroDefinition = _hero.hero
	if definition != null and definition.ranged:
		# A ranged hero's hit-stop is its release: the pebble lands later,
		# when the hero may already be moving on.
		_hero._stop_for_attack()
		_shoot(at)
		return
	var slack: float = definition.contact_reach_slack if definition != null else 1.0
	if _hero._flat_distance(at.global_position) <= _hero.get_attack_range() * slack:
		_hero._swing(at)


## Fires a pebble at `at`; with the Double Sling every few shots fire a
## second one too (launched now, so it counts with its shot, and flying
## a moment after the first).
func _shoot(at: Node3D) -> void:
	_shot_count += 1
	var damage: int = _hero.get_attack_damage()
	PebbleShot.fire(_hero, at, damage)
	var double: ToolTier = _hero.tool_effect_tier(&"double_shot")
	if double != null and _shot_count % maxi(double.double_shot_every, 1) == 0:
		PebbleShot.fire(_hero, at, damage, double.double_shot_gap_seconds)
