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
## So far the time-of-day banners go through here; the HUD still raises
## its other announcements itself.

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


## Makes `display` the one announcements are handed to, in place of any
## display registered before.
func register_display(display: Object) -> void:
	_display = display


## Stops handing announcements to `display`; a no-op when another
## display has taken its place since.
func unregister_display(display: Object) -> void:
	if _display == display:
		_display = null


func _banner(text: String, color: Color, subtitle: String = "") -> void:
	if _display != null and is_instance_valid(_display):
		_display.call(&"show_banner", text, color, subtitle)
