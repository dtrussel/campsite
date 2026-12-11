extends "res://tests/automated/smoke_scenario.gd"

## Hero work sites: a hero works a work site the same way in either role.
## The role only chooses the site (a pointer command for the player's
## hero, the Repair task for the companion) and walks the hero into
## reach. Each check runs against both roles: a blueprint in reach is
## built to completion and the kid cheers, working from within the one
## build reach, the head on the site; going Down mid-build stops the work
## at once.

## How close to a blueprint's footprint either kid builds from
## (Hero.BUILD_REACH, written out: the test's own source of truth).
const BUILD_REACH: float = 0.75
## Slack over the reach for the frame between the work and the sample.
const REACH_SLACK: float = 0.05
## Game seconds a kid may take to walk over and build a fence.
const BUILD_SECONDS: float = 15.0
## Game seconds the cheer may take to start after the build is done.
const CHEER_SECONDS: float = 1.0
## Game seconds a Down kid's site is watched for any more progress.
const DOWN_WATCH_SECONDS: float = 0.6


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
	# The player's hero last: its going Down ends the run.
	for who in [companion, player]:
		await _check_down_stops_build(who)


## `who` sent to a fresh fence blueprint builds it to completion from
## within the build reach, its head on the site, and cheers at the end.
func _check_builds_blueprint(who: Hero) -> void:
	var label: String = _label(who)
	var visual: CharacterVisual = who.get_node("Visual") as CharacterVisual
	var site: Building = _place_fence(who)
	_send_to_build(who, site)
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
	var label: String = _label(who)
	var visual: CharacterVisual = who.get_node("Visual") as CharacterVisual
	var site: Building = _place_fence(who)
	_send_to_build(who, site)
	if not await _wait_until(func() -> bool: return site.build_progress > 0.1 and visual.tool_shown() == &"hammer",
			BUILD_SECONDS):
		_fail("%s: starts building before going Down" % label)
		return
	who.clear_invulnerability()
	who.take_damage(who.max_hp + 10)
	_check(who.is_down() and visual.tool_shown() == &"",
		"%s: going Down mid-build puts the hammer away at once (%s)" % [label, visual.tool_shown()])
	# The player's hero going Down ends the run, which pauses the camp;
	# run it on so only the hero itself can stop the work.
	get_tree().paused = false
	var progress: float = site.build_progress
	await _wait(DOWN_WATCH_SECONDS)
	_check(is_instance_valid(site) and is_equal_approx(site.build_progress, progress),
		"%s: and the site gets no more progress while Down (%.2f -> %.2f)"
		% [label, progress, site.build_progress if is_instance_valid(site) else -1.0])
	if is_instance_valid(site):
		site.queue_free()
	await get_tree().process_frame


## A wooden fence blueprint a few metres from `who`, in the open.
func _place_fence(who: Hero) -> Building:
	var spot: Vector3 = _campfire().global_position + Vector3(6.0, 0, 5.0)
	who.global_position = spot + Vector3(-3.5, 0, 0)
	who.velocity = Vector3.ZERO
	return BuildManager.place_blueprint(BuildManager.get_definition(&"wooden_fence"), Transform3D(Basis(), spot))


## Sends `who` to build `site` through its role's own entry: a build
## command for the player's hero, the Repair task for the companion. The
## other kid is parked far off, still, so it doesn't build too.
func _send_to_build(who: Hero, site: Building) -> void:
	var player: Hero = Party.player_hero()
	var companion: Companion = Party.companion() as Companion
	if who == player:
		companion.set_task(Companion.Task.IDLE)
		companion.set_physics_process(false)
		companion.global_position = Vector3(-14, 0, -14)
		player.set_physics_process(true)
		player.call("command_build", site)
	else:
		player.call("stop_commands")
		player.set_physics_process(false)
		player.global_position = Vector3(-14, 0, -14)
		companion.set_physics_process(true)
		companion.set_task(Companion.Task.REPAIR)


## `who` stops its work: the player's hero drops its command, the
## companion goes idle.
func _stand_down(who: Hero) -> void:
	if who is Companion:
		(who as Companion).set_task(Companion.Task.IDLE)
	else:
		who.call("stop_commands")


func _label(who: Hero) -> String:
	return "%s as %s" % [who.hero.id, "companion" if who is Companion else "player"]
