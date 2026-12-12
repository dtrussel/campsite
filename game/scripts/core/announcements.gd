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
## Every banner, story card, toast and the boss bar the run shows goes
## through here; the display only draws them.
##
## The perk pick is not an announcement but a request: pick_perk()
## hands it to the display and answers with the chosen perk. No banner
## is handed while a pick is open.
##
## Saving system (RunSession): the mob kinds met this run, so a Continue
## does not introduce them again.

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
	_connect_story_cards()
	# The spawners, the lantern and the heroes come and go with the camp.
	get_tree().node_added.connect(_on_node_added)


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


# --- Mob arrivals and the boss bar ---

const COLOR_BEAST: Color = Color(0.6, 0.9, 0.35)
const COLOR_SNEAK: Color = Color(0.85, 0.55, 1.0)
const COLOR_THEFT: Color = Color(1.0, 0.55, 0.5)
## A plain first sighting (an imp) waits this long after it arrives, so
## the "Night" banner that comes just before it is read first.
const FIRST_SIGHTING_DELAY: float = 2.5
const _SAVE_MET_MOBS: String = "met_mobs"

## The mob kinds met this run (MobDefinition.id -> true): the first of
## each is introduced with its description.
var _met_mobs: Dictionary = {}


## Saving system: the mob kinds met this run.
func save_state() -> Dictionary:
	var met: Array = []
	for id in _met_mobs.keys():
		met.append(String(id))
	met.sort()
	return {_SAVE_MET_MOBS: met}


## Saving system: the mob kinds met in the saved run; a save without
## them (from before they were saved) loads as none met.
func load_state(data: Dictionary) -> void:
	var met: Variant = data.get(_SAVE_MET_MOBS, [])
	if met is Array:
		for id in met as Array:
			_met_mobs[StringName(str(id))] = true


## Saving system: a fresh run has met no mob kinds.
func reset() -> void:
	_met_mobs = {}


## Hooks the camp's announcing nodes as they enter: each mob spawner's
## arrivals, the lantern's stages and each hero going down.
func _on_node_added(node: Node) -> void:
	if node is MobSpawner:
		(node as MobSpawner).mob_spawned.connect(_on_mob_spawned)
	elif node is MoonLantern:
		(node as MoonLantern).stage_changed.connect(_on_lantern_stage)
	elif node is Hero:
		(node as Hero).down_changed.connect(_on_hero_down_changed.bind(node))


## A heavy mob, a thief and the boss each get their own warning; the
## first of a kind in a run also says what it is.
func _on_mob_spawned(mob: Node3D, definition: MobDefinition) -> void:
	if definition == null:
		return
	var about: String = ""
	if not _met_mobs.has(definition.id):
		_met_mobs[definition.id] = true
		about = definition.description
	if definition.is_boss and mob is BossController:
		_boss_rises(mob as BossController, definition, about)
	elif definition.prefers_buildings:
		_banner("%s!" % definition.display_name, COLOR_BEAST, about)
	elif definition.steals_resources:
		_banner("%s!" % definition.display_name, COLOR_SNEAK, about)
		mob.stole.connect(func(_m: Node3D, item: StringName, amount: int) -> void:
			_banner("Thief! -%d %s" % [amount, _item_name(item)], COLOR_THEFT))
		mob.escaped.connect(func(_m: Node3D, item: StringName, amount: int) -> void:
			_banner("It got away with %d %s!" % [amount, _item_name(item)], COLOR_THEFT))
	elif about != "":
		var name_text: String = "%s!" % definition.display_name
		get_tree().create_timer(FIRST_SIGHTING_DELAY, false).timeout.connect(func() -> void:
			if GameManager.is_playing():
				_banner(name_text, _moon_color(), about))


## The boss bar goes up with the boss; its reach for the lantern and its
## calming are announced, and calmed, the bar comes down.
func _boss_rises(boss: BossController, definition: MobDefinition, about: String) -> void:
	_to_display(&"show_boss_bar", [boss])
	_banner("%s rises!" % definition.display_name, _moon_color(), about)
	boss.phase_changed.connect(func(_phase: int) -> void:
		if boss.is_draining():
			_banner("It wants the lantern!", _moon_color()))
	boss.calmed.connect(func(_b: Node3D) -> void:
		_to_display(&"hide_boss_bar", [])
		_banner("It let the moon go!", _moon_color()))


func _moon_color() -> Color:
	return UiKit.COLOR_MOON.lightened(0.4)


func _item_name(id: StringName) -> String:
	var definition: ResourceDefinition = ResourceManager.get_definition(id)
	return definition.display_name if definition != null else String(id)


func _to_display(method: StringName, args: Array) -> void:
	if _display != null and is_instance_valid(_display):
		_display.callv(method, args)
