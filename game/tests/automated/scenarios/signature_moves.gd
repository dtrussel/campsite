extends "res://tests/automated/smoke_scenario.gd"

## The heroes' signature moves, used with Space as a player does: Leo's
## Big Whirl, and Nela's Star Shot where the mouse points; and by the
## companion on its own.

## A clear spot east of the fire.
const SPOT: Vector3 = Vector3(9, 0, 0)
## 1.5 times a new Leo's 4 attack damage.
const WHIRL_DAMAGE: int = 6
## 1.5 times a new Nela's 3 attack damage.
const STAR_DAMAGE: int = 5
## And with the Slingshot's +1.
const SLINGSHOT_STAR_DAMAGE: int = 6
## How fast a Bramble Beast walks (m/s).
const BEAST_SPEED: float = 1.2
## A new Nela's reach as the player's hero.
const NELA_REACH: float = 3.6
const IMP: String = "res://resources/mobs/shadow_imp.tres"
const BEAST: String = "res://resources/mobs/bramble_beast.tres"
const MOON_EATER: String = "res://resources/mobs/moon_eater.tres"


func run() -> void:
	await _run_big_whirl_scenario()
	await _run_cooldown_scenario()
	await _run_big_mobs_scenario()
	await _run_upgrades_scenario()
	await _run_gather_scenario()
	await _run_slot_scenario()
	await _run_star_shot_scenario()
	await _run_star_shot_reach_scenario()
	await _run_star_shot_upgrades_scenario()
	await _run_star_shot_boss_scenario()
	await _run_companion_scenario(&"nela", &"leo", Vector3(1.5, 0, 0), WHIRL_DAMAGE)
	await _run_companion_scenario(&"leo", &"nela", Vector3(1.8, 0, 0), STAR_DAMAGE)
	await _run_guard_scenario(&"nela", WHIRL_DAMAGE)
	await _run_guard_scenario(&"leo", STAR_DAMAGE)


## Space hurts every mob around Leo and pushes them away, and leaves the
## one out of reach alone.
func _run_big_whirl_scenario() -> void:
	print("smoke: --- big whirl scenario ---")
	var leo: Hero = await _start_as(&"leo")
	var offsets: Array[Vector3] = [Vector3(1.5, 0, 0), Vector3(-0.75, 0, 1.3), Vector3(-0.75, 0, -1.3), Vector3(0, 0, 4)]
	var imps: Array[Mob] = await _risen_mobs(leo, [IMP, IMP, IMP, IMP], offsets)
	var pushed: Array[float] = await _pushes_after_space(leo, imps, offsets)
	var hurt: Array = imps.map(func(mob: Mob) -> int: return mob.max_hp() - mob.current_hp)
	_check(hurt.slice(0, 3) == [WHIRL_DAMAGE, WHIRL_DAMAGE, WHIRL_DAMAGE],
		"Space: the Big Whirl hurts all three mobs around Leo (%s)" % [hurt])
	_check(pushed.slice(0, 3).min() > 1.0, "and pushes them away (%s m)" % [pushed])
	_check(hurt[3] == 0 and pushed[3] < 0.1, "a mob out of its reach is untouched")


## One use, then the cooldown: a use with no mob near counts, and there
## is none while Leo is down.
func _run_cooldown_scenario() -> void:
	print("smoke: --- signature move cooldown scenario ---")
	var leo: Hero = await _start_as(&"leo")
	_press_space()
	_check(await _wait_until(func() -> bool: return leo.get_signature_move_cooldown_ratio() > 0.0, 1.0),
		"with no mob near, the move is used up all the same")
	await _wait_until(func() -> bool: return not leo.is_using_signature_move(), 2.0)
	var beast: Mob = _still_mob(BEAST, leo.global_position + Vector3(1.5, 0, 0))
	_press_space()
	await _wait(2.0)
	_check(beast.current_hp == beast.max_hp() and not leo.is_attacking(),
		"Space again does nothing before the cooldown ends, not even an attack")
	_check(await _wait_until(func() -> bool: return leo.can_use_signature_move(), 8.0), "8 s after the use it is ready again")
	leo.clear_invulnerability()
	leo.take_damage(leo.current_hp)
	_press_space()
	await _wait(1.0)
	_check(leo.is_down() and beast.current_hp == beast.max_hp() and leo.get_signature_move_cooldown_ratio() == 0.0,
		"down, Leo cannot use it")
	leo.revive(500)
	_press_space()
	_check(await _wait_until(func() -> bool: return beast.current_hp < beast.max_hp(), 2.0), "back up, he can")


## The mobs' own knockback scale holds: a Bramble Beast barely moves and
## the Moon-Eater not at all, but both are hurt.
func _run_big_mobs_scenario() -> void:
	print("smoke: --- big whirl on big mobs scenario ---")
	var leo: Hero = await _start_as(&"leo")
	var offsets: Array[Vector3] = [Vector3(2.0, 0, 0)]
	for path in [BEAST, MOON_EATER]:
		var mobs: Array[Mob] = await _risen_mobs(leo, [path], offsets)
		await _wait_until(func() -> bool: return leo.can_use_signature_move(), 9.0)
		var pushed: float = (await _pushes_after_space(leo, mobs, offsets))[0]
		var lost: int = mobs[0].max_hp() - mobs[0].current_hp
		if path == BEAST:
			_check(lost == WHIRL_DAMAGE and pushed < 0.25, "a Bramble Beast is hurt (%d) but barely moves (%.2f m)" % [lost, pushed])
		else:
			_check(lost == WHIRL_DAMAGE and pushed == 0.0, "the Moon-Eater is hurt (%d) and does not move (%.2f m)" % [lost, pushed])
		await _clear_staged_mobs()


## The tool's on-hit effects come with the move; Big Swing's extra hits
## do not.
func _run_upgrades_scenario() -> void:
	print("smoke: --- big whirl upgrades scenario ---")
	var leo: Hero = await _start_as(&"leo")
	PerkManager.take(leo, &"big_swing")
	var mobs: Array[Mob] = [_still_mob(BEAST, SPOT + Vector3(1.5, 0, 0)), _still_mob(BEAST, SPOT + Vector3(-1.5, 0, 0))]
	_press_space()
	await _wait_until(func() -> bool: return mobs[0].current_hp < mobs[0].max_hp(), 2.0)
	await _wait(1.0)
	var lost: Array = mobs.map(func(mob: Mob) -> int: return mob.max_hp() - mob.current_hp)
	_check(lost == [WHIRL_DAMAGE, WHIRL_DAMAGE], "with Big Swing the move hits each mob once (%s)" % [lost])
	leo.set_tool_tier(2, true)
	await _wait_until(func() -> bool: return leo.can_use_signature_move(), 9.0)
	_press_space()
	_check(await _wait_until(func() -> bool: return mobs.all(func(mob: Mob) -> bool: return Burn.on(mob) != null), 2.0),
		"with the Ember Stick the move sets every mob it hits burning")


## The move breaks off a gather, and Leo goes back to it after.
func _run_gather_scenario() -> void:
	print("smoke: --- signature move while gathering scenario ---")
	var leo: Hero = await _start_as(&"leo")
	var tree: ResourceNode = _find_resource_node(&"wood")
	leo.global_position = tree.global_position + Vector3(1.2, 0, 0)
	leo.start_gather(tree)
	_press_space()
	# Looked at as the key lands: at the smoke test's speed one long frame
	# can hold the whole move.
	Input.flush_buffered_events()
	_check(leo.is_using_signature_move() and not leo.is_gathering(),
		"Space breaks off a gather for the move")
	_check(await _wait_until(func() -> bool: return leo.is_gathering() and leo.gather_target() == tree, 3.0),
		"and Leo goes back to the gather after it")


## The HUD's slot for the move: its key, picture and cooldown, lit only
## when Space works. The attack slot no longer offers Space.
func _run_slot_scenario() -> void:
	print("smoke: --- signature move slot scenario ---")
	var leo: Hero = await _start_as(&"leo")
	await get_tree().process_frame
	var slot: HudWidgets.AbilitySlot = _slot_for_key("Space")
	_check(slot != null and slot.is_visible_in_tree() and slot.icon != null and slot.tooltip_text.contains("Big Whirl"),
		"the HUD has a Space slot for the Big Whirl")
	if slot == null:
		return
	_check(slot.enabled and slot.cooldown == 0.0, "it is lit while the move is ready")
	_press_space()
	_check(await _wait_until(func() -> bool: return not slot.enabled and slot.cooldown > 0.8 and slot.count_text == "8", 1.0),
		"used, it shows the cooldown and counts its seconds")
	_check(await _wait_until(func() -> bool: return slot.enabled, 9.0) and leo.can_use_signature_move() and slot.count_text == "",
		"it lights again when the move is ready")
	var others: Array = _hud().find_children("*", "Control", true, false).filter(func(node: Node) -> bool:
		return node != slot and (node as Control).tooltip_text.contains("Space"))
	_check(others.is_empty(), "no other slot mentions Space")


## Space throws the Star Shot to where the mouse points: its burst hurts
## and slows the mobs there and no others, and the slow wears off.
func _run_star_shot_scenario() -> void:
	print("smoke: --- star shot scenario ---")
	var nela: Hero = await _start_as(&"nela")
	var offsets: Array[Vector3] = [Vector3(0.8, 0, -4.2), Vector3(-0.8, 0, -4.2), Vector3(5, 0, 0)]
	var beasts: Array[Mob] = await _risen_mobs(nela, [BEAST, BEAST, BEAST], offsets)
	for i in beasts.size():
		beasts[i].global_position = SPOT + offsets[i]
	var slot: HudWidgets.AbilitySlot = _slot_for_key("Space")
	_check(slot != null and slot.enabled and slot.icon != null and slot.tooltip_text.contains("Star Shot"), "the HUD has a Space slot for it")
	await _aim_and_press_space(SPOT + Vector3(0, 0, -4.2))
	_check(await _wait_until(func() -> bool: return beasts[0].current_hp < beasts[0].max_hp(), 2.0), "Space: the Star Shot lands")
	await _wait(0.8)  # the knockback is over
	_check(_hp_lost(beasts) == [STAR_DAMAGE, STAR_DAMAGE, 0],
		"it hurts the mobs where the mouse points, and no others (%s)" % [_hp_lost(beasts)])
	var speeds: Array = beasts.map(_speed)
	_check(speeds == [BEAST_SPEED / 2.0, BEAST_SPEED / 2.0, BEAST_SPEED],
		"it halves the speed of those it hits, and no others (%s m/s)" % [speeds])
	_check(await _wait_until(func() -> bool: return _speed(beasts[0]) == BEAST_SPEED and _speed(beasts[1]) == BEAST_SPEED, 3.0),
		"the slow wears off")


## Aimed past Nela's reach, the Star Shot lands at her reach that way.
func _run_star_shot_reach_scenario() -> void:
	print("smoke: --- star shot reach scenario ---")
	await _start_as(&"nela")
	# On the line to the mouse: just inside the burst's 2.2 m on either
	# side of her reach, just outside it, and where the mouse points.
	var beasts: Array[Mob] = []
	for distance in [NELA_REACH - 2.0, NELA_REACH + 2.0, NELA_REACH - 2.4, NELA_REACH + 2.4, 9.0]:
		beasts.append(_still_mob(BEAST, SPOT + Vector3(0, 0, -distance)))
	await _aim_and_press_space(SPOT + Vector3(0, 0, -9.0))
	_check(await _wait_until(func() -> bool: return beasts[0].current_hp < beasts[0].max_hp(), 2.0),
		"aimed past Nela's reach, the Star Shot still lands")
	_check(_hp_lost(beasts) == [STAR_DAMAGE, STAR_DAMAGE, 0, 0, 0], "it lands at her reach in that direction (%s)" % [_hp_lost(beasts)])


## Ricochet, the Double Sling and the Glow Sling's pierce add nothing to
## the Star Shot.
func _run_star_shot_upgrades_scenario() -> void:
	print("smoke: --- star shot upgrades scenario ---")
	var nela: Hero = await _start_as(&"nela")
	PerkManager.take(nela, &"ricochet")
	nela.set_tool_tier(3, true)
	# Two in the burst, and one behind it that a bounce or a pierce reaches.
	var spot: Vector3 = SPOT + Vector3(0, 0, -4.0)
	var beasts: Array[Mob] = [_still_mob(BEAST, spot), _still_mob(BEAST, spot + Vector3(1, 0, 0)), _still_mob(BEAST, spot + Vector3(0, 0, -2.6))]
	# Two shots first: the Double Sling doubles every third.
	for i in 2:
		nela.attack(beasts[0])
		await _wait_until(func() -> bool: return nela.is_attack_ready(), 3.0)
	# With the Slingshot each shot does 4 to its target, to the one Ricochet bounces it to and
	# to the one it pierces through to.
	_check(await _wait_until(func() -> bool: return _hp_lost(beasts) == [8, 8, 8], 2.0),
		"a normal shot does go on past its target (%s)" % [_hp_lost(beasts)])
	var before: Array = _hp_lost(beasts)
	await _aim_and_press_space(spot)
	await _wait_until(func() -> bool: return beasts[1].current_hp < beasts[1].max_hp() - before[1], 2.0)
	await _wait(1.0)
	var lost: Array = _hp_lost(beasts)
	_check([lost[0] - before[0], lost[1] - before[1], lost[2] - before[2]] == [SLINGSHOT_STAR_DAMAGE, SLINGSHOT_STAR_DAMAGE, 0],
		"with Ricochet and the Glow Sling the Star Shot hits each mob in its burst once (%s, then %s)" % [before, lost])


## The Moon-Eater is hurt but walks on as fast.
func _run_star_shot_boss_scenario() -> void:
	print("smoke: --- star shot on the moon-eater scenario ---")
	var nela: Hero = await _start_as(&"nela")
	# In the Star Shot's reach (3.6 m and its 2.2 m burst), out of the sweep's (4.5 m).
	var offsets: Array[Vector3] = [Vector3(0, 0, -5.7)]
	var boss: Mob = (await _risen_mobs(nela, [MOON_EATER], offsets))[0]
	boss.global_position = SPOT + offsets[0]
	var pace: Array[float] = [0.0]
	await _wait_until(func() -> bool:
		pace[0] = _speed(boss)
		return pace[0] > 0.0, 2.0)
	await _aim_and_press_space(boss.global_position)
	_check(await _wait_until(func() -> bool: return boss.current_hp < boss.max_hp(), 2.0) and boss.max_hp() - boss.current_hp == STAR_DAMAGE,
		"the Star Shot hurts the Moon-Eater (%d)" % (boss.max_hp() - boss.current_hp))
	await _wait(0.2)
	_check(pace[0] > 0.0 and _speed(boss) == pace[0], "but does not slow it (%.2f m/s, before %.2f)" % [_speed(boss), pace[0]])


## The companion `helper` uses their own move with two mobs in its area
## (one at `offset`, one beside it), not with one, and not while it
## cools down or while they are down.
func _run_companion_scenario(played: StringName, helper: StringName, offset: Vector3, damage: int) -> void:
	print("smoke: --- %s's move as the companion scenario ---" % helper)
	await _start_as(played)
	var companion: Hero = Party.companion()
	var at: Vector3 = companion.global_position
	var beasts: Array[Mob] = [_still_mob(BEAST, at + offset)]
	await _wait(1.5)
	_check(_hp_lost(beasts) == [0] and companion.can_use_signature_move(), "%s keeps the move with one mob in its area" % helper)
	beasts.append(_still_mob(BEAST, at + offset + Vector3(0, 0, 0.8)))
	_check(await _wait_until(func() -> bool: return _hp_lost(beasts) == [damage, damage], 2.0),
		"with two, %s uses it on both (%s)" % [helper, _hp_lost(beasts)])
	await _wait(3.0)
	_check(_hp_lost(beasts) == [damage, damage] and not companion.can_use_signature_move(), "not again while it cools down")
	companion.clear_invulnerability()
	companion.take_damage(companion.current_hp)
	await _wait(6.0)
	_check(companion.is_down() and companion.get_signature_move_cooldown_ratio() == 0.0 and _hp_lost(beasts) == [damage, damage],
		"nor while %s is down" % helper)
	companion.revive(companion.max_hp)
	_check(await _wait_until(func() -> bool: return _hp_lost(beasts) == [damage * 2, damage * 2], 2.0), "back up, %s uses it again" % helper)


## On Guard the companion runs out to a bunch of mobs near the camp to use
## its move on them, then back to the fire. It does not go out for one mob
## that far off, nor for a bunch at the forest's edge.
func _run_guard_scenario(played: StringName, damage: int) -> void:
	print("smoke: --- the companion guards against a bunch (played: %s) scenario ---" % played)
	await _start_as(played)
	var companion: Companion = Party.companion() as Companion
	companion.set_task(Companion.Task.GUARD_BASE)
	var fire: Vector3 = _campfire().global_position
	companion.global_position = fire + Vector3(-2, 0, 0)
	var far: Array[Mob] = [_still_mob(BEAST, fire + Vector3(-14, 0, 0)), _still_mob(BEAST, fire + Vector3(-14, 0, 0.8)),
		_still_mob(BEAST, fire + Vector3(0, 0, 9))]
	await _wait(3.0)
	_check(_flat(companion.global_position).distance_to(_flat(fire)) <= companion.guard_radius and _hp_lost(far) == [0, 0, 0],
		"on Guard they stay by the fire for a bunch far off and for one mob")
	var near: Array[Mob] = [_still_mob(BEAST, fire + Vector3(-8.5, 0, 0)), _still_mob(BEAST, fire + Vector3(-8.5, 0, 0.8))]
	_check(await _wait_until(func() -> bool: return _hp_lost(near) == [damage, damage], 6.0),
		"for two mobs together near the camp they run out and use the move on both (%s)" % [_hp_lost(near)])
	for mob in near:
		mob.take_damage(99999, null)
	_check(await _wait_until(func() -> bool: return _flat(companion.global_position).distance_to(_flat(fire)) <= companion.guard_radius, 6.0),
		"and then go back to the fire")


# --- Helpers -----------------------------------------------------------------

## A fresh run played as `hero`, with no mobs, who stands at SPOT with HP to spare; the
## companion waits out of the way.
func _start_as(hero: StringName) -> Hero:
	await _clear_staged_mobs()
	await _start_fresh_run(_party(hero))
	var played: Hero = Party.player_hero()
	played.global_position = SPOT
	played.max_hp = 1000
	played.current_hp = 1000
	Party.companion().global_position = Vector3(-9, 0, 0)
	return played


## A mob that stands still.
func _still_mob(path: String, position: Vector3) -> Mob:
	var mob: Mob = _spawn_mob(load(path) as MobDefinition, position)
	mob.set_physics_process(false)
	return mob


## Mobs of these definitions at `offsets` from `hero`, once they are out
## of the ground (until then nothing pushes them): on the move, or for
## the Moon-Eater in its first phase.
func _risen_mobs(hero: Hero, definitions: Array, offsets: Array[Vector3]) -> Array[Mob]:
	var mobs: Array[Mob] = []
	for i in definitions.size():
		mobs.append(_spawn_mob(load(definitions[i]) as MobDefinition, hero.global_position + offsets[i]))
	_check(await _wait_until(func() -> bool:
		return range(mobs.size()).all(func(i: int) -> bool:
			if mobs[i] is BossController:
				return (mobs[i] as BossController).phase != BossController.Phase.RISING
			return mobs[i].global_position.distance_to(hero.global_position + offsets[i]) > 0.01), 8.0),
		"the staged mobs are up")
	return mobs


## Puts `mobs` at `offsets` from `hero`, presses Space, and gives how far
## (m) each was pushed away from the hero at most in the second after.
func _pushes_after_space(hero: Hero, mobs: Array[Mob], offsets: Array[Vector3]) -> Array[float]:
	var pushed: Array[float] = []
	for i in mobs.size():
		mobs[i].global_position = hero.global_position + offsets[i]
		pushed.append(0.0)
	var measure: Callable = func() -> void:
		for i in mobs.size():
			var distance: float = _flat(mobs[i].global_position).distance_to(_flat(hero.global_position))
			pushed[i] = maxf(pushed[i], snappedf(distance - offsets[i].length(), 0.01))
	get_tree().physics_frame.connect(measure)
	_press_space()
	await _wait(1.0)
	get_tree().physics_frame.disconnect(measure)
	return pushed


## Puts the mouse over `point` on the ground and presses Space.
func _aim_and_press_space(point: Vector3) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	# The camera is still catching up with where the hero was put.
	var last: Array[Vector3] = [Vector3.INF]
	await _wait_until(func() -> bool:
		var settled: bool = camera.global_position.distance_to(last[0]) < 0.001
		last[0] = camera.global_position
		return settled, 5.0)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = get_viewport().get_final_transform() * camera.unproject_position(point)
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	_press_space()


func _hp_lost(mobs: Array[Mob]) -> Array:
	return mobs.map(func(mob: Mob) -> int: return mob.max_hp() - mob.current_hp)


## How fast `mob` walks now (m/s).
func _speed(mob: Mob) -> float:
	return snappedf(_flat(mob.velocity).length(), 0.01)
