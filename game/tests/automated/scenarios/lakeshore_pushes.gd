extends "res://tests/automated/scenarios/pushes.gd"

## Pushes at the Lakeshore: each is warned of on every one of its sides,
## up to three, and its mobs rise there and nowhere else.

## The most sides a push was warned of.
var _most_sides: int = 0


func run() -> void:
	print("smoke: --- lakeshore pushes scenario ---")
	await _check_every_push_of(1)
	_check(_most_sides == 1, "night 1 comes from one side at a time")
	await _check_every_push_of(3)
	_check(_most_sides == 3, "night 3 from up to three")
	await _close_main()


## Plays `night`, each push beaten once it is all out.
func _check_every_push_of(night: int) -> void:
	await _start_night(night, _run_with_three_sides())
	_spawner.mob_cap = 99
	var plan: Array[WavePush] = _spawner.plan_night(night)
	for i in plan.size():
		var before: int = _came.size()
		_check(await _wait_until(func() -> bool: return _warnings().size() == i + 1, 45.0), "night %d: push %d is warned of" % [night, i + 1])
		var points: Array = _warnings()[i]["points"]
		_check(_same_places(points, _lanes_of(plan[i])), "on each of its sides, and only there (%s)" % [plan[i].sides])
		_most_sides = maxi(_most_sides, points.size())
		if points.size() == 3:
			await _check_three_badges()
		await _wait_until(func() -> bool: return _came.size() >= before + plan[i].arrivals.size(), 25.0)
		_check(_came.size() == before + plan[i].arrivals.size() and _same_sides(_came.slice(before), points),
			"all its %d mobs rise there and nowhere else" % plan[i].arrivals.size())
		_beat_mobs()
	_check(await _wait_until(func() -> bool: return not TimeManager.is_night(), 3.0), "the last one beaten, dawn comes")


## The HUD's own warning of three sides, which the recorder stands in for.
func _check_three_badges() -> void:
	var points: Array[Vector3] = []
	points.assign(_warnings()[-1]["points"])
	_hud().call(&"show_push_warning", points, 5.0)
	await get_tree().process_frame
	await get_tree().process_frame
	var spots: Array[Vector2] = (_hud().find_children("*", "PushWarning", true, false)[0] as PushWarning).spots()
	var screen: Rect2 = (_hud() as CanvasLayer).get_viewport().get_visible_rect()
	var reach: float = PushWarning.BADGE_REACH
	_check(spots.size() == 3 and spots.all(func(spot: Vector2) -> bool: return screen.grow(-reach).has_point(spot)),
		"the HUD marks all three on the screen (%s)" % [spots])
	_check(spots[0].distance_to(spots[1]) > reach * 2.0 and spots[1].distance_to(spots[2]) > reach * 2.0 and spots[0].distance_to(spots[2]) > reach * 2.0,
		"none over another")
	_hud().call(&"hide_push_warning")


## A Lakeshore run in which a push of night 3 comes from all three sides.
func _run_with_three_sides() -> RunConfig:
	var run_config: RunConfig = _run_of(RunConfig.for_lakeshore())
	run_config.wave_seed = 3
	return run_config


## Where the lanes of `push`'s sides begin.
func _lanes_of(push: WavePush) -> Array:
	var out: Array = []
	for lane in RunSession.config.campsite().lanes:
		if push.sides.has(lane.side):
			out.append(Vector3(lane.spawn.x, 0.0, lane.spawn.y))
	return out


func _same_places(some: Array, others: Array) -> bool:
	return some.size() == others.size() and some.all(func(one: Vector3) -> bool:
		return others.any(func(other: Vector3) -> bool: return one.distance_to(other) < 0.5))
