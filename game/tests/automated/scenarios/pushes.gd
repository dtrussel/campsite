extends "res://tests/automated/smoke_scenario.gd"

## A night's wave arrives as pushes: a warning of the sides, the mobs, a
## breather, and an early dawn once the last push is beaten.

var _spawner: MobSpawner = null
var _recorder: AnnouncementRecorder = null
## Every mob that came this night: its "side" (where it rose) and the
## "time", in seconds into the night.
var _came: Array[Dictionary] = []


func run() -> void:
	print("smoke: --- pushes scenario ---")
	await _check_warning_breather_and_early_dawn()
	await _check_dragging_push()
	await _check_mob_cap()
	await _check_late_mobs_come_from_the_marked_sides()
	await _check_dawn_takes_the_warning_down()
	await _check_hud_draws_the_warning()
	await _close_main()


## Night 1, both pushes beaten as soon as they are out.
func _check_warning_breather_and_early_dawn() -> void:
	await _start_night(1)
	var plan: Array[WavePush] = _spawner.plan_night(1)

	# The first push: the warning, then its mobs from the sides it named.
	_check(await _wait_until(func() -> bool: return _warnings().size() == 1, 6.0), "a warning comes before the first push")
	var warned_at: float = _night_time()
	_check(_came.is_empty(), "no mob has come yet")
	_check(await _wait_until(func() -> bool: return not _came.is_empty(), 8.0), "then its mobs come")
	_check(_came[0]["time"] - warned_at > 3.5 and _came[0]["time"] - warned_at < 6.5,
		"about 5 s after the warning (%.1f s)" % (_came[0]["time"] - warned_at))
	await _wait_until(func() -> bool: return _came.size() >= plan[0].arrivals.size(), 6.0)
	_check(_came.size() == plan[0].arrivals.size() and _same_sides(_came, _warnings()[0]["points"]),
		"all of them from the sides it marked (%s)" % [_warnings()[0]["points"]])

	# Beaten: a breather, then the second push, well before it had to come.
	_beat_mobs()
	var beaten_at: float = _night_time()
	var first_push: int = _came.size()
	_check(await _wait_until(func() -> bool: return _came.size() > first_push, 20.0), "the second push comes once the first is beaten")
	var breather: float = _came[first_push]["time"] - beaten_at
	_check(breather > 10.5 and breather < 14.0 and _came[first_push]["time"] < plan[1].starts_by - 5.0,
		"after a breather of about 12 s (%.1f s)" % breather)
	_check(_warnings().size() == 2, "it had its own warning")
	await _wait_until(func() -> bool: return _came.size() >= first_push + plan[1].arrivals.size(), 6.0)
	_check(_same_sides(_came.slice(first_push), _warnings()[1]["points"]), "and comes from the sides it marked")
	_check(TimeManager.is_night(), "the night goes on while its mobs stand")
	_beat_mobs()
	_check(await _wait_until(func() -> bool: return not TimeManager.is_night(), 3.0), "the last push beaten, dawn comes early")


## Night 1 with the first push never beaten: the second comes all the
## same, by its latest start.
func _check_dragging_push() -> void:
	await _start_night(1)
	var plan: Array[WavePush] = _spawner.plan_night(1)
	var first_push: int = plan[0].arrivals.size()
	_check(await _wait_until(func() -> bool: return _came.size() > first_push, plan[1].starts_by + 5.0),
		"a push that drags on does not hold up the next")
	_check(absf(_night_time() - plan[1].starts_by) < 2.0 and _mobs().size() > first_push,
		"it comes at its latest start with the first still standing (%.1f s)" % _night_time())


## Night 3 with room for 3 mobs: the others wait until one falls.
func _check_mob_cap() -> void:
	await _start_night(3)
	_spawner.mob_cap = 3
	var most: Array[int] = [0]
	var past_two_pushes: Callable = func() -> bool:
		most[0] = maxi(most[0], _mobs().size())
		return _warnings().size() >= 2 and _night_time() > _spawner.plan_night(3)[1].starts_by + 3.0
	_check(await _wait_until(past_two_pushes, 60.0), "two pushes of night 3 start")
	_check(most[0] == 3 and _came.size() == 3, "with a cap of 3 never more than 3 mobs are on the field (%d, %d came)" % [most[0], _came.size()])
	(_mobs()[0] as Mob).take_damage(99999, null)
	_check(await _wait_until(func() -> bool: return _came.size() == 4, 3.0) and _mobs().size() == 3,
		"one falls, and a waiting one takes its place")


## Night 3 with room for 3 mobs, so that most of the first push still waits
## when the second is marked: they come with it, from its sides.
func _check_late_mobs_come_from_the_marked_sides() -> void:
	await _start_night(3)
	var plan: Array[WavePush] = _spawner.plan_night(3)
	_check(plan[0].sides != plan[1].sides, "the two pushes have different sides (%s, %s)" % [plan[0].sides, plan[1].sides])
	_spawner.mob_cap = 3
	await _wait_until(func() -> bool: return _warnings().size() == 2, plan[1].starts_by)
	var before: int = _came.size()
	_beat_mobs()
	_check(await _wait_until(func() -> bool: return _came.size() > before, 8.0), "the field cleared, more mobs come")
	_check(_came[before]["time"] >= plan[1].starts_by - 0.1, "none before the push they were marked for (%.1f s)" % _came[before]["time"])
	_spawner.mob_cap = 99
	var both: int = plan[0].arrivals.size() + plan[1].arrivals.size()
	_check(await _wait_until(func() -> bool: return _came.size() == both, 20.0), "all of both pushes come (%d of %d)" % [_came.size(), both])
	_check(_same_sides(_came.slice(before), _warnings()[1]["points"]), "each of them from the sides marked last")
	_beat_mobs()
	var beaten_at: float = _night_time()
	_check(await _wait_until(func() -> bool: return _came.size() > both, 20.0), "the third push comes")
	_check(_came[both]["time"] - beaten_at > 10.5 and _came[both]["time"] - beaten_at < 14.0,
		"after a breather (%.1f s)" % (_came[both]["time"] - beaten_at))


## A night that ends under a warning (the debug skip) takes it down.
func _check_dawn_takes_the_warning_down() -> void:
	await _start_night(1)
	await _wait_until(func() -> bool: return _warnings().size() == 1, 6.0)
	TimeManager.skip_phase()
	var last: Dictionary = {}
	for entry in _recorder.handed:
		if entry["kind"] == &"push_warning":
			last = entry
	_check(not last.is_empty() and not last["shown"], "dawn takes a warning still up down")


## The real HUD, as the camp's display, marks each side it is handed at
## the screen's edge and in the world, until the push starts.
func _check_hud_draws_the_warning() -> void:
	await _start_fresh_run()
	var north: Vector3 = Vector3(0, 0, -16)
	var east: Vector3 = Vector3(16, 0, 0)
	var points: Array[Vector3] = [north, east]
	_hud().call(&"show_push_warning", points, 5.0)
	await get_tree().process_frame
	await get_tree().process_frame
	var found: Array = _hud().find_children("*", "PushWarning", true, false)
	_check(found.size() == 1 and (found[0] as Control).is_visible_in_tree(), "the HUD draws the warning it is handed")
	if found.size() == 1:
		var spots: Array[Vector2] = (found[0] as PushWarning).spots()
		var screen: Rect2 = (found[0] as Control).get_viewport_rect()
		var middle: Vector2 = screen.get_center()
		_check(spots.size() == 2 and screen.has_point(spots[0]) and screen.has_point(spots[1])
			and spots[0].y < middle.y - 100.0 and absf(spots[0].x - middle.x) < 300.0
			and spots[1].x > middle.x + 300.0 and absf(spots[1].y - middle.y) < 200.0,
			"north is marked at the top of the screen and east at the right (%s)" % [spots])
	_check(points.all(func(point: Vector3) -> bool: return _world_marks().any(func(at: Vector3) -> bool:
		return at.distance_to(point) < 0.5)), "each side has its mark in the world")
	_check(await _wait_until(func() -> bool:
		return _hud().find_children("*", "PushWarning", true, false).is_empty() and _world_marks().is_empty(), 7.0),
		"the marks go once the push starts")


func _world_marks() -> Array:
	return get_tree().get_nodes_in_group(PushMark.GROUP).map(func(mark: Node3D) -> Vector3: return mark.global_position)


func _beat_mobs() -> void:
	for mob in _mobs():
		(mob as Mob).take_damage(99999, null)


## A fresh run (`run_config`, or one in Hollow Wood) at the start of night `night`, with a recorder as the
## display. The companion stands idle.
func _start_night(night: int, run_config: RunConfig = null) -> void:
	# The mobs of the run before stand on the test root, not in its camp;
	# with the camp closed no more of them come.
	await _close_main()
	await _clear_staged_mobs()
	await _start_fresh_run(run_config)
	_recorder = AnnouncementRecorder.new()
	Announcements.register_display(_recorder)
	(Party.companion() as Companion).set_task(Companion.Task.IDLE)
	_spawner = get_tree().get_first_node_in_group("mob_spawner") as MobSpawner
	_came.clear()
	_spawner.mob_spawned.connect(func(mob: Node3D, _definition: MobDefinition) -> void:
		mob.set_physics_process(false)  # held where it rose
		_came.append({"side": mob.global_position, "time": _night_time()}))
	TimeManager.day_number = night
	_skip_to_night()


func _night_time() -> float:
	return TimeManager.night_seconds - TimeManager.remaining_seconds


## The push warnings handed to the display, in order.
func _warnings() -> Array[Dictionary]:
	return _recorder.handed.filter(func(entry: Dictionary) -> bool:
		return entry["kind"] == &"push_warning" and entry["shown"])


## Whether the mobs in `came` rose at every one of `points` and nowhere
## else.
func _same_sides(came: Array[Dictionary], points: Array) -> bool:
	var rose: Array = came.map(func(entry: Dictionary) -> Vector3: return entry["side"])
	return rose.all(func(side: Vector3) -> bool: return points.any(func(p: Vector3) -> bool: return p.distance_to(side) < 0.5)) \
		and points.all(func(p: Vector3) -> bool: return rose.any(func(side: Vector3) -> bool: return p.distance_to(side) < 0.5))
