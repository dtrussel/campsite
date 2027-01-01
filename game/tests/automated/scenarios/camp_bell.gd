extends "res://tests/automated/building_scenario.gd"

## The Camp Bell: opened for good by winning Chapter 2, rung by hand once
## a night, and the mobs around it are stunned.

const IMP: String = "res://resources/mobs/shadow_imp.tres"
const BEAST: String = "res://resources/mobs/bramble_beast.tres"
const MOON_EATER: String = "res://resources/mobs/moon_eater.tres"
const SPOT: Vector3 = Vector3(5.0, 0, 5.0)
const OTHER: Vector3 = Vector3(-4.0, 0, 5.5)
const BESIDE: Vector3 = Vector3(0, 0, 1.2)


func run() -> void:
	await _run_opened_scenario()
	await _run_stun_scenario()
	await _run_once_a_night_scenario()
	await _run_by_hand_scenario()
	await _run_continue_scenario()
	await _close_main()


func _run_opened_scenario() -> void:
	print("smoke: --- camp bell: unlocked, one at a time ---")
	await _start_fresh_run()
	TimeManager.stop()
	_hold_heroes()
	_raise_rank(2)
	var bell: BuildingDefinition = BuildManager.get_definition(&"camp_bell")
	Profile.record_chapter_won(1)
	_check(not BuildOffer.is_on(bell), "winning Chapter 1 does not open it")
	Profile.record_chapter_won(2)
	_check(BuildOffer.is_on(bell) and BuildManager.get_known_definitions().has(bell), "winning Chapter 2 does")
	var blueprint: Building = BuildManager.place_blueprint(bell, Transform3D(Basis(), SPOT), bell.cost)
	_check(BuildOffer.reason_off(bell) == BuildOffer.ONE_AT_A_TIME, "not a second while it is under construction")
	await _to_night()
	Party.player_hero().global_position = SPOT + BESIDE
	await _press_e()
	_check(not CampBell.is_rung_tonight(), "a blueprint cannot be rung")
	blueprint.complete_construction()
	_check(BuildOffer.reason_off(bell) == BuildOffer.ONE_AT_A_TIME, "nor while it stands")


func _run_stun_scenario() -> void:
	print("smoke: --- camp bell: who it stuns ---")
	await _start_fresh_run()
	await _to_night()
	var hero: Hero = _hold_heroes()
	hero.global_position = SPOT + BESIDE
	var bell: CampBell = await _bell()
	var near: Mob = _spawn_mob(load(IMP) as MobDefinition, SPOT + Vector3(7.5, 0, 0))
	var beast: Mob = _spawn_mob(load(BEAST) as MobDefinition, SPOT + Vector3(0, 0, 7.5))
	var far: Mob = _spawn_mob(load(IMP) as MobDefinition, SPOT + Vector3(9.5, 0, 0))
	var boss: Mob = _spawn_mob(load(MOON_EATER) as MobDefinition, SPOT + Vector3(0, 0, -4.0))
	for mob: Mob in [near, beast, far, boss]:
		mob.set_physics_process(false)
	_check(bell.ring() and CampBell.is_rung_tonight(), "by night it rings")
	_check(near.is_stunned() and beast.is_stunned(), "an imp and a beast within 8 m are stunned")
	_check(not far.is_stunned(), "an imp farther off is not")
	_check(not boss.is_stunned(), "nor the Moon-Eater beside it")
	_check(near.get_node_or_null("Dazed") != null and boss.get_node_or_null("Dazed") == null, "stars over them show who is")
	await _clear_staged_mobs()

	# On its feet and walking, then held for 3 s.
	await _to_dawn()
	await _to_night()
	var imp: Mob = _spawn_mob(load(IMP) as MobDefinition, SPOT + Vector3(6.0, 0, -4.0))
	var start: Vector3 = imp.global_position
	_check(await _wait_until(func() -> bool: return Ground.distance(imp.global_position, start) > 0.4, 6.0), "an imp comes")
	_check(bell.ring(), "the bell rings the next night")
	start = imp.global_position
	# Counted in physics steps: a long frame can hold the end of the stun
	# and the imp's next steps.
	var held: Array[float] = [0.0, 0.0]  # seconds, metres
	var tick: Callable = func() -> void:
		if imp.is_stunned():
			held[0] += get_physics_process_delta_time()
			held[1] = maxf(held[1], Ground.distance(imp.global_position, start))
	get_tree().physics_frame.connect(tick)
	_check(await _wait_until(func() -> bool: return not imp.is_stunned(), 6.0) and absf(held[0] - 3.0) < 0.1, "it is held for 3 s")
	get_tree().physics_frame.disconnect(tick)
	_check(held[1] < 0.05, "where it stood")
	_check(await _wait_until(func() -> bool: return Ground.distance(imp.global_position, start) > 0.5, 6.0), "and then comes on")
	_check(imp.get_node_or_null("Dazed") == null, "without the stars")
	await _clear_staged_mobs()

	# A beast's blow already on its way does not land.
	await _to_dawn()
	await _to_night()
	var swinging: Mob = _spawn_mob(load(BEAST) as MobDefinition, bell.global_position + Vector3(0, 0, -1.6))
	_check(await _wait_until(func() -> bool: return swinging.state == Mob.State.ATTACKING, 8.0), "a beast swings at the bell")
	var hp: int = bell.current_hp
	_check(bell.ring(), "which is rung meanwhile")
	await _wait(1.0)
	_check(bell.current_hp == hp, "its blow does not land")
	await _clear_staged_mobs()


func _run_once_a_night_scenario() -> void:
	print("smoke: --- camp bell: once a night ---")
	await _start_fresh_run()
	_hold_heroes()
	var bell: CampBell = await _bell()
	_check(bell.reason_off() == CampBell.BY_NIGHT_ONLY and not bell.ring(), "it does not ring by day")
	_check(bell.looks_ready(), "though it looks ready")
	BuildingCard.open_for(bell)
	await get_tree().process_frame
	_check(_label_on_screen(_card(), "Ring it by night, once a night"), "and its card says when")
	await _to_night()
	_check(bell.reason_off() == "" and bell.ring(), "by night it does")
	_check(not bell.looks_ready(), "then it looks spent")
	await get_tree().process_frame
	_check(_label_on_screen(_card(), CampBell.ALREADY_RUNG), "and its card says so")
	_check(bell.reason_off() == CampBell.ALREADY_RUNG and not bell.ring(), "and does not ring a second time")
	bell.take_damage(9999)
	await get_tree().process_frame
	bell = await _bell(OTHER)
	_check(not bell.looks_ready() and not bell.ring(), "nor does another put up in its place that night")
	await _to_dawn()
	_check(not CampBell.is_rung_tonight() and bell.looks_ready(), "dawn makes it ready again")
	await _to_night()
	_check(bell.ring(), "and it rings the next night")


func _run_by_hand_scenario() -> void:
	print("smoke: --- camp bell: by hand ---")
	await _start_fresh_run()
	var hero: Hero = _hold_heroes()
	var player: PlayerController = hero as PlayerController
	var bell: CampBell = await _bell()
	await _click(bell, MOUSE_BUTTON_RIGHT)
	_check(player.command != PlayerController.Command.RING and _said(CampBell.BY_NIGHT_ONLY), "a right-click by day only says why not")
	await _to_night()
	hero.set_physics_process(true)
	await _click(bell, MOUSE_BUTTON_RIGHT)
	_check(player.command == PlayerController.Command.RING, "a right-click by night sends the hero over")
	_check(not CampBell.is_rung_tonight(), "who has to get there first")
	_check(await _wait_until(func() -> bool: return CampBell.is_rung_tonight(), 10.0)
		and Ground.distance(hero.global_position, SPOT) < 2.5, "and rings it")
	_check(not player.has_command(), "and is done")
	await _press_e()
	_check(_said(CampBell.ALREADY_RUNG), "E beside it says it has been rung")

	await _to_dawn()
	await _to_night()
	hero.set_physics_process(false)
	hero.global_position = Vector3(0, 0, 5)
	await _press_e()
	_check(not CampBell.is_rung_tonight(), "E away from it does not ring it")
	bell.take_damage(30)
	ResourceManager.add(&"wood", 10)
	hero.set_physics_process(true)
	await _click(bell, MOUSE_BUTTON_RIGHT)
	_check(player.command == PlayerController.Command.REPAIR, "a right-click on a damaged one repairs it")
	_check(await _wait_until(func() -> bool: return bell.current_hp == bell.get_max_hp(), 20.0) and not CampBell.is_rung_tonight(),
		"without ringing it")
	bell.take_damage(30)
	hero.set_physics_process(false)
	hero.global_position = SPOT + BESIDE
	await _press_e()
	_check(CampBell.is_rung_tonight() and bell.current_hp < bell.get_max_hp(), "E rings it, damaged as it is")

	# With the mobs about, when it is wanted.
	await _to_dawn()
	await _to_night()
	bell.repair(100)
	hero.global_position = Vector3(0, 0, 5)
	hero.set_physics_process(true)
	var behind: Mob = _still_mob(IMP, SPOT + Vector3(0, 0, -1.2))
	await _click(bell, MOUSE_BUTTON_RIGHT)
	_check(player.command == PlayerController.Command.RING, "a right-click on the bell is not taken for one on the imp just behind it")
	_check(await _wait_until(func() -> bool: return is_instance_valid(behind) and behind.is_stunned(), 10.0), "and the imp is stunned")
	await _clear_staged_mobs()
	hero.set_physics_process(false)

	# The companion leaves it alone, whatever its task.
	await _to_dawn()
	await _to_night()
	bell.repair(100)
	hero.global_position = Vector3(-14, 0, -14)
	var companion: Hero = Party.companion()
	companion.global_position = SPOT + BESIDE
	companion.set_physics_process(true)
	_spawn_mob(load(IMP) as MobDefinition, SPOT + Vector3(3.0, 0, 3.0))
	GameManager.assign_companion_task(2)
	await _wait(3.0)
	_check(not CampBell.is_rung_tonight(), "the companion beside it does not ring it")
	await _clear_staged_mobs()


func _run_continue_scenario() -> void:
	print("smoke: --- camp bell: continued ---")
	await _start_fresh_run()
	_hold_heroes()
	var bell: CampBell = await _bell()
	await _to_night()
	bell.ring()
	await _to_dawn()
	await _continue_from(SaveManager.parse(SaveManager.serialize(RunSession.snapshot())))
	_hold_heroes()
	bell = _building_at(SPOT) as CampBell
	_check(bell != null and bell.is_built() and bell.looks_ready(), "Continue has the bell, ready")
	await _to_night()
	_check(bell.ring(), "and it rings that night")
	await _start_fresh_run()
	await _to_night()
	_check(not CampBell.is_rung_tonight(), "a new run knows nothing of it")


# --- Helpers -----------------------------------------------------------------

func _bell(where: Vector3 = SPOT) -> CampBell:
	return await _built(&"camp_bell", where, {}) as CampBell


## The next night, without its own mobs and with the clock stopped.
func _to_night() -> void:
	get_tree().get_first_node_in_group("mob_spawner").process_mode = Node.PROCESS_MODE_DISABLED
	TimeManager.is_running = true
	_skip_to_night()
	TimeManager.stop()
	await _clear_staged_mobs()


## The dawn after this night, the clock stopped.
func _to_dawn() -> void:
	TimeManager.is_running = true
	TimeManager.skip_phase()
	TimeManager.stop()
	await get_tree().process_frame


func _press_e() -> void:
	for pressed in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = KEY_E
		key.physical_keycode = KEY_E
		key.pressed = pressed
		Input.parse_input_event(key)
	Input.flush_buffered_events()
	await get_tree().process_frame


## Whether `text` floats somewhere in the camp.
func _said(text: String) -> bool:
	return get_tree().current_scene.find_children("*", "Label3D", true, false).any(func(label: Label3D) -> bool:
		return label.text == text)
