extends "res://tests/automated/smoke_scenario.gd"

## Rescue (fun nights): a downed hero is helped up by the other one, once
## a night each, and the run ends only when no rescue can come.

## 40% of each hero's level 1 HP, by who is down.
const RESCUED_HP: Dictionary = {&"leo": 20, &"nela": 16}


func run() -> void:
	await _run_companion_rescues()
	await _run_fenced_in()
	await _run_losses()
	await _run_player_rescues()
	await _run_mobs()
	await _run_dawn()
	await _run_no_commands()
	await _run_hud()
	await _run_perk_pick()
	await _run_moon_eater()
	await _run_barks()


## The player's hero goes down far from a companion with a job: the run
## goes on, the companion comes, and 3 s later the hero is up; then the
## companion is back at its job.
func _run_companion_rescues() -> void:
	print("smoke: --- rescue: the companion comes ---")
	for played in [&"leo", &"nela"]:
		await _start_night(_party(played))
		var player: Hero = Party.player_hero()
		var companion: Companion = Party.companion() as Companion
		player.global_position = Vector3(0, 0, 6)
		companion.global_position = Vector3(0, 0, -6)
		companion.set_task(Companion.Task.GUARD_BASE)
		_down(player)
		_check(player.is_down() and GameManager.is_playing(), "%s down: the run goes on" % played)
		_check(await _wait_until(func() -> bool: return _beside(companion, player), 10.0),
			"%s down: the companion comes over" % played)
		var clock: Array[float] = _start_clock()
		_check(await _wait_until(func() -> bool: return not player.is_down(), 6.0), "%s is helped up" % played)
		_check(absf(clock[0] - 3.0) < 0.8, "%s: it takes 3 s beside them (%.2f s)" % [played, clock[0]])
		_check(player.current_hp == RESCUED_HP[played],
			"%s is up with 40%% HP (%d/%d)" % [played, player.current_hp, player.max_hp])
		_check(player.is_invulnerable(), "%s cannot be hurt for a moment" % played)
		_check(companion.get_task() == Companion.Task.GUARD_BASE, "the companion kept its job")
		_check(await _wait_until(func() -> bool:
			return _flat(companion.global_position).distance_to(_flat(_campfire().global_position)) <= companion.guard_radius + 0.2, 10.0),
			"and goes back to guarding the fire")


## A hero down inside a closed ring of fences, with no path in: the
## companion climbs over in time.
func _run_fenced_in() -> void:
	print("smoke: --- rescue: over the fence ---")
	await _start_night()
	var player: Hero = Party.player_hero()
	var companion: Companion = Party.companion() as Companion
	var spot: Vector3 = Vector3(9, 0, 0)
	player.global_position = spot
	companion.global_position = Vector3(-6, 0, 2)
	for side in 4:
		for i in range(-3, 3):
			var fence: Building = _spawn_building(&"wooden_fence", spot + Vector3(i + 0.5, 0, 3).rotated(Vector3.UP, side * PI / 2.0))
			fence.rotation.y = side * PI / 2.0
	await _wait(0.2)
	_down(player)
	_check(await _wait_until(func() -> bool: return not player.is_down() or not GameManager.is_playing(), 25.0)
		and GameManager.is_playing(), "a hero down inside a ring of fences is reached and helped up")


## The three ways the run ends with the player's hero down.
func _run_losses() -> void:
	print("smoke: --- rescue: how the run ends ---")
	# Both down, whoever goes first.
	for first_is_player in [true, false]:
		await _start_night()
		var order: Array[Hero] = [Party.player_hero(), Party.companion()]
		if not first_is_player:
			order.reverse()
		_down(order[0])
		_check(GameManager.is_playing(), "one hero down: the run goes on")
		_down(order[1])
		_check_lost("both heroes down")

	# Down again the same night.
	await _start_night()
	var player: Hero = Party.player_hero()
	var companion: Hero = Party.companion()
	player.global_position = companion.global_position + Vector3(1, 0, 0)
	_down(player)
	_check(await _wait_until(func() -> bool: return not player.is_down(), 6.0), "the hero is rescued once")
	_down(player)
	_check_lost("down again the same night")

	# 20 s with no rescue started. A companion held far off never comes.
	await _start_night()
	player = Party.player_hero()
	companion = Party.companion()
	player.global_position = Vector3(8, 0, 6)
	companion.global_position = Vector3(-8, 0, 6)
	companion.set_physics_process(false)
	_down(player)
	var rescue: Rescue = Rescue.find(get_tree())
	var clock: Array[float] = _start_clock()
	await _wait_until(func() -> bool: return clock[0] >= 8.0, 12.0)
	_check(GameManager.is_playing() and absf(rescue.seconds_left() - 12.0) < 0.8,
		"8 s down with no help: 12 s left (%.1f)" % rescue.seconds_left())
	# Paused, nothing counts down.
	_main.process_mode = Node.PROCESS_MODE_PAUSABLE  # the smoke run itself never pauses
	get_tree().paused = true
	var left: float = rescue.seconds_left()
	for i in 20:
		await get_tree().physics_frame
	_check(rescue.seconds_left() == left, "paused, the countdown stands still")
	get_tree().paused = false
	_main.process_mode = Node.PROCESS_MODE_INHERIT
	# A rescue under way stops the countdown; broken off, it runs on.
	companion.global_position = player.global_position + Vector3(1, 0, 0)
	await _wait_until(func() -> bool: return rescue.progress(player) > 0.3, 3.0)
	left = rescue.seconds_left()
	await _wait_until(func() -> bool: return rescue.progress(player) > 0.7, 3.0)
	_check(rescue.is_under_way(player) and rescue.seconds_left() == left, "a rescue under way stops the countdown (%.1f)" % left)
	companion.global_position = Vector3(-8, 0, 6)
	_check(await _wait_until(func() -> bool: return rescue.seconds_left() < left, 2.0) and rescue.progress(player) == 0.0,
		"broken off, the rescue is undone and the countdown runs on")
	clock = _start_clock()
	left = rescue.seconds_left()
	await _wait_until(func() -> bool: return not GameManager.is_playing(), 20.0)
	_check_lost("20 s with no rescue")
	_check(absf(clock[0] - left) < 0.8, "it ends when the countdown does (%.1f of %.1f s)" % [clock[0], left])


## The player gets a downed companion up by standing beside them, or by
## right-clicking them from afar; once a night. A bandage is something else.
func _run_player_rescues() -> void:
	print("smoke: --- rescue: the player helps ---")
	await _start_night()
	var player: PlayerController = Party.player_hero() as PlayerController
	var companion: Companion = Party.companion() as Companion
	player.auto_attack = true
	companion.set_task(Companion.Task.GUARD_BASE)
	player.global_position = Vector3(6, 0, 6)
	companion.global_position = Vector3(7, 0, 6)
	# Not lured away from the rescue by an imp or a blueprint.
	var imp: Mob = _spawn_mob(load("res://resources/mobs/shadow_imp.tres"), Vector3(6, 0, 9))
	imp.set_physics_process(false)
	_down(companion)
	_check(player.use_signature_move(), "the player can still use the move while helping")
	_check(await _wait_until(func() -> bool: return not companion.is_down(), 5.0), "standing beside the companion gets them up")
	_check(companion.current_hp == RESCUED_HP[&"nela"] and companion.is_invulnerable(), "with 40%% HP (%d)" % companion.current_hp)
	_check(companion.get_task() == Companion.Task.GUARD_BASE, "and they still have their task")
	await _clear_staged_mobs()

	# Once a night; a bandage still works.
	companion.set_physics_process(false)
	player.global_position = companion.global_position + Vector3(1, 0, 0)
	_down(companion)
	await _wait(4.0)
	_check(companion.is_down() and GameManager.is_playing(), "a second time that night, standing by does not help")
	ResourceManager.add(&"bandage", 2)
	_check(player.try_use_bandage() and not companion.is_down(), "a bandage does")

	# A bandage does not use the rescue up; right-click walks over.
	await _start_night()
	player = Party.player_hero() as PlayerController
	companion = Party.companion() as Companion
	player.global_position = Vector3(6, 0, 6)
	companion.global_position = Vector3(7, 0, 6)
	_down(companion)
	ResourceManager.add(&"bandage", 1)
	_check(player.try_use_bandage() and not companion.is_down(), "the companion is bandaged up")
	player.global_position = Vector3(3, 0, 6)
	_down(companion)
	await _wait(0.5)  # the camera settles on the hero
	await _click(companion.global_position, MOUSE_BUTTON_RIGHT)
	_check(player.command == PlayerController.Command.RESCUE, "right-clicking the downed companion sends the hero over (command %d)" % player.command)
	_check(await _wait_until(func() -> bool: return not companion.is_down(), 8.0),
		"and gets them up: the bandage did not use the rescue up")
	_check(await _wait_until(func() -> bool: return not player.has_command(), 1.0), "the hero is free again")


## Mobs leave a downed hero alone. Hits do not stop the rescuer; going
## down does (and with both down, the run is over).
func _run_mobs() -> void:
	print("smoke: --- rescue: mobs ---")
	await _start_night()
	var player: Hero = Party.player_hero()
	var companion: Hero = Party.companion()
	var rescue: Rescue = Rescue.find(get_tree())
	player.global_position = Vector3(6, 0, 6)
	companion.global_position = Vector3(-8, 0, -8)
	companion.set_physics_process(false)
	var imp: Mob = _spawn_mob(load("res://resources/mobs/shadow_imp.tres"), Vector3(6.8, 0, 6))
	_down(player)
	_check(await _wait_until(func() -> bool: return _flat(imp.global_position).distance_to(_flat(player.global_position)) > 3.0, 10.0),
		"an imp beside a downed hero walks off to the fire")
	await _clear_staged_mobs()
	companion.global_position = player.global_position + Vector3(1, 0, 0)
	companion.set_physics_process(true)
	await _wait_until(func() -> bool: return rescue.progress(player) > 0.2, 3.0)
	companion.clear_invulnerability()
	var before: float = rescue.progress(player)
	companion.take_damage(3)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(companion.current_hp < companion.max_hp and rescue.progress(player) >= before, "hitting the rescuer does not stop the rescue")
	_check(await _wait_until(func() -> bool: return not player.is_down(), 5.0), "the hero gets up all the same")

	await _start_night()
	player = Party.player_hero()
	companion = Party.companion()
	rescue = Rescue.find(get_tree())
	player.global_position = companion.global_position + Vector3(1, 0, 0)
	_down(player)
	await _wait_until(func() -> bool: return rescue.progress(player) > 0.2, 3.0)
	_down(companion)
	_check(player.is_down() and rescue.progress(player) == 0.0, "downing the rescuer stops the rescue")
	_check_lost("the rescuer downed")


## Dawn gets the hero up before the autosave and gives the rescues back.
func _run_dawn() -> void:
	print("smoke: --- rescue: dawn ---")
	await _start_night()
	var player: Hero = Party.player_hero()
	var companion: Hero = Party.companion()
	player.global_position = companion.global_position + Vector3(1, 0, 0)
	_down(player)
	_check(await _wait_until(func() -> bool: return not player.is_down(), 6.0), "night 1: the hero is rescued")
	companion.set_physics_process(false)
	player.global_position = Vector3(8, 0, 8)
	_down(companion)
	await get_tree().physics_frame
	TimeManager.skip_phase()
	_check(not companion.is_down() and companion.current_hp == companion.max_hp, "dawn gets a downed companion up")
	_skip_to_night()
	_down(player)
	_check(player.is_down() and GameManager.is_playing(), "night 2: down again, the run goes on (a new night, a new rescue)")
	# Gone up a level while down: still at 0 HP.
	ProgressionManager.award_xp(player, player.stats.xp_table[2] - ProgressionManager.get_xp(player), &"test")
	_check(player.is_down() and player.current_hp == 0, "a level-up does not heal a downed hero (%d HP)" % player.current_hp)
	SaveManager.delete_save()
	var up_at_save: Array[bool] = []
	TimeManager.dawn_settled.connect(func(_day: int) -> void: up_at_save.append(not player.is_down()), CONNECT_ONE_SHOT)
	TimeManager.skip_phase()
	_check(not player.is_down() and player.current_hp == player.max_hp, "dawn gets the player's hero up at full HP")
	_check(up_at_save == [true] and SaveManager.has_save(), "before the autosave is written")
	await _continue_from(SaveManager.load_save())
	player = Party.player_hero()
	_check(not player.is_down() and player.current_hp > 0 and TimeManager.day_number == 3, "Continue starts day 3 with the hero up")
	_skip_to_night()
	_down(player)
	TimeManager.skip_phase()
	_check(GameManager.run_state == GameManager.RunState.WON, "the winning dawn wins with the hero down (%s)" % GameManager.end_reason)
	_check(not Party.player_hero().is_down(), "and the hero is up for the ending")


## Down, the player's commands do nothing.
func _run_no_commands() -> void:
	print("smoke: --- rescue: no commands while down ---")
	await _start_night()
	var player: PlayerController = Party.player_hero() as PlayerController
	var companion: Hero = Party.companion()
	companion.set_physics_process(false)
	companion.global_position = Vector3(-8, 0, -8)
	player.global_position = Vector3(2.0, 0, 2.0)
	var panel: Node = get_tree().get_first_node_in_group("crafting_panel")
	panel.call("open")
	BuildManager.enter_build_mode(BuildManager.get_definition(&"wooden_fence"))
	for item in [&"torch", &"snack", &"bandage", &"wood"]:
		ResourceManager.add(item, 3)
	_down(player)
	await _frames(2)
	_check(not panel.call("is_open") and not BuildManager.is_in_build_mode(), "going down closes crafting and building")
	var imp: Mob = _spawn_mob(load("res://resources/mobs/shadow_imp.tres"), player.global_position + Vector3(1, 0, 0))
	imp.set_physics_process(false)
	var at: Vector3 = player.global_position
	for action in [&"signature_move", &"interact", &"place_torch", &"eat_berries", &"use_bandage", &"open_crafting", &"toggle_build_mode", &"move_left"]:
		await _press(action)
	await _click(at + Vector3(0, 0, 2), MOUSE_BUTTON_RIGHT)
	await _click(imp.global_position, MOUSE_BUTTON_RIGHT)
	_check(player.is_down() and not player.has_command() and player.global_position == at
		and not player.is_winding_up() and imp.current_hp == imp.max_hp(), "moving and clicking do nothing")
	_check(player.signature_move() != null and not player.is_using_signature_move()
		and player.get_signature_move_cooldown_ratio() == 0.0, "nor does Space: no move, and its cooldown is not spent")
	_check(ResourceManager.get_count(&"torch") == 3 and ResourceManager.get_count(&"snack") == 3
		and get_tree().get_nodes_in_group("torches").is_empty(), "nor do torches and food")
	_check(not panel.call("is_open") and not BuildManager.is_in_build_mode(), "nor crafting and building")
	_check(not player.can_eat() and not player.can_place_torch() and not player.can_bandage(), "and their slots are unlit")


## What the player sees: who is coming and the time left, then the
## rescue's progress; and the progress of helping the companion.
func _run_hud() -> void:
	print("smoke: --- rescue: on screen ---")
	await _start_night()
	var player: Hero = Party.player_hero()
	var companion: Hero = Party.companion()
	var rescue: Rescue = Rescue.find(get_tree())
	_check(not _any_shown(["Nela is coming!", "Nela is helping you up!", "Helping Nela up!"]), "nobody down: no rescue on screen")
	companion.set_physics_process(false)
	companion.global_position = Vector3(-8, 0, -8)
	player.global_position = Vector3(6, 0, 6)
	_down(player)
	await _frames(2)
	_check(_label_on_screen(_hud(), "Nela is coming!"), "down: Nela is coming")
	# The label is drawn before the countdown moves on in a long frame.
	var shown: int = ceili(rescue.seconds_left())
	_check(_any_shown([str(shown), str(shown + 1)]), "with the seconds left")
	await _check_push_badge_clear_of_plate()
	companion.global_position = player.global_position + Vector3(1, 0, 0)
	await _wait_until(func() -> bool: return rescue.progress(player) > 0.1, 2.0)
	await _frames(2)
	_check(_label_on_screen(_hud(), "Nela is helping you up!"), "then she is helping")
	await _wait_until(func() -> bool: return not player.is_down(), 5.0)
	await _frames(2)
	_check(not _any_shown(["Nela is coming!", "Nela is helping you up!"]), "up again: the plate is gone")
	_down(companion)
	await _wait_until(func() -> bool: return rescue.progress(companion) > 0.1, 2.0)
	await _frames(2)
	_check(_label_on_screen(_hud(), "Helping Nela up!"), "helping the companion shows too")


## With a perk pick open the game runs slowly, and so does the rescue;
## the pick can still be made while down.
func _run_perk_pick() -> void:
	print("smoke: --- rescue: under a perk pick ---")
	await _start_night(_config(60.0))
	var player: Hero = Party.player_hero()
	player.global_position = Party.companion().global_position + Vector3(1, 0, 0)
	ProgressionManager.award_xp(player, player.stats.xp_table[1], &"test")
	await _frames(2)
	_check(PerkManager.is_picking(), "a perk pick is open")
	_down(player)
	await _frames(2)
	_check(player.is_down() and PerkManager.is_picking() and GameManager.is_playing(), "down under it: the pick stays open")
	PerkPicker.find(get_tree()).pick(0)
	_check(await _wait_until(func() -> bool: return not PerkManager.is_picking(), 3.0)
		and PerkManager.perks_of(player).size() == 1, "the card can still be picked")
	_check(await _wait_until(func() -> bool: return not player.is_down(), 8.0), "and the hero is helped up")
	# Lost with a pick open: the pick closes with the run.
	ProgressionManager.award_xp(player, player.stats.xp_table[2] - ProgressionManager.get_xp(player), &"test")
	await _frames(2)
	_down(player)
	_check_lost("down again under a pick")
	await _frames(2)
	_check(not Announcements.is_picking_perk(), "and the pick is closed")


## The Moon-Eater's night: it drinks on with the hero down, a rescue
## works, and once it is calmed nobody loses to the countdown.
func _run_moon_eater() -> void:
	print("smoke: --- rescue: the Moon-Eater ---")
	await _start_fresh_run(_run_of(RunConfig.for_chapter(2)))
	var player: Hero = Party.player_hero()
	var companion: Hero = Party.companion()
	var rescue: Rescue = Rescue.find(get_tree())
	var lantern: MoonLantern = MoonLantern.find(get_tree())
	lantern.restore(lantern.shards_for_max())
	TimeManager.day_number = 7
	_skip_to_night()
	_check(await _wait_until(func() -> bool:
		var risen: BossController = BossController.find(get_tree())
		return risen != null and risen.phase == BossController.Phase.STOMPING, 12.0), "the Moon-Eater rises")
	(get_tree().get_first_node_in_group("mob_spawner") as MobSpawner).set("_remaining_to_spawn", 0)
	var boss: BossController = BossController.find(get_tree())
	boss.set_physics_process(false)
	for node in get_tree().get_nodes_in_group("mobs"):
		if node != boss:
			(node as Mob).take_damage(9999, null)
	player.global_position = Vector3(8, 0, 8)
	companion.global_position = Vector3(9, 0, 8)
	boss.take_damage(int(boss.max_hp() * 0.8), null)
	boss.take_damage(1, null)
	_check(boss.phase == BossController.Phase.REACHING, "it goes for the lantern")
	boss.global_position = lantern.global_position + Vector3(2, 0, 0)
	_down(player)
	boss.set_physics_process(true)
	_check(await _wait_until(func() -> bool: return boss.is_draining() and player.is_down(), 3.0) or boss.is_draining(),
		"it drinks with the hero down")
	_check(await _wait_until(func() -> bool: return not player.is_down(), 8.0) and GameManager.is_playing(), "the hero is rescued meanwhile")
	# A new night's rescue, so the hero can be down again as it is calmed.
	boss.set_physics_process(false)
	rescue.call("_on_dawn_started", 6)
	companion.set_physics_process(false)
	companion.global_position = Vector3(-9, 0, -9)
	rescue.wait_seconds = 1.0
	_down(player)
	boss.take_damage(99999, null)
	_check(await _wait_until(func() -> bool: return not GameManager.is_playing(), 25.0)
		and GameManager.run_state == GameManager.RunState.WON, "calmed with the hero down: the run is won (%s)" % GameManager.end_reason)


## The siblings talk about it with the lines they have.
func _run_barks() -> void:
	print("smoke: --- rescue: barks ---")
	await _start_night()
	var player: Hero = Party.player_hero()
	var companion: Hero = Party.companion()
	var director: BarkDirector = get_tree().get_first_node_in_group("bark_director") as BarkDirector
	director.clock += 60.0
	player.global_position = companion.global_position + Vector3(1, 0, 0)
	_down(player)
	_check(SpeechBubble.on(companion) != null and _bark_line(SpeechBubble.on(companion).text, &"companion_down", &"nela"),
		"Leo down: Nela calls out")
	director.clock += 60.0
	var imp: Mob = _spawn_mob(load("res://resources/mobs/shadow_imp.tres"),
		player.global_position - (player as PlayerController).get_facing() * 3.0)
	imp.set_physics_process(false)
	_check(not director.danger_behind(), "no warning to a hero who is down")
	await _clear_staged_mobs()
	director.bark(&"thief")
	_check(SpeechBubble.on(player) == null or not _bark_line(SpeechBubble.on(player).text, &"thief", &"leo"), "a downed hero does not chat")
	director.clock += 60.0
	_check(await _wait_until(func() -> bool: return not player.is_down(), 6.0)
		and SpeechBubble.on(player) != null and _bark_line(SpeechBubble.on(player).text, &"companion_up", &"leo"),
		"back up, Leo says so")


# --- Helpers -----------------------------------------------------------------

## A run in its first night with no mobs of its own: the spawner is held.
## An ending book left open by a run won before would take the clicks and
## hush the barks.
## A push from the south, whose badge would sit where the plate is.
func _check_push_badge_clear_of_plate() -> void:
	var points: Array[Vector3] = [Vector3(0, 0, 30)]
	_hud().call(&"show_push_warning", points, 5.0)
	await _frames(2)
	var plate: Rect2 = (_hud().find_child("RescuePlate", true, false) as Control).get_global_rect()
	var spot: Vector2 = (_hud().find_children("*", "PushWarning", true, false)[0] as PushWarning).spots()[0]
	_check(plate.has_area() and spot.y > 360.0 and not plate.grow(PushWarning.BADGE_REACH).has_point(spot),
		"a push badge at the bottom keeps clear of it (%s, plate %s)" % [spot, plate])
	_hud().call(&"hide_push_warning")


func _start_night(config: RunConfig = null) -> void:
	for book in get_tree().get_nodes_in_group("story_book"):
		book.free()
	await _start_fresh_run(config)
	(get_tree().get_first_node_in_group("mob_spawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	_skip_to_night()


func _down(hero: Hero) -> void:
	hero.clear_invulnerability()
	hero.take_damage(9999)


func _beside(rescuer: Hero, fallen: Hero) -> bool:
	return _flat(rescuer.global_position).distance_to(_flat(fallen.global_position)) <= 1.6


## The game seconds the heroes have lived through since this call, in an
## array of one that keeps counting until the camp closes.
func _start_clock() -> Array[float]:
	var clock: Array[float] = [0.0]
	var ticker: Timer = Timer.new()
	ticker.process_callback = Timer.TIMER_PROCESS_PHYSICS
	ticker.wait_time = 1.0 / Engine.physics_ticks_per_second
	ticker.autostart = true
	ticker.timeout.connect(func() -> void: clock[0] += ticker.get_physics_process_delta_time())
	_main.add_child(ticker)
	return clock


## The run was just lost to the hero going down, and the end screen's
## line is the one for it.
func _check_lost(how: String) -> void:
	_check(GameManager.run_state == GameManager.RunState.LOST and GameManager.end_trigger == &"loss_hero",
		"%s: the run is lost (%s)" % [how, GameManager.end_reason])
	_check(_label_on_screen(_main, "Leo was too tired to stand. Nela needs you tomorrow."), "%s: the end screen says why" % how)


func _any_shown(texts: Array[String]) -> bool:
	return texts.any(func(text: String) -> bool: return _label_on_screen(_hud(), text))


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## Presses and lets go of `action`, as its key would.
func _press(action: StringName) -> void:
	for pressed in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


## Clicks on the ground point `at`, through the camera.
func _click(at: Vector3, button: MouseButton) -> void:
	var spot: Vector2 = get_viewport().get_camera_3d().unproject_position(at)
	for pressed in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = spot
		event.global_position = spot
		get_viewport().push_input(event, true)
		await _frames(1)
