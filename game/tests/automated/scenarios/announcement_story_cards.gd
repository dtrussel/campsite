extends "res://tests/automated/smoke_scenario.gd"

## Story cards through Announcements: the first Glow Shard's card and
## the dawn beat's, queued behind a card still talking, dropped when the
## run ends, and barks held while one is open. A test recorder is the
## display.


func run() -> void:
	await _check_shard_and_dawn_cards()
	await _check_queue_dropped_at_run_end()
	await _check_barks_wait_for_a_card()
	await _check_kept_card_opens_when_a_display_registers()


## Registers a fresh recorder as the display, in the HUD's place.
func _record() -> AnnouncementRecorder:
	var recorder: AnnouncementRecorder = AnnouncementRecorder.new()
	Announcements.register_display(recorder)
	return recorder


## The first shard of a run opens its card with the lantern hint; more
## shards do not. The dawn card waits while it talks, then opens.
func _check_shard_and_dawn_cards() -> void:
	print("smoke: --- announcement story cards scenario ---")
	await _start_fresh_run()
	var recorder: AnnouncementRecorder = _record()
	_check(not Announcements.is_story_open(), "no story card is open at the start of a run")
	ResourceManager.add(&"glow_shards", 2)
	var cards: Array[Dictionary] = recorder.stories()
	var hint: String = MoonLantern.find(get_tree()).hint_text()
	_check(cards.size() == 1 and (cards[0]["beat"] as StoryBeat).trigger == &"shard" and String(cards[0]["hint"]) == hint,
		"the first Glow Shard of a run opens its card, with the lantern hint (%s)" % [cards])
	_check(Announcements.is_story_open(), "and a story card is open")
	ResourceManager.add(&"glow_shards", 1)
	_check(recorder.stories().size() == 1, "the next shard opens no card")
	await _skip_to_dawn(1)
	_check(recorder.stories().size() == 1, "the dawn card waits while the shard card talks")
	recorder.dismiss_story()
	await get_tree().process_frame
	cards = recorder.stories()
	var dawn: StoryBeat = cards.back()["beat"] as StoryBeat if cards.size() == 2 else null
	_check(dawn != null and dawn.trigger == &"dawn" and dawn == StoryLibrary.first(&"dawn", 1, 1),
		"then the night 1 dawn card opens (%s)" % [cards])
	_check(Announcements.is_story_open(), "a story card is open again")
	recorder.dismiss_story()
	await get_tree().process_frame
	_check(not Announcements.is_story_open() and recorder.stories().size() == 2, "dismissed with nothing waiting: none open")
	Announcements.unregister_display(recorder)
	await _close_main()


## A card waiting behind an open one is dropped when the run ends.
func _check_queue_dropped_at_run_end() -> void:
	await _start_fresh_run()
	var recorder: AnnouncementRecorder = _record()
	ResourceManager.add(&"glow_shards", 1)
	await _skip_to_dawn(1)
	_check(recorder.stories().size() == 1, "the dawn card waits behind the shard card")
	var player: Node = get_tree().get_first_node_in_group("player")
	player.call("take_damage", 99999)
	_check(not GameManager.is_playing(), "the run has ended")
	recorder.dismiss_story()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(recorder.stories().size() == 1 and not Announcements.is_story_open(),
		"the waiting dawn card is dropped when the run ends")
	Announcements.unregister_display(recorder)
	await _close_main()
	await _start_fresh_run()
	recorder = _record()
	ResourceManager.add(&"glow_shards", 1)
	_check(recorder.stories().size() == 1, "a new run opens its own first shard card")
	Announcements.unregister_display(recorder)
	await _close_main()


## The bark director holds barks while Announcements has a card open.
func _check_barks_wait_for_a_card() -> void:
	await _start_fresh_run()
	var recorder: AnnouncementRecorder = _record()
	var director: BarkDirector = get_tree().get_first_node_in_group("bark_director") as BarkDirector
	ResourceManager.add(&"glow_shards", 1)
	director.clock += 60.0
	_check(not director.bark(&"thief"), "no bark while a story card is open")
	recorder.dismiss_story()
	await get_tree().process_frame
	_check(director.bark(&"thief"), "the bark goes once the card is dismissed")
	Announcements.unregister_display(recorder)
	await _close_main()


## A card kept while no display is registered opens once one registers.
func _check_kept_card_opens_when_a_display_registers() -> void:
	await _start_fresh_run()
	Announcements.unregister_display(_hud())
	ResourceManager.add(&"glow_shards", 1)
	_check(not Announcements.is_story_open(), "with no display, the first shard's card waits")
	var recorder: AnnouncementRecorder = _record()
	_check(recorder.stories().size() == 1 and Announcements.is_story_open(),
		"it opens once a display registers (%s)" % [recorder.stories()])
	Announcements.unregister_display(recorder)
	await _close_main()
