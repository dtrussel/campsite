extends "res://tests/automated/building_scenario.gd"

## A Gate that is no longer what or where it was built: moved into a gap
## between two fences, and upgraded. Heroes pass it and mobs do not.

const NEAR: Vector3 = Vector3(4.0, 0, 4.0)
const GAP: Vector3 = Vector3(-1.0, 0, 7.0)
const FENCE: float = 1.6
const WALK_SECONDS: float = 12.0


func run() -> void:
	await _run_moved_scenario()
	await _run_reinforced_scenario()


func _run_moved_scenario() -> void:
	print("smoke: --- a moved gate ---")
	await _start_camp()
	var gate: Gate = await _built(&"gate", NEAR, null) as Gate
	await _click(gate, MOUSE_BUTTON_LEFT)
	await _press_action("Move")
	await _aim(GAP)
	await _click_at(GAP, MOUSE_BUTTON_LEFT)
	_check(gate.global_position.distance_to(GAP) < 0.01, "from its card a Gate is moved into a gap in the fences")
	await _check_stops_mobs_only(gate)


func _run_reinforced_scenario() -> void:
	print("smoke: --- a reinforced gate ---")
	await _start_camp()
	_raise_rank(2)
	var gate: Building = await _built(&"gate", GAP, {&"wood": 4})
	gate.take_damage(15)
	for item in [&"wood", &"stone", &"clay", &"scrap"]:
		ResourceManager.add(item, 5)
	_check(Upgrade.order(gate, gate.definition.upgrades[0]), "a Gate is ordered to become a Reinforced Gate")
	gate.add_build_progress(20.0, Party.player_hero())
	await get_tree().process_frame
	var better: Gate = _building_at(GAP) as Gate
	_check(better != null and better.definition.id == &"reinforced_gate" and better.get_max_hp() == 150 and better.current_hp == 135,
		"finished, it has 150 HP less the damage the Gate had")
	await _check_stops_mobs_only(better)


## A camp by day with two fences and a gap between them.
func _start_camp() -> void:
	await _start_fresh_run()
	TimeManager.stop()
	_hold_heroes()
	for side in [-1, 1]:
		await _built(&"wooden_fence", GAP + Vector3(side * FENCE, 0, 0), null)


func _check_stops_mobs_only(gate: Gate) -> void:
	await _paths_avoid([GAP + Vector3(FENCE, 0, 0), GAP - Vector3(FENCE, 0, 0)])
	var player: Hero = Party.player_hero()
	player.global_position = GAP + Vector3(0, 0, -1.5)
	player.set_physics_process(true)
	player.call("command_move", GAP + Vector3(0, 0, 1.5))
	_check(await _passes(player, gate), "the player's hero walks through it")
	player.set_physics_process(false)
	var companion: Companion = Party.companion() as Companion
	player.global_position = GAP + Vector3(0, 0, 4.0)
	companion.global_position = GAP + Vector3(0, 0, -1.5)
	companion.set_task(Companion.Task.FOLLOW_PLAYER)
	companion.set_physics_process(true)
	_check(await _passes(companion, gate), "and so does the companion")
	_check(companion.unstuck_count == 0, "without climbing over it")
	companion.set_physics_process(false)

	player.global_position = Vector3(8, 0, -8)
	companion.global_position = Vector3(-8, 0, -8)
	# Straight on its way to the campfire.
	var imp: Mob = _spawn_mob(load("res://resources/mobs/shadow_imp.tres") as MobDefinition,
		GAP + _campfire().global_position.direction_to(GAP) * 1.4)
	var hp: int = gate.current_hp
	_check(await _wait_until(func() -> bool: return gate.current_hp < hp, WALK_SECONDS), "a mob has to bite it")
	_check(gate.to_local(imp.global_position).z > 0.0 and not gate.is_open, "and stays outside")
	await _clear_staged_mobs()


## Whether `who` comes out on the far side, by way of `gate`.
func _passes(who: Hero, gate: Gate) -> bool:
	var passed: Array[bool] = [false]
	# Looked at every physics tick: a long frame can hold the whole passage.
	var look: Callable = func() -> void:
		passed[0] = passed[0] or gate.distance_to_footprint(who.global_position) < 0.05
	get_tree().physics_frame.connect(look)
	var is_out: bool = await _wait_until(func() -> bool: return gate.to_local(who.global_position).z > 0.9, WALK_SECONDS)
	get_tree().physics_frame.disconnect(look)
	return is_out and passed[0]
