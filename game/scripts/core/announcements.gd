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
## The perk pick is not an announcement but a request: pick_perk()
## hands it to the display and answers with the chosen perk. No banner
## is handed while a pick is open.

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
	_hook_progress()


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
	if _perk_pick_open:
		return
	if _display != null and is_instance_valid(_display):
		_display.call(&"show_banner", text, color, subtitle)


# --- Progress: level-ups, the lantern, torches, the companion, chests, toasts ---

const COLOR_LEVEL_UP: Color = Color(1.0, 0.86, 0.45)
const COLOR_TORCH: Color = Color(1, 0.75, 0.35)
const COLOR_OUCH: Color = Color(1, 0.6, 0.45)


func _hook_progress() -> void:
	ProgressionManager.level_up.connect(_on_level_up)
	CraftingManager.crafted.connect(_on_crafted)
	Profile.badge_earned.connect(func(badge: BadgeDefinition) -> void:
		toast("Badge earned: %s!" % badge.display_name, badge.icon))
	GameManager.day_chest_placed.connect(_on_day_chest_placed)
	# The lantern and the heroes come and go with the camp.
	get_tree().node_added.connect(_on_node_added)


## Hands a toast to the display: a short note such as a badge earned or
## a perk taken. Modules with something to note call it.
func toast(text: String, icon: String = "", color: Color = UiKit.COLOR_GOLD_LIGHT) -> void:
	if _display != null and is_instance_valid(_display):
		_display.call(&"show_toast", text, icon, color)


## The player's hero levelling up, held back while a save is restored
## (its level-ups are replayed quietly).
func _on_level_up(character: Node, _new_level: int) -> void:
	if Party.role_of(character) == Party.PLAYER and not RunSession.is_restoring():
		_banner("Level up!", COLOR_LEVEL_UP)


func _on_crafted(recipe: CraftingRecipe, _crafter: Node) -> void:
	if recipe.output_id == &"torch":
		_banner("Torch!  Q", COLOR_TORCH)


func _on_day_chest_placed(chest: Node3D) -> void:
	_banner("A chest by the trees!", UiKit.COLOR_MOON.lightened(0.4), "Find it before night")
	(chest as DayChest).opened.connect(func(page: JournalPage) -> void:
		toast("Mum's journal: %s!" % page.title, "crate", UiKit.COLOR_MOON.lightened(0.5)))


func _on_node_added(node: Node) -> void:
	if node is MoonLantern:
		(node as MoonLantern).stage_changed.connect(_on_lantern_stage)
	elif node is Hero:
		(node as Hero).down_changed.connect(_on_hero_down_changed.bind(node))


func _on_lantern_stage(stage: int, max_stage: int) -> void:
	if stage >= max_stage:
		_banner("The Moon Lantern shines!", UiKit.COLOR_MOON.lightened(0.4))
	elif stage > 0:
		_banner("The lantern glows brighter!", UiKit.COLOR_MOON.lightened(0.4))


## Only the companion going down is announced; the player's hero has
## its own fanfare.
func _on_hero_down_changed(is_down: bool, hero: Node) -> void:
	if is_down and Party.role_of(hero) == Party.COMPANION:
		_banner("Ouch!", COLOR_OUCH)


# --- The perk pick --------------------------------------------------------------

var _perk_pick_open: bool = false
## Counts the picks asked; a late answer to an older pick is ignored.
var _perk_pick_number: int = 0
## The open pick's `on_picked`.
var _perk_picked: Callable = Callable()


## Asks the display to let the player pick one of `cards`; `on_picked`
## gets the chosen perk (or the auto-pick after `auto_pick_seconds`), or
## null when the pick is closed without one. False, and nothing asked,
## with no display: the caller decides for itself.
func pick_perk(cards: Array[PerkDefinition], auto_pick_seconds: float, on_picked: Callable) -> bool:
	if _display == null or not is_instance_valid(_display):
		return false
	_perk_pick_open = true
	_perk_pick_number += 1
	_perk_picked = on_picked
	_display.call(&"pick_perk", cards, auto_pick_seconds, _answer_perk_pick.bind(_perk_pick_number, on_picked))
	return true


## Whether a perk pick is open (asked and not yet answered).
func is_picking_perk() -> bool:
	return _perk_pick_open


## Closes the open pick without a card (the run ended, or a new run):
## the display closes its picker, and the pick is answered with null.
func close_perk_pick() -> void:
	if not _perk_pick_open:
		return
	if _display != null and is_instance_valid(_display) and _display.has_method(&"close_perk_pick"):
		_display.call(&"close_perk_pick")
	# The display is gone or did not answer: answer for it.
	_answer_perk_pick(null, _perk_pick_number, _perk_picked)


func _answer_perk_pick(perk: PerkDefinition, number: int, on_picked: Callable) -> void:
	if not _perk_pick_open or number != _perk_pick_number:
		return
	_perk_pick_open = false
	_perk_picked = Callable()
	on_picked.call(perk)
