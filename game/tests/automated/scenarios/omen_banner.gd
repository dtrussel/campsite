extends "res://tests/automated/smoke_scenario.gd"

## How the player is told of tonight's omen: the banner, which waits its
## turn in the morning, and the icon by the clock. omens.gd has what the
## omens do.

const BANNER: String = "Tonight: Thieves' Night!"
const TIP: String = "Guard the stash!"
## Longer than any banner takes to have its turn, in game seconds.
const LONG: float = 9.0


func run() -> void:
	print("smoke: --- omen banner scenario ---")
	await _check_banner_waits_its_turn()
	await _check_icon_and_continue()
	await _close_main()


## A morning with everything at once: the dawn story card, a perk pick
## and a day chest. The omen comes last, and again if it is cut off.
func _check_banner_waits_its_turn() -> void:
	await _start_fresh_run(_thieves(RunConfig.for_chapter(1), 2))
	var recorder: AnnouncementRecorder = AnnouncementRecorder.new()
	Announcements.register_display(recorder)
	recorder.hold_perk_picks = true
	await _skip_to_dawn(1)
	_level_up()
	TimeManager.skip_phase()
	_check(Announcements.is_story_open() and Announcements.is_picking_perk(), "the morning starts with a story card and a perk pick open")
	recorder.answer_perk_pick(0)
	await _wait(LONG)
	_check(recorder.banner_texts().back() == "Day 2", "the banners after \"Day 2\" wait for the story card (%s)" % [recorder.banner_texts()])
	_level_up()
	recorder.dismiss_story()
	await _wait(LONG)
	_check(recorder.banner_texts().back() == "Level up!", "and for the perk pick (%s)" % [recorder.banner_texts()])
	recorder.answer_perk_pick(0)
	_check(await _next_banner(recorder, "A chest by the trees!") >= 0.0, "the pick answered, the chest's comes first")
	_check(await _next_banner(recorder, BANNER) >= 5.5, "then the omen's, once that has been read (%s)" % [recorder.banner_texts()])
	var omen: Dictionary = recorder.handed.back()
	_check(omen["subtitle"] == TIP and omen["icon"] == RunSession.omen_tonight().icon_texture(), "with its tip and its icon")
	_level_up()
	recorder.answer_perk_pick(0)
	_check(await _next_banner(recorder, BANNER) >= 3.5, "cut off by a level-up, it comes again")
	var handed: int = recorder.banner_texts().size()
	await _wait(LONG)
	_check(recorder.banner_texts().size() == handed, "but once read, no more (%s)" % [recorder.banner_texts()])
	Announcements.unregister_display(recorder)


## The camp's own HUD: the icon's days and nights, and Continue.
func _check_icon_and_continue() -> void:
	await _start_fresh_run(_thieves(RunConfig.for_chapter(1)))
	_check(_omen_icon() == null, "no omen icon on day 1")
	await _skip_to_dawn(1)
	_check(_omen_icon() == null, "nor through night 1")
	TimeManager.skip_phase()
	var icon: Control = _omen_icon()
	_check(icon != null and icon.tooltip_text.contains("Thieves' Night") and icon.tooltip_text.contains(TIP),
		"day 2: the omen's icon is up, with its name and tip on hover")
	if icon != null:
		var clock: Rect2 = _main.find_children("*", "Control", true, false).filter(func(node: Node) -> bool:
			return node is HudWidgets.DayClock)[0].get_global_rect()
		var rect: Rect2 = icon.get_global_rect()
		var badge: Rect2 = Rect2(895, 58, 0, 0).grow(33)
		_check(rect.position.x > clock.end.x and rect.end.x < badge.position.x and rect.position.y < clock.end.y,
			"beside the clock, clear of the push badges (%s)" % rect)
	_story_card_shown().dismiss()
	_check(await _wait_until(func() -> bool: return _label_on_screen(_hud(), BANNER.to_upper()) and _label_on_screen(_hud(), TIP), 12.0),
		"the HUD draws the omen's banner")
	_skip_to_night()
	_check(_omen_icon() != null, "the icon stays through the night")
	TimeManager.skip_phase()
	_check(_omen_icon() == null, "and goes at dawn")
	_story_card_shown().dismiss()

	await _continue_from(SaveManager.load_save(), _thieves(RunConfig.for_chapter(1)))
	_check(TimeManager.day_number == 3 and _omen_icon() != null, "after Continue the icon is up at once")
	_check(await _wait_until(func() -> bool: return _label_on_screen(_hud(), BANNER.to_upper()), 12.0) and _story_card_shown() == null,
		"and the banner comes, without Mum's note again")

	await _start_fresh_run(_thieves(RunConfig.for_chapter(2)))
	TimeManager.start_run(6)
	_check(_omen_icon() != null, "Chapter 2, day 6: an icon")
	TimeManager.start_run(7)
	_check(_omen_icon() == null, "the Moon-Eater's day: none")


## `run` with the smoke settings, Thieves' Night on every omen night, and
## perk picks that wait to be answered.
func _thieves(run: RunConfig, chest_day: int = 0) -> RunConfig:
	_run_of(run, 5.0)
	run.omen_override = &"thieves"
	run.day_chest_day = chest_day
	return run


func _level_up() -> void:
	var player: Hero = Party.player_hero()
	ProgressionManager.award_xp(player, ProgressionManager.get_xp_to_next_level(player), &"test")


## The game seconds until the next banner is handed, or -1 if it is not
## `text`.
func _next_banner(recorder: AnnouncementRecorder, text: String) -> float:
	var before: int = recorder.banner_texts().size()
	var timer: SceneTreeTimer = get_tree().create_timer(60.0, true, false, false)
	await _wait_until(func() -> bool: return recorder.banner_texts().size() > before, 30.0)
	return 60.0 - timer.time_left if recorder.banner_texts().size() > before and recorder.banner_texts().back() == text else -1.0


## The omen's icon on screen, found by its tooltip, or null.
func _omen_icon() -> Control:
	for node in _hud().find_children("*", "Control", true, false):
		if (node as Control).tooltip_text.contains("Night:") and (node as Control).is_visible_in_tree():
			return node as Control
	return null
