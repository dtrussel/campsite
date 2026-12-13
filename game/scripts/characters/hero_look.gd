class_name HeroLook
extends RefCounted

## HeroLook
##
## What a hero's head turns toward (HeadLook's order), picked every frame
## in both roles and handed to the visual (Hero composes one and ticks it
## from `_process`, not the role's physics tick, so it follows a hero
## whose AI is held still). It asks Hero what the hero fights and works
## on (`_fight_target`, which the player's hero extends, and
## `_work_target`); it adds the night watch of mobs and the glance at the
## other hero.

var _hero: Hero = null
var _glance: HeadLook.Glance = HeadLook.Glance.new()
var _watched_mobs: Array = []
var _mob_scan_left: float = 0.0


func _init(hero: Hero) -> void:
	_hero = hero


## Picks the look focus this frame and hands it to `visual`.
func tick(delta: float, visual: CharacterVisual) -> void:
	var glancing: bool = _glance.tick(delta)
	if _hero.is_down():
		visual.set_look_focus(null)
		return
	var fight: Node3D = _hero._fight_target()
	var work: Node3D = _hero._work_target()
	var velocity: Vector3 = _hero.velocity
	var idle: bool = fight == null and work == null and Vector2(velocity.x, velocity.z).length() < _hero.look_idle_speed
	var watching: bool = idle and TimeManager.is_night()
	_scan_watched_mobs(delta, watching)
	visual.set_look_focus(HeadLook.pick(_hero.global_position, fight, work, watching, _watched_mobs,
		Party.other(_hero), glancing))


## Refreshes the mobs an idle hero watches at night every
## `look_mob_scan_seconds` (at once when it starts watching).
func _scan_watched_mobs(delta: float, watching: bool) -> void:
	if not watching:
		_mob_scan_left = 0.0
		_watched_mobs.clear()
		return
	_mob_scan_left -= delta
	if _mob_scan_left <= 0.0:
		_watched_mobs = _hero.get_tree().get_nodes_in_group("mobs")
		_mob_scan_left = _hero.look_mob_scan_seconds
