extends "res://tests/automated/smoke_scenario.gd"

## The heroes' signature moves, used with Space as a player does: Leo's
## Big Whirl.

## A clear spot east of the fire.
const SPOT: Vector3 = Vector3(9, 0, 0)
## 1.5 times a new Leo's 4 attack damage.
const WHIRL_DAMAGE: int = 6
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
	await _run_no_move_scenario()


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
	# Being down ends the run, so nothing listens for it here.
	for connection in leo.down_changed.get_connections():
		leo.down_changed.disconnect(connection["callable"])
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


## Nela has no signature move: Space does nothing and there is no slot.
func _run_no_move_scenario() -> void:
	print("smoke: --- no signature move scenario ---")
	var nela: Hero = await _start_as(&"nela")
	var beast: Mob = _still_mob(BEAST, SPOT + Vector3(1.5, 0, 0))
	await get_tree().process_frame
	var slot: HudWidgets.AbilitySlot = _slot_for_key("Space")
	_check(slot == null or not slot.is_visible_in_tree(), "Nela has no Space slot")
	_press_space()
	await _wait(1.5)
	_check(beast.current_hp == beast.max_hp() and not nela.is_using_signature_move() and not nela.is_attacking(),
		"and Space does nothing")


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
