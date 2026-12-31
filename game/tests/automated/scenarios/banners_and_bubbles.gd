extends "res://tests/automated/smoke_scenario.gd"

## A banner and the heroes' speech bubbles, up at the same time, keep
## apart, and off the fighters where there is room.

const LINE: String = "Behind you! Look out for that one!"
const ABOUT: String = "A fallen tree, woken up angry by the dark. It wrecks what we build."


func run() -> void:
	print("smoke: --- banners and bubbles scenario ---")
	await _start_quiet_night()
	await _check_banner_and_bubble_apart()
	await _check_bubbles_apart()
	await _check_banner_off_the_fighters()
	await _check_closest_zoom()
	await _check_under_the_boss_bar()
	await _close_main()


## Whichever comes first, with a subtitle and without, wherever the
## speaker stands under the banner.
func _check_banner_and_bubble_apart() -> void:
	var player: Hero = Party.player_hero()
	for subtitle: String in ["", ABOUT]:
		for z: float in [-5.0, -3.0, -1.5, 0.0]:
			Party.companion().global_position = player.global_position + Vector3(0.0, 0.0, z)
			var bubble: SpeechBubble = SpeechBubble.say(Party.companion(), LINE, 60.0)
			var banner: Rect2 = await _raise_banner(subtitle)
			_check(bubble.screen_rect().has_area() and not bubble.screen_rect().intersects(banner),
				"a bubble %.1f m off keeps clear of a banner%s (%s, %s)" % [
					z, " with a subtitle" if subtitle != "" else "", bubble.screen_rect(), banner])


## The heroes side by side, both talking, and a banner on top.
func _check_bubbles_apart() -> void:
	for x: float in [-1.0, 0.0, 1.0]:
		await _check_all_apart("side by side", x)


## Mobs in the banner's usual place: it goes where it hides none of them.
## With nobody there, it stays under the clock.
func _check_banner_off_the_fighters() -> void:
	var player: Hero = Party.player_hero()
	Party.companion().global_position = player.global_position + Vector3(1.5, 0.0, 0.0)
	var usual: Rect2 = await _raise_banner("")
	var middle: float = get_viewport().get_visible_rect().get_center().y
	_check(usual.get_center().y < middle, "with no mobs about, the banner is under the clock (%s)" % usual)
	var imps: Array[Mob] = []
	for x: float in [-1.2, 0.0, 1.2]:
		imps.append(_still_mob("res://resources/mobs/shadow_imp.tres", player.global_position + Vector3(x, 0.0, -3.5)))
	await get_tree().process_frame
	var camera: Camera3D = get_viewport().get_camera_3d()
	var banner: Rect2 = await _raise_banner("")
	var chests: Array = imps.map(func(imp: Mob) -> Vector2: return camera.unproject_position(imp.global_position + Vector3.UP * 0.8))
	_check(chests.all(func(at: Vector2) -> bool: return usual.has_point(at)), "three imps come where it was (%s)" % [chests])
	_check(chests.all(func(at: Vector2) -> bool: return not banner.has_point(at)), "the next banner hides none of them (%s)" % banner)
	await _clear_staged_mobs()


func _check_closest_zoom() -> void:
	for i in 10:
		_wheel(MOUSE_BUTTON_WHEEL_UP)
	await _camera_settles()
	for x: float in [-1.0, 1.0]:
		await _check_all_apart("at the closest zoom", x)
	for i in 4:
		_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	await _camera_settles()


## The boss bar up, over a banner in either place.
func _check_under_the_boss_bar() -> void:
	var boss: BossController = _still_mob("res://resources/mobs/moon_eater.tres",
		Party.player_hero().global_position + Vector3(0.0, 0.0, -5.0)) as BossController
	_hud().call(&"show_boss_bar", boss)
	for x: float in [-1.0, 1.0]:
		var rects: Array[Rect2] = await _check_all_apart("with the boss bar up", x)
		var bar: Rect2 = _plate_of("THE MOON-EATER")
		_check(bar.has_area() and rects.all(func(rect: Rect2) -> bool: return not rect.intersects(bar)),
			"none of them is over the boss bar (%s, bar %s)" % [rects, bar])
	await _clear_staged_mobs()


## Both heroes talk, the companion `x` metres to the side, and then a
## banner comes: none of the three lies over another, and all of each is
## on the screen. Returns their places.
func _check_all_apart(when: String, x: float) -> Array[Rect2]:
	var heroes: Array[Hero] = Party.heroes()
	heroes[1].global_position = heroes[0].global_position + Vector3(x, 0.0, 0.0)
	var bubbles: Array[SpeechBubble] = []
	for hero in heroes:
		bubbles.append(SpeechBubble.say(hero, LINE, 60.0))
	var rects: Array[Rect2] = [await _raise_banner(ABOUT)]
	for bubble in bubbles:
		rects.append(bubble.screen_rect())
	var screen: Rect2 = get_viewport().get_visible_rect()
	_check(rects.all(func(rect: Rect2) -> bool: return rect.has_area() and screen.encloses(rect))
		and not rects[0].intersects(rects[1]) and not rects[0].intersects(rects[2]) and not rects[1].intersects(rects[2]),
		"%s, %.0f m apart: a banner and two bubbles keep apart (%s)" % [when, x, rects])
	return rects


# --- Helpers -----------------------------------------------------------------

## A night with no mobs of its own and heroes who stay where they are put.
func _start_quiet_night() -> void:
	await _start_fresh_run()
	(get_tree().get_first_node_in_group("mob_spawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	# A bark of its own (nightfall's comes with a late reply) would replace
	# the bubble a check holds.
	get_tree().get_first_node_in_group("bark_director").free()
	_skip_to_night()
	TimeManager.stop()
	for hero: Hero in [Party.player_hero(), Party.companion()]:
		hero.set_physics_process(false)
	await _camera_settles()


## Raises a banner on the real HUD and returns the place it takes on the
## screen, its subtitle's plate included, once it can be read.
func _raise_banner(subtitle: String) -> Rect2:
	_hud().call(&"show_banner", "Bramble Beast!", Announcements.COLOR_BEAST, subtitle)
	_check(await _wait_until(func() -> bool: return _label_on_screen(_hud(), "BRAMBLE BEAST!"), 3.0), "the banner shows")
	# Its plates get their size as the frame that raised it ends, so bubbles
	# move clear in the next one. On a slow machine it can be read before that.
	await get_tree().process_frame
	return _banner_rect(subtitle)


func _banner_rect(subtitle: String) -> Rect2:
	var rect: Rect2 = _plate_of("BRAMBLE BEAST!")
	return rect.merge(_plate_of(subtitle)) if subtitle != "" else rect


## The screen place of the plate `text` is written on.
func _plate_of(text: String) -> Rect2:
	var plate: Node = _label_shown(_hud(), text)
	while plate != null and not plate is PanelContainer:
		plate = plate.get_parent()
	return (plate as Control).get_global_rect() if plate != null else Rect2()


func _wheel(button: MouseButton) -> void:
	var turn: InputEventMouseButton = InputEventMouseButton.new()
	turn.button_index = button
	turn.pressed = true
	get_viewport().push_input(turn)
