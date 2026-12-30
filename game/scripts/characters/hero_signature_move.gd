class_name HeroSignatureMove
extends RefCounted

## HeroSignatureMove
##
## A hero performing their signature move (SignatureMove, on the
## definition), the same in either role (Hero composes one and answers
## for it: `use_signature_move`, `can_use_signature_move` and the rest).
## The role only decides when and where. The hits land together: around
## the hero on the attack clip's contact frame, or for a thrown move,
## which leaves the hand then, around the spot where it comes down. Each
## goes through HeroHits.strike(), so the damage
## perks and the tool's on-hit effects apply and the ones that multiply
## an attack (Big Swing, Ricochet, the Double Sling) do not.

## Puffs of dust drawn round the edge as it lands.
const EDGE_PUFFS: int = 10

var _hero: Hero = null
var _cooldown_remaining: float = 0.0
## Seconds the hero is still busy with the move.
var _busy_remaining: float = 0.0
## Seconds until the hits land (< 0: none pending).
var _contact_in: float = -1.0
## Where the move in progress hits.
var _center: Vector3 = Vector3.ZERO


func _init(hero: Hero) -> void:
	_hero = hero


## The hero's move, or null.
func definition() -> SignatureMove:
	return _hero.hero.signature_move if _hero.hero != null else null


func is_ready() -> bool:
	return definition() != null and _cooldown_remaining <= 0.0


func is_performing() -> bool:
	return _busy_remaining > 0.0


func cooldown_ratio() -> float:
	var move: SignatureMove = definition()
	return clampf(_cooldown_remaining / move.cooldown_seconds, 0.0, 1.0) if move != null else 0.0


## Where the move would hit, aimed at `aim`: around the hero, or for a
## thrown one at `aim`, pulled in to the hero's reach.
func center_for(aim: Vector3) -> Vector3:
	var from: Vector3 = _hero.global_position
	if not definition().thrown:
		return from
	return from + (Vector3(aim.x, from.y, aim.z) - from).limit_length(_hero.get_attack_range())


## Starts the move at `aim` (Hero has checked `is_ready`).
func start(visual: CharacterVisual, aim: Vector3) -> void:
	var move: SignatureMove = definition()
	_cooldown_remaining = move.cooldown_seconds
	_busy_remaining = move.seconds
	_center = center_for(aim)
	if move.thrown:
		visual.face_instantly(_center - _hero.global_position)
	visual.play_action(&"attack", _hero._attack_anim_speed())
	visual.spin(move.spin_turns, move.seconds)
	_contact_in = maxf(visual.action_contact_in(), 0.0)


## Every physics frame: runs the cooldown, and lands the hits when due.
func tick(delta: float) -> void:
	_cooldown_remaining = maxf(0.0, _cooldown_remaining - delta)
	_busy_remaining = maxf(0.0, _busy_remaining - delta)
	if _contact_in < 0.0:
		return
	_contact_in -= delta
	if _contact_in <= 0.0:
		_contact_in = -1.0
		if definition().thrown:
			_hero._stop_for_attack()
			StarShot.throw(_hero, _center, _land)
		else:
			_land(_hero.global_position)


## Drops the move in progress (going down; what is already thrown still
## lands); its cooldown runs on.
func cancel() -> void:
	_busy_remaining = 0.0
	_contact_in = -1.0


## A fresh run: ready again.
func reset() -> void:
	cancel()
	_cooldown_remaining = 0.0


## The living mobs the move would hit, centred on `center`.
func mobs_in_area(center: Vector3) -> Array[Mob]:
	var radius: float = definition().radius
	return _living_mobs().filter(func(mob: Mob) -> bool: return Ground.distance(mob.global_position, center) <= radius)


## The mob to aim at for the most mobs in the area, or null when no aim
## would hit `least` of them.
func best_aim(least: int = 1) -> Mob:
	var mobs: Array[Mob] = _living_mobs()
	return _most_hit(mobs, center_for, mobs, least)


## The mob with the most others around it (as many as the move could hit
## there), of those within `within` metres of `point`; null when fewer
## than `least` stand together.
func bunch_near(point: Vector3, within: float, least: int) -> Mob:
	var mobs: Array[Mob] = _living_mobs()
	var near: Array[Mob] = mobs.filter(func(mob: Mob) -> bool: return Ground.distance(mob.global_position, point) <= within)
	return _most_hit(near, func(at: Vector3) -> Vector3: return at, mobs, least)


## Of `aims`, the mob for which the move, centred where `center_of` puts it
## for the mob's place, hits the most of `mobs`; null when that is fewer
## than `least`. It looks at every pair, so do not ask every frame.
func _most_hit(aims: Array[Mob], center_of: Callable, mobs: Array[Mob], least: int) -> Mob:
	var radius: float = definition().radius
	var best: Mob = null
	var most: int = least - 1
	for aim in aims:
		var center: Vector3 = center_of.call(aim.global_position)
		var count: int = 0
		for mob in mobs:
			if Ground.distance(mob.global_position, center) <= radius:
				count += 1
		if count > most:
			most = count
			best = aim
	return best


func _living_mobs() -> Array[Mob]:
	var out: Array[Mob] = []
	for node in _hero.get_tree().get_nodes_in_group("mobs"):
		var mob: Mob = node as Mob
		if mob != null and mob.is_alive():
			out.append(mob)
	return out


func _land(center: Vector3) -> void:
	var move: SignatureMove = definition()
	var damage: int = roundi(_hero.get_attack_damage() * move.damage_factor)
	var hit: Array[Mob] = mobs_in_area(center)
	for mob in hit:
		HeroHits.strike(_hero, mob, damage, true)
		mob.knock_back(center, move.knockback)
		if move.slow_seconds > 0.0:
			mob.slow(move.slow_factor, move.slow_seconds)
		Fx.burst(&"hit", mob.global_position + Vector3(0, 0.7, 0))
	if move.thrown:
		StarShot.burst(center, move.radius, _hero.get_tree().current_scene)
	for i in EDGE_PUFFS:
		Fx.burst(&"step_dust", center + Vector3(move.radius * 0.8, 0.1, 0).rotated(Vector3.UP, TAU * i / EDGE_PUFFS))
	AudioManager.play_sfx(&"dust", center)
	PlaytestLog.write("signature_move id=%s hits=%d day=%d" % [move.id, hit.size(), TimeManager.day_number])
