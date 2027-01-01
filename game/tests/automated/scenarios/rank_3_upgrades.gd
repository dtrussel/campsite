extends "res://tests/automated/building_scenario.gd"

## What a wall and a Glow Lantern become at camp rank 3: the Bramble Wall
## pricks what bites it, the Big Lantern reaches 7 m. omens.gd has the
## Big Lantern on a Dark Night.

## Between the campfire and where the mobs come from.
const IN_THE_WAY: Vector3 = Vector3(0, 0, -6.0)
const FROM: Vector3 = Vector3(0, 0, -8.0)
const LANTERN_AT: Vector3 = Vector3(-10.0, 0, 2.0)
const IMP: String = "res://resources/mobs/shadow_imp.tres"
const BEAST: String = "res://resources/mobs/bramble_beast.tres"

var _bites: int = 0


func run() -> void:
	await _start_fresh_run()
	_hold_heroes()
	TimeManager.stop()
	_raise_rank(3)
	await _check_fence_to_bramble_wall()
	await _check_bites()
	await _check_lantern()
	await _close_main()


func _check_fence_to_bramble_wall() -> void:
	print("smoke: --- rank 3 upgrades: a fence all the way to a Bramble Wall ---")
	var fence: Building = await _built(&"wooden_fence", IN_THE_WAY, {&"wood": 3})
	fence.take_damage(10)
	await _become(fence, &"reinforced_wall")
	await _become(_building_at(IN_THE_WAY), &"bramble_wall")
	var wall: Building = _building_at(IN_THE_WAY)
	_check(wall is BrambleWall and wall.get_max_hp() == 150 and wall.current_hp == 140, "the Bramble Wall has a wall's HP, less the fence's 10")
	_check(wall.paid_cost() == {&"wood": 7, &"stone": 3, &"clay": 2, &"scrap": 2}, "it knows all three payments (%s)" % [wall.paid_cost()])
	_check(Dismantle.refund_of(wall) == {&"wood": 3, &"stone": 1, &"clay": 1, &"scrap": 1}, "and dismantling gives back half of them")


func _check_bites() -> void:
	print("smoke: --- rank 3 upgrades: biting the Bramble Wall ---")
	var wall: Building = _building_at(IN_THE_WAY)
	for path in [IMP, BEAST]:
		var mob: Mob = await _bite_twice(wall, path)
		_check(_bites >= 2 and mob.current_hp == mob.max_hp() - _bites * 4,
			"%s loses 4 HP a bite (%d bites, %d of %d HP)" % [mob.definition.display_name, _bites, mob.current_hp, mob.max_hp()])
		await _gone(mob)
	var last: Mob = _spawn_mob(load(IMP) as MobDefinition, FROM)
	last.current_hp = 4
	_check(await _wait_until(func() -> bool: return not is_instance_valid(last) or not last.is_alive(), 15.0),
		"the thorns can finish an imp")
	await _gone(last)
	var finisher: Mob = _still_mob(IMP, FROM)
	wall.take_damage(9999, finisher)
	_check(finisher.current_hp == finisher.max_hp() - 4, "the bite that brings it down pricks too")
	await _gone(finisher)
	var plain: Building = await _built(&"reinforced_wall", IN_THE_WAY, null)
	var imp: Mob = await _bite_twice(plain, IMP)
	_check(_bites >= 2 and imp.current_hp == imp.max_hp(), "a plain wall does nothing to it")
	await _gone(imp)
	plain.take_down()


func _check_lantern() -> void:
	print("smoke: --- rank 3 upgrades: the Big Lantern ---")
	var speed: float = (load(IMP) as MobDefinition).move_speed
	var lantern: Building = await _built(&"glow_lantern", LANTERN_AT, null)
	var before: float = _light_range(lantern)
	_check(is_equal_approx(await _speed_at(6.0), speed), "6 m from a Glow Lantern an imp walks as fast as ever")
	await _become(lantern, &"big_lantern")
	lantern = _building_at(LANTERN_AT)
	_check(lantern.definition.id == &"big_lantern", "it becomes a Big Lantern")
	_check(is_equal_approx(await _speed_at(6.0), speed * 0.4), "which slows an imp at 6 m")
	_check(is_equal_approx(await _speed_at(7.6), speed), "but not past 7 m")
	_check(is_equal_approx(_light_range(lantern) / before, 7.0 / 5.0), "and its light reaches as much farther")
	var zapped: Mob = _still_mob(IMP, LANTERN_AT + Vector3(6.0, 0, 0))
	_check(await _wait_until(func() -> bool: return zapped.current_hp < zapped.max_hp(), 4.0), "it zaps an imp at 6 m")
	await _gone(zapped)
	_check(lantern.find_children("*", "Torch", true, false)[0].burn_damage == 3, "for 3 damage a second")
	await _built(&"big_lantern", LANTERN_AT + Vector3(0, 0, 3.0), null)
	await _built(&"glow_lantern", LANTERN_AT + Vector3(3.0, 0, 0), null)
	_check(is_equal_approx(await _speed_at(6.0), speed * 0.4), "three lanterns slow it no more than one")


# --- Helpers -----------------------------------------------------------------

## Orders the first upgrade of `building`, paid for exactly, and works it up.
func _become(building: Building, id: StringName) -> void:
	var option: UpgradeOption = building.definition.upgrades[0]
	var cost: Dictionary = Upgrade.cost_of(building, option)
	for item in cost:
		ResourceManager.add(item, int(cost[item]) - ResourceManager.get_count(item))
	_check(option.becomes == id and Upgrade.order(building, option), "a %s can be made a %s" % [building.definition.display_name, option.result().display_name])
	building.add_build_progress(10.0)
	await get_tree().physics_frame
	await get_tree().physics_frame


## A mob walks up to `wall` and has bitten it twice or more.
func _bite_twice(wall: Building, path: String) -> Mob:
	_bites = 0
	var count: Callable = func(_hp: int) -> void: _bites += 1
	wall.damaged.connect(count)
	var mob: Mob = _spawn_mob(load(path) as MobDefinition, FROM)
	await _wait_until(func() -> bool: return _bites >= 2, 20.0)
	mob.set_physics_process(false)
	wall.damaged.disconnect(count)
	return mob


## How fast an imp walks `away` metres from the lantern.
func _speed_at(away: float) -> float:
	var imp: Mob = _spawn_mob(load(IMP) as MobDefinition, LANTERN_AT + Vector3(-away, 0, 0))
	# Looked at every physics step: in one long frame it walks far enough
	# to be at another distance.
	var end: int = Engine.get_physics_frames() + 5 * Engine.physics_ticks_per_second
	while imp.velocity.length() <= 0.1 and Engine.get_physics_frames() < end:
		await get_tree().physics_frame
	var speed: float = imp.velocity.length()
	await _gone(imp)
	return speed


func _light_range(lantern: Building) -> float:
	return (lantern.find_children("*", "OmniLight3D", true, false)[0] as OmniLight3D).omni_range


func _gone(mob: Mob) -> void:
	if is_instance_valid(mob):
		mob.queue_free()
	await get_tree().process_frame
