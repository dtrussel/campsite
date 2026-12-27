extends "res://tests/automated/smoke_scenario.gd"

## Defending the fire without orders: the companion on Guard, and the
## player's hero on auto-fight, both see to a mob at the campfire.

const IMP: String = "res://resources/mobs/shadow_imp.tres"


func run() -> void:
	print("smoke: --- camp defence scenario ---")
	await _check_guard_minds_the_fire()
	await _check_auto_fight_minds_the_fire()
	await _close_main()


## An imp behind a fence is nearer to the companion, but the one at the
## campfire comes first; and they go round the fence for the other.
func _check_guard_minds_the_fire() -> void:
	await _start(Vector3(1.5, 0, 3.0))
	var guard: Companion = Party.companion() as Companion
	_spawn_building(&"wooden_fence", _campfire().global_position + Vector3(0, 0, 4.5))
	await _wait(1.0)  # the paths take in the fence
	_still_imp(Vector3(0, 0, 5.0))
	var at_fire: Mob = _still_imp(Vector3(-1.8, 0, 0))
	guard.set_task(Companion.Task.GUARD_BASE)
	_check(await _wait_until(func() -> bool: return not _is_standing(at_fire), 12.0), "on Guard the companion beats the imp at the campfire")
	_check(await _wait_until(func() -> bool: return _mobs().is_empty(), 12.0), "and then the one at the fence, still near the fire")
	_check(await _wait_until(func() -> bool: return _from_fire(guard) <= guard.guard_radius, 6.0), "and stays by the fire")


## Leo stands by the fire with no command, an imp at its far side.
func _check_auto_fight_minds_the_fire() -> void:
	await _start(Vector3(-9, 0, 0))
	Party.player_hero().global_position = _campfire().global_position + Vector3(1.8, 0, 1.8)
	(Party.player_hero() as PlayerController).auto_attack = true
	var at_fire: Mob = _still_imp(Vector3(-1.8, 0, 0))
	_check(await _wait_until(func() -> bool: return not _is_standing(at_fire), 10.0), "on auto-fight Leo beats an imp at the far side of the campfire")


## A fresh run with Leo out of the way and the companion idle at
## `companion_at` from the fire.
func _start(companion_at: Vector3) -> void:
	await _clear_staged_mobs()
	await _start_fresh_run()
	Party.player_hero().global_position = _campfire().global_position + Vector3(14, 0, 14)
	Party.companion().global_position = _campfire().global_position + companion_at


## An imp that stands still at `offset` from the fire.
func _still_imp(offset: Vector3) -> Mob:
	var mob: Mob = _spawn_mob(load(IMP) as MobDefinition, _campfire().global_position + offset)
	mob.set_physics_process(false)
	return mob


func _mobs() -> Array[Node]:
	return get_tree().get_nodes_in_group("mobs")


func _is_standing(mob: Mob) -> bool:
	return is_instance_valid(mob) and mob.is_alive()


func _from_fire(hero: Hero) -> float:
	return _flat(hero.global_position).distance_to(_flat(_campfire().global_position))
