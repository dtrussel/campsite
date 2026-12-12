extends Node

## Announcements (autoload)
##
## Decides what the player is told about the run and when, and hands
## each announcement to the registered display. The HUD registers
## itself as the display when it enters the camp and unregisters when
## it leaves; the smoke tests register an AnnouncementRecorder instead.
## With no display registered, announcements are dropped.
##
## A display is any object with these methods (the HUD and the
## AnnouncementRecorder are the two adapters):
##
##   show_banner(text: String, color: Color, subtitle: String) -> void
##   show_story(beat: StoryBeat, hint: String, on_dismissed: Callable) -> void
##       calls on_dismissed once the player has closed the card
##   show_toast(text: String, icon: String, color: Color) -> void
##   show_boss_bar(boss: BossController) -> void
##   hide_boss_bar() -> void
##   pick_perk(cards: Array[PerkDefinition], auto_pick_seconds: float,
##             on_picked: Callable) -> void
##       calls on_picked with the chosen perk (or the auto-pick)
##
## So far the time-of-day banners and the story cards go through here;
## the HUD still raises its other announcements itself.

const COLOR_DAY: Color = Color(1, 0.95, 0.8)
const COLOR_SUNSET: Color = Color(1, 0.6, 0.45)
const COLOR_NIGHT: Color = Color(0.75, 0.65, 1.0)
const COLOR_DAWN: Color = Color(1, 0.88, 0.65)

var _display: Object = null


func _ready() -> void:
	TimeManager.day_started.connect(func(day_number: int) -> void:
		_banner("Day %d" % day_number, COLOR_DAY))
	TimeManager.sunset_warning.connect(func(_seconds: float) -> void:
		_banner("Back to the fire!", COLOR_SUNSET))
	TimeManager.night_started.connect(func(day_number: int) -> void:
		_banner("Night %d!" % day_number, COLOR_NIGHT))
	TimeManager.dawn_started.connect(func(_day_number: int) -> void:
		_banner("Good morning!", COLOR_DAWN))
	_connect_story_cards()


## Makes `display` the one announcements are handed to, in place of any
## display registered before.
func register_display(display: Object) -> void:
	_display = display


## Stops handing announcements to `display`; a no-op when another
## display has taken its place since.
func unregister_display(display: Object) -> void:
	if _display == display:
		_display = null
		# The card it drew went with it.
		_close_story()


func _banner(text: String, color: Color, subtitle: String = "") -> void:
	if _display != null and is_instance_valid(_display):
		_display.call(&"show_banner", text, color, subtitle)


# --- Story cards ---------------------------------------------------------
#
# The first Glow Shard's card and each dawn beat's, with the lantern
# hint. A card still talking is never cut short: the next waits here and
# opens once the display reports the open card dismissed. The queue is
# dropped when the run ends (and when a new one starts). With no display
# a card waits in the queue rather than being dropped.

## Beats waiting behind the open card, in order: [StoryBeat, hint].
var _story_queue: Array = []
var _story_shown: bool = false
## Counts the cards handed, so a dismissal from a card no longer current
## (its display has gone) opens nothing.
var _story_serial: int = 0
## Whether this run's first Glow Shard card is still to come.
var _shard_card_due: bool = true


func _connect_story_cards() -> void:
	GameManager.run_started.connect(_on_run_started_for_story)
	GameManager.run_ended.connect(func(_won: bool, _reason: String) -> void:
		_story_queue.clear())
	GameManager.dawn_beat_played.connect(func(beat: StoryBeat) -> void:
		_story(beat, _lantern_hint()))
	ResourceManager.resource_changed.connect(_on_resource_changed_for_story)


## Whether a story card is open on the display (the bark director holds
## its barks while one is).
func is_story_open() -> bool:
	return _story_shown


func _on_run_started_for_story() -> void:
	_story_queue.clear()
	# A continued run that has picked up shards already had its card.
	_shard_card_due = int(GameManager.stats.get(&"shards", 0)) == 0


func _on_resource_changed_for_story(id: StringName, _value: int, delta: int) -> void:
	if id != MoonLantern.SHARD_ID or delta <= 0 or not _shard_card_due:
		return
	if not GameManager.is_playing() or RunSession.is_restoring():
		return
	_shard_card_due = false
	_story(StoryLibrary.first(&"shard", RunSession.config.chapter), _lantern_hint())


## Opens `beat`'s card now, or queues it behind the open one.
func _story(beat: StoryBeat, hint: String) -> void:
	if beat == null:
		return
	_story_queue.append([beat, hint])
	_open_next_story()


func _open_next_story() -> void:
	if _story_shown or _story_queue.is_empty() or not GameManager.is_playing():
		return
	if _display == null or not is_instance_valid(_display):
		return
	var next: Array = _story_queue.pop_front()
	_story_shown = true
	_story_serial += 1
	var serial: int = _story_serial
	_display.call(&"show_story", next[0] as StoryBeat, String(next[1]), func() -> void:
		if serial == _story_serial:
			_close_story()
			_open_next_story())


func _close_story() -> void:
	_story_shown = false
	_story_serial += 1


func _lantern_hint() -> String:
	var lantern: MoonLantern = MoonLantern.find(get_tree())
	return lantern.hint_text() if lantern != null else ""
