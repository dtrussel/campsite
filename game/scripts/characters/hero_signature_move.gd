class_name HeroSignatureMove
extends RefCounted

## HeroSignatureMove
##
## A hero performing their signature move (SignatureMove, on the
## definition), the same in either role (Hero composes one and answers
## for it: `use_signature_move`, `can_use_signature_move` and the rest).
## The role only decides when. The hits land together on the attack
## clip's contact frame, each through HeroHits.strike(), so the damage
## perks and the tool's on-hit effects apply and the ones that multiply
## an attack (Big Swing) do not.

## Puffs of dust drawn round the edge as it lands.
const EDGE_PUFFS: int = 10

var _hero: Hero = null
var _cooldown_remaining: float = 0.0
## Seconds the hero is still busy with the move.
var _busy_remaining: float = 0.0
## Seconds until the hits land (< 0: none pending).
var _contact_in: float = -1.0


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


## Starts the move (Hero has checked `is_ready`).
func start(visual: CharacterVisual) -> void:
	var move: SignatureMove = definition()
	_cooldown_remaining = move.cooldown_seconds
	_busy_remaining = move.seconds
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
		_land(_hero.global_position)


## Drops the move in progress (going down); its cooldown runs on.
func cancel() -> void:
	_busy_remaining = 0.0
	_contact_in = -1.0


## A fresh run: ready again.
func reset() -> void:
	cancel()
	_cooldown_remaining = 0.0


## The living mobs the move would hit, centred on `center`.
func mobs_in_area(center: Vector3) -> Array[Mob]:
	var out: Array[Mob] = []
	for node in _hero.get_tree().get_nodes_in_group("mobs"):
		var mob: Mob = node as Mob
		if mob != null and mob.is_alive() \
				and Vector2(mob.global_position.x - center.x, mob.global_position.z - center.z).length() <= definition().radius:
			out.append(mob)
	return out


func _land(center: Vector3) -> void:
	var move: SignatureMove = definition()
	var damage: int = roundi(_hero.get_attack_damage() * move.damage_factor)
	var hit: Array[Mob] = mobs_in_area(center)
	for mob in hit:
		HeroHits.strike(_hero, mob, damage)
		mob.knock_back(center, move.knockback)
		Fx.burst(&"hit", mob.global_position + Vector3(0, 0.7, 0))
	for i in EDGE_PUFFS:
		Fx.burst(&"step_dust", center + Vector3(move.radius * 0.8, 0.1, 0).rotated(Vector3.UP, TAU * i / EDGE_PUFFS))
	AudioManager.play_sfx(&"dust", center)
	PlaytestLog.write("signature_move id=%s hits=%d day=%d" % [move.id, hit.size(), TimeManager.day_number])
