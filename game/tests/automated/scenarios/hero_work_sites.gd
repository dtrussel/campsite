extends "res://tests/automated/smoke_scenario.gd"

## Hero work sites: a hero works a work site the same way in either role.
## The role only chooses the site (a pointer command for the player's
## hero, the Repair task for the companion) and walks the hero into
## reach. Each check runs against both roles: a blueprint in reach is
## built to completion and the kid cheers, working from within the one
## build reach, the head on the site; a damaged building is repaired a
## wood per tap at the role's tap interval, from within the one repair
## reach, the head on the building; a repair re-ordered just after a tap
## taps again at once (the interval only paces one continuing repair);
## running out of wood stops the work
## with the wood popup (the player's hero ends idle, the companion guards
## the camp); going Down mid-work stops the work at once.

## How close to a blueprint's footprint either kid builds from
## (Hero.build_reach, written out: the test's own source of truth).
const BUILD_REACH: float = 0.75
## Slack over the reach for the frame between the work and the sample.
const REACH_SLACK: float = 0.05
## Game seconds a kid may take to walk over and build a fence.
const BUILD_SECONDS: float = 15.0
## Game seconds the cheer may take to start after the build is done.
const CHEER_SECONDS: float = 1.0
## Game seconds a Down kid's site is watched for any more progress.
const DOWN_WATCH_SECONDS: float = 0.6
## How close to a damaged building either kid repairs from, plus the
## building's radius (written out: the test's own source of truth).
const REPAIR_REACH: float = 1.4
## The fence's radius as Hero reads it: half its 1.6 m collision box.
const FENCE_RADIUS: float = 0.8
## Seconds between repair taps: the player's hero, and the companion
## (the hero data's companion setting).
const PLAYER_TAP_SECONDS: float = 0.7
const COMPANION_TAP_SECONDS: float = 1.0
## How far the measured mean tap interval may drift from the role's.
const TAP_SLACK: float = 0.12
## Game seconds a re-ordered repair may take to land its first tap: well
## under either role's tap interval.
const REORDER_TAP_SECONDS: float = 0.25
## Damage that leaves a 50 HP fence at 2 HP: four 12 HP taps to fix.
const FENCE_DAMAGE: int = 48
const TAPS_TO_FIX: int = 4
## Game seconds a kid may take to walk over and fix the fence.
const REPAIR_SECONDS: float = 15.0
## How far (flat) from a kid a popup over its head floats.
const POPUP_OVER_HEAD: float = 0.5
## Game seconds a popup floats before it goes.
const POPUP_SECONDS: float = 2.0
## Game seconds the player's hero may take to stand idle once out of
## wood, and the ground speed (m/s) below which it counts as standing.
const STOP_SECONDS: float = 1.0
const IDLE_SPEED: float = 0.05
## Game seconds the companion may take to walk back within its guard
## radius of the campfire once out of wood.
const GUARD_SECONDS: float = 8.0


func run() -> void:
	print("smoke: --- hero work sites: building a blueprint ---")
	await _start_fresh_run(_party(&"leo"))
	var player: Hero = Party.player_hero()
	var companion: Hero = Party.companion()
	if player == null or companion == null:
		_fail("work sites: both roles are Heroes")
		return
	for who in [player, companion]:
		await _check_builds_blueprint(who)
	print("smoke: --- hero work sites: repairing a building ---")
	for who in [player, companion]:
		await _check_repairs_building(who)
	for who in [player, companion]:
		await _check_reordered_repair_taps_at_once(who)
	for who in [player, companion]:
		await _check_out_of_wood(who)
	await _check_back_on_repair_checks_wood(companion as Companion)
	# The player's hero last: its going Down ends the run.
	for who in [companion, player]:
		await _check_down_stops_build(who)
		_get_back_up(who)
		await _check_down_stops_repair(who)


## `who` sent to a fresh fence blueprint builds it to completion from
## within the build reach, its head on the site, and cheers at the end.
func _check_builds_blueprint(who: Hero) -> void:
	var label: String = _label(who)
	var visual: CharacterVisual = who.get_node("Visual") as CharacterVisual
	var site: Building = _place_fence(who)
	_send_to_work(who, site)
	var worst_reach: float = 0.0
	var worked: bool = false
	var looked: bool = false
	var last_progress: float = site.build_progress
	var timer: SceneTreeTimer = get_tree().create_timer(BUILD_SECONDS, true, false, false)
	while is_instance_valid(site) and site.is_blueprint() and timer.time_left > 0.0:
		await get_tree().process_frame
		if not is_instance_valid(site):
			break
		# Only while it is still a blueprint: in a long frame the kid can
		# finish and walk off before the sample.
		if site.build_progress > last_progress and site.is_blueprint():
			worked = true
			worst_reach = maxf(worst_reach, site.distance_to_footprint(who.global_position))
			looked = looked or visual.look_focus() == site
		last_progress = site.build_progress
	_check(is_instance_valid(site) and site.is_built(), "%s: builds the blueprint to completion" % label)
	_check(worked and worst_reach <= BUILD_REACH + REACH_SLACK,
		"%s: works it from within the build reach (%.2f m from the footprint, reach %.2f)" % [label, worst_reach, BUILD_REACH])
	_check(looked, "%s: the head looks at the site while building" % label)
	_check(await _wait_until(func() -> bool: return visual.playing_action() == &"cheer", CHEER_SECONDS),
		"%s: cheers when the blueprint is finished (%s)" % [label, visual.playing_action()])
	_stand_down(who)
	if is_instance_valid(site):
		site.queue_free()
	await get_tree().process_frame


## `who` building a fence goes Down mid-build: the hammer goes away at
## once and the site gets no more progress.
func _check_down_stops_build(who: Hero) -> void:
	var site: Building = _place_fence(who)
	await _check_down_stops_work(who, site, "mid-build",
		func() -> bool: return site.build_progress > 0.1,
		func() -> Variant: return site.build_progress, DOWN_WATCH_SECONDS)


## `who` repairing a fence goes Down mid-repair: the hammer goes away at
## once and the fence gets no more taps (no HP, no wood spent).
func _check_down_stops_repair(who: Hero) -> void:
	var fence: Building = _damaged_fence(who)
	_set_wood(20)
	await _check_down_stops_work(who, fence, "mid-repair",
		func() -> bool: return ResourceManager.get_count(&"wood") < 20,
		func() -> Variant: return [fence.current_hp, ResourceManager.get_count(&"wood")],
		DOWN_WATCH_SECONDS + COMPANION_TAP_SECONDS)


## `who` sent to work `site` goes Down once `started` holds and the
## hammer is out: the hammer goes away at once, and `work_done` (the
## site's progress) stays the same for `watch_seconds` while Down.
func _check_down_stops_work(who: Hero, site: Building, when: String, started: Callable,
		work_done: Callable, watch_seconds: float) -> void:
	var label: String = _label(who)
	var visual: CharacterVisual = who.get_node("Visual") as CharacterVisual
	_send_to_work(who, site)
	if not await _wait_until(func() -> bool: return started.call() and visual.tool_shown() == &"hammer",
			maxf(BUILD_SECONDS, REPAIR_SECONDS)):
		_fail("%s: starts working %s before going Down" % [label, when])
		return
	who.clear_invulnerability()
	who.take_damage(who.max_hp + 10)
	_check(who.is_down() and visual.tool_shown() == &"",
		"%s: going Down %s puts the hammer away at once (%s)" % [label, when, visual.tool_shown()])
	# The player's hero going Down ends the run, which pauses the camp;
	# run it on so only the hero itself can stop the work.
	get_tree().paused = false
	var before: Variant = work_done.call()
	await _wait(watch_seconds)
	var after: Variant = work_done.call() if is_instance_valid(site) else null
	_check(after == before, "%s: and the site gets no more work while Down (%s -> %s)" % [label, before, after])
	if is_instance_valid(site):
		site.queue_free()
	await get_tree().process_frame


## `who` sent to a damaged fence fixes it, a wood per tap at its role's
## tap interval, from within the repair reach, its head on the fence.
func _check_repairs_building(who: Hero) -> void:
	var label: String = _label(who)
	var visual: CharacterVisual = who.get_node("Visual") as CharacterVisual
	var fence: Building = _damaged_fence(who)
	_set_wood(20)
	_send_to_work(who, fence)
	# Sampled each physics step, where the taps land, in physics time: a
	# long (stalled) frame runs several steps at once.
	var elapsed: float = 0.0
	var tap_times: Array[float] = []
	var wood: int = ResourceManager.get_count(&"wood")
	var hp: int = fence.current_hp
	var hp_per_wood: bool = true
	var worst_reach: float = 0.0
	var looked: bool = false
	while is_instance_valid(fence) and Repair.needs_repair(fence) and elapsed < REPAIR_SECONDS:
		await get_tree().physics_frame
		elapsed += get_physics_process_delta_time()
		if not is_instance_valid(fence):
			break
		var spent: int = wood - ResourceManager.get_count(&"wood")
		if spent > 0:
			tap_times.append(elapsed)
			hp_per_wood = hp_per_wood and spent == 1 and fence.current_hp - hp == fence.repair_per_tap
			# Only while the work is in progress: in a long frame the kid
			# can finish and walk off before the sample.
			if Repair.needs_repair(fence):
				worst_reach = maxf(worst_reach, _flat_distance(who, fence))
				looked = looked or visual.look_focus() == fence
		wood = ResourceManager.get_count(&"wood")
		hp = fence.current_hp
	_check(is_instance_valid(fence) and not Repair.needs_repair(fence), "%s: repairs the damaged fence" % label)
	_check(tap_times.size() == TAPS_TO_FIX and hp_per_wood,
		"%s: one wood per tap, each tap fixing the fence (%d taps for %d)" % [label, tap_times.size(), TAPS_TO_FIX])
	var expected: float = COMPANION_TAP_SECONDS if who is Companion else PLAYER_TAP_SECONDS
	var interval: float = (tap_times[-1] - tap_times[0]) / (tap_times.size() - 1) if tap_times.size() > 1 else 0.0
	_check(absf(interval - expected) <= TAP_SLACK,
		"%s: taps every %.2f s (the role's %.2f s)" % [label, interval, expected])
	_check(worst_reach > 0.0 and worst_reach <= REPAIR_REACH + FENCE_RADIUS + REACH_SLACK,
		"%s: repairs from within the repair reach (%.2f m, reach %.2f)" % [label, worst_reach, REPAIR_REACH + FENCE_RADIUS])
	_check(looked, "%s: the head looks at the building while repairing" % label)
	_stand_down(who)
	if is_instance_valid(fence):
		fence.queue_free()
	await get_tree().process_frame


## `who` taken off a repair just after a tap and sent back to it taps
## again at once: the first tap of a new repair lands straight away, the
## tap interval only paces taps within one continuing repair.
func _check_reordered_repair_taps_at_once(who: Hero) -> void:
	var label: String = _label(who)
	var fence: Building = _damaged_fence(who)
	_set_wood(20)
	_send_to_work(who, fence)
	if not await _wait_steps_until(func() -> bool: return ResourceManager.get_count(&"wood") < 20, REPAIR_SECONDS):
		_fail("%s: taps the fence before the re-order" % label)
		return
	# Off the work for a physics step, as any re-order is, then back on.
	_stand_down(who)
	await get_tree().physics_frame
	var wood: int = ResourceManager.get_count(&"wood")
	_send_to_work(who, fence)
	var tapped: bool = await _wait_steps_until(func() -> bool: return ResourceManager.get_count(&"wood") < wood,
		REORDER_TAP_SECONDS)
	_check(tapped, "%s: a repair re-ordered just after a tap taps again at once (within %.2f s)"
		% [label, REORDER_TAP_SECONDS])
	_stand_down(who)
	if is_instance_valid(fence):
		fence.queue_free()
	await get_tree().process_frame


## `who` repairing with wood for only two taps stops with the wood popup:
## the player's hero ends idle, the companion goes to guard the camp.
func _check_out_of_wood(who: Hero) -> void:
	var label: String = _label(who)
	var fence: Building = _damaged_fence(who)
	_set_wood(2)
	# The last kid's popup may still float nearby.
	await _wait_until(func() -> bool: return _wood_popups() == 0, POPUP_SECONDS)
	_send_to_work(who, fence)
	# Each physics step: the kid walks off from its popup once it has
	# shown, several steps in a long frame.
	var popped: bool = await _wait_steps_until(func() -> bool: return _wood_popups(who) > 0, REPAIR_SECONDS)
	_check(popped and ResourceManager.get_count(&"wood") == 0,
		"%s: out of wood mid-repair shows the wood popup (wood %d)" % [label, ResourceManager.get_count(&"wood")])
	var hp: int = fence.current_hp
	if who is Companion:
		var guard_radius: float = (who as Companion).guard_radius
		_check(await _wait_until(func() -> bool: return _flat_distance(who, _campfire()) <= guard_radius + REACH_SLACK,
				GUARD_SECONDS),
			"%s: and goes to guard the camp (%.2f m from the campfire)" % [label, _flat_distance(who, _campfire())])
	else:
		_check(await _wait_until(func() -> bool: return not who.call("has_command") \
				and Vector2(who.velocity.x, who.velocity.z).length() < IDLE_SPEED, STOP_SECONDS),
			"%s: and ends idle (command %s, speed %.2f)" % [label, who.call("has_command"), who.velocity.length()])
	_check(is_instance_valid(fence) and fence.current_hp == hp and Repair.needs_repair(fence),
		"%s: the fence is left part-repaired" % label)
	_stand_down(who)
	if is_instance_valid(fence):
		fence.queue_free()
	await get_tree().process_frame


## The companion taken off a repair, the wood gone meanwhile, and put
## back on the Repair task beside the same fence checks the wood again:
## it goes to guard the camp without a tap or the wood popup.
func _check_back_on_repair_checks_wood(companion: Companion) -> void:
	var label: String = _label(companion)
	var fence: Building = _damaged_fence(companion)
	_set_wood(20)
	_send_to_work(companion, fence)
	if not await _wait_until(func() -> bool: return ResourceManager.get_count(&"wood") < 20, REPAIR_SECONDS):
		_fail("%s: starts repairing before being taken off it" % label)
		return
	companion.set_task(Companion.Task.IDLE)
	_set_wood(0)
	await _wait_until(func() -> bool: return _wood_popups() == 0, POPUP_SECONDS)
	var hp: int = fence.current_hp
	companion.set_task(Companion.Task.REPAIR)
	# A window that asserts nothing happens, longer than a tap interval,
	# sampled each physics step (the kid walks off from a popup).
	var popped: bool = await _wait_steps_until(func() -> bool: return _wood_popups() > 0,
		COMPANION_TAP_SECONDS + TAP_SLACK * 2.0)
	_check(not popped and fence.current_hp == hp,
		"%s: back on Repair with no wood checks the wood first: no tap, no popup (popup %s, %d -> %d HP)"
		% [label, popped, hp, fence.current_hp])
	_stand_down(companion)
	if is_instance_valid(fence):
		fence.queue_free()
	await get_tree().process_frame


## Gets a Down `who` back up, and runs the camp on (the player's going
## Down ended the run).
func _get_back_up(who: Hero) -> void:
	who.revive(who.max_hp)
	who.clear_invulnerability()
	get_tree().paused = false


## A built wooden fence a few metres from `who`, in the open, left at
## 2 HP.
func _damaged_fence(who: Hero) -> Building:
	var fence: Building = _spawn_building(&"wooden_fence", _fence_spot(who))
	fence.take_damage(FENCE_DAMAGE)
	return fence


## A wooden fence blueprint a few metres from `who`, in the open.
func _place_fence(who: Hero) -> Building:
	return BuildManager.place_blueprint(BuildManager.get_definition(&"wooden_fence"),
		Transform3D(Basis(), _fence_spot(who)))


## The spot for a test fence, in the open a few metres from the
## campfire; `who` is put a few metres from it, still.
func _fence_spot(who: Hero) -> Vector3:
	var spot: Vector3 = _campfire().global_position + Vector3(6.0, 0, 5.0)
	who.global_position = spot + Vector3(-3.5, 0, 0)
	who.velocity = Vector3.ZERO
	return spot


## Waits physics step by physics step until `condition` holds, for at
## most `game_seconds` of physics time; returns whether it held.
func _wait_steps_until(condition: Callable, game_seconds: float) -> bool:
	var elapsed: float = 0.0
	while not condition.call():
		if elapsed >= game_seconds:
			return false
		await get_tree().physics_frame
		elapsed += get_physics_process_delta_time()
	return true


## Sets the camp's wood to exactly `amount`.
func _set_wood(amount: int) -> void:
	var have: int = ResourceManager.get_count(&"wood")
	if have > amount:
		ResourceManager.spend(&"wood", have - amount)
	elif have < amount:
		ResourceManager.add(&"wood", amount - have)


## Wood popups on screen now (a wood icon crossed out, Fx.icon_popup),
## only those over `who`'s head if given.
func _wood_popups(who: Hero = null) -> int:
	var wood_icon: Texture2D = Fx.icon("wood")
	var count: int = 0
	for holder in get_tree().current_scene.get_children():
		var sprite: Sprite3D = null
		var crossed: bool = false
		for child in holder.get_children():
			if child is Sprite3D and (child as Sprite3D).texture == wood_icon:
				sprite = child
			elif child is Label3D and (child as Label3D).text == "X":
				crossed = true
		if sprite != null and crossed and not holder.is_queued_for_deletion() \
				and (who == null or _flat_distance(who, holder as Node3D) < POPUP_OVER_HEAD):
			count += 1
	return count


func _flat_distance(who: Node3D, other: Node3D) -> float:
	return Vector2(other.global_position.x - who.global_position.x, other.global_position.z - who.global_position.z).length()


## Sends `who` to work `site` through its role's own entry: a build
## command (a blueprint) or a repair command (a damaged building) for
## the player's hero, the Repair task for the companion. The other kid
## is parked far off, still, so it doesn't work too.
func _send_to_work(who: Hero, site: Building) -> void:
	_park_other(who)
	if who is Companion:
		(who as Companion).set_task(Companion.Task.REPAIR)
	elif site.is_blueprint():
		who.call("command_build", site)
	else:
		who.call("command_repair", site)


## Parks the kid that is not `who` far off, still, and runs `who`.
func _park_other(who: Hero) -> void:
	var player: Hero = Party.player_hero()
	var companion: Companion = Party.companion() as Companion
	if who == player:
		companion.set_task(Companion.Task.IDLE)
		companion.set_physics_process(false)
		companion.global_position = Vector3(-14, 0, -14)
		player.set_physics_process(true)
	else:
		player.call("stop_commands")
		player.set_physics_process(false)
		player.global_position = Vector3(-14, 0, -14)
		companion.set_physics_process(true)


## `who` stops its work: the player's hero drops its command, the
## companion goes idle.
func _stand_down(who: Hero) -> void:
	if who is Companion:
		(who as Companion).set_task(Companion.Task.IDLE)
	else:
		who.call("stop_commands")


func _label(who: Hero) -> String:
	return "%s as %s" % [who.hero.id, "companion" if who is Companion else "player"]
