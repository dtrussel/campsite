extends Node

## Announcements (autoload): decides what the player is told and when, and
## hands it to the registered display (see software-architecture.md).

const COLOR_DAY: Color = Color(1, 0.95, 0.8)
const COLOR_SUNSET: Color = Color(1, 0.6, 0.45)
const COLOR_NIGHT: Color = Color(0.75, 0.65, 1.0)
const COLOR_DAWN: Color = Color(1, 0.88, 0.65)

var _display: Object = null


func _ready() -> void:
	TimeManager.day_started.connect(func(day_number: int) -> void:
		_banner("Day %d" % day_number, COLOR_DAY)
		var omen: OmenDefinition = RunSession.omen_tonight()
		if omen != null:
			_news.append(Banner.new("Tonight: %s!" % omen.display_name, COLOR_NIGHT, omen.tip, &"", omen.icon_texture())))
	TimeManager.sunset_warning.connect(func(_seconds: float) -> void:
		_banner("Back to the fire!", COLOR_SUNSET))
	TimeManager.night_started.connect(func(day_number: int) -> void:
		_news = _news.filter(func(banner: Banner) -> bool: return banner.lasts)
		_banner("Night %d!" % day_number, COLOR_NIGHT))
	TimeManager.dawn_started.connect(func(_day_number: int) -> void:
		_banner("Good morning!", COLOR_DAWN))
	# Nothing comes after dawn or the end of the run.
	TimeManager.dawn_started.connect(func(_day_number: int) -> void:
		_to_display(&"hide_push_warning", []))
	GameManager.run_ended.connect(func(_won: bool, _reason: String) -> void:
		_news.clear()
		_to_display(&"hide_push_warning", []))
	_hook_progress()
	_connect_story_cards()
	# The spawners, the lantern and the heroes come and go with the camp.
	get_tree().node_added.connect(_on_node_added)


## Makes `display` the one announcements are handed to, in place of any
## display registered before.
func register_display(display: Object) -> void:
	_display = display
	_open_next_story()


## Stops handing announcements to `display`; a no-op when another
## display has taken its place since.
func unregister_display(display: Object) -> void:
	if _display == display:
		_display = null
		# The card it drew went with it.
		_close_story()


func _process(delta: float) -> void:
	_since_banner += delta
	_play_news()


## How long a banner stays up between its fades, in game seconds; one with
## a subtitle needs a moment longer to read.
const BANNER_SECONDS: float = 3.5
const SUBTITLE_SECONDS: float = 2.0
const BANNER_FADE_IN: float = 0.25
const BANNER_FADE_OUT: float = 0.6


## A banner to hand; `meets` is the mob kind it introduces, if any, which
## counts as met once the banner reaches a display.
class Banner:
	var text: String
	var color: Color
	var subtitle: String
	var meets: StringName
	var icon: Texture2D
	## Whether it is still news after nightfall.
	var lasts: bool = false

	func _init(text_: String, color_: Color, subtitle_: String = "", meets_: StringName = &"", icon_: Texture2D = null) -> void:
		text = text_
		color = color_
		subtitle = subtitle_
		meets = meets_
		icon = icon_

	## Game seconds until it has been read and starts to fade.
	func read_seconds() -> float:
		return BANNER_FADE_IN + Announcements.banner_seconds(subtitle)


static func banner_seconds(subtitle: String) -> float:
	return BANNER_SECONDS + (SUBTITLE_SECONDS if subtitle != "" else 0.0)


## The latest banner raised while a perk pick is open: it shows when the
## pick closes, so what happened under the cards is still read.
var _held_banner: Banner = null


func _banner(text: String, color: Color, subtitle: String = "", meets: StringName = &"") -> void:
	var banner: Banner = Banner.new(text, color, subtitle, meets)
	if _perk_pick_open:
		_held_banner = banner
	else:
		_hand_banner(banner)


func _hand_banner(banner: Banner) -> void:
	if not _has_display():
		return
	if banner.meets != &"":
		_met_mobs[banner.meets] = true
	_since_banner = 0.0
	_banner_gone_after = banner.read_seconds() + BANNER_FADE_OUT
	_news_up = false
	_display.call(&"show_banner", banner.text, banner.color, banner.subtitle, banner.icon)


## Hands the banner held through a pick, unless the run has ended since.
func _release_held_banner() -> void:
	var banner: Banner = _held_banner
	_held_banner = null
	if banner != null and GameManager.is_playing():
		_hand_banner(banner)


# --- The day's news: the day chest, tonight's omen, a new camp rank ---
# They come with something else (the day itself, a level-up), so each
# waits its turn: after the dawn's story card, any perk pick and the
# banner before it. One cut off before it could be read comes again.
# Nightfall drops what is over by then.

var _news: Array[Banner] = []
## Whether the first of _news is on the display now.
var _news_up: bool = false
## Game seconds since the last banner was handed, and how long it stays.
var _since_banner: float = 0.0
var _banner_gone_after: float = 0.0


func _play_news() -> void:
	if _news.is_empty():
		return
	if _news_up:
		if _since_banner >= _news[0].read_seconds():
			_news.pop_front()
			_news_up = false
		return
	if not GameManager.is_playing() or not _has_display() or _since_banner < _banner_gone_after:
		return
	if _perk_pick_open or _story_shown or not _story_queue.is_empty():
		return
	_hand_banner(_news[0])
	_news_up = true


func _has_display() -> bool:
	return _display != null and is_instance_valid(_display)


# --- Progress: level-ups, the lantern, torches, the companion, chests, toasts ---

const COLOR_LEVEL_UP: Color = Color(1.0, 0.86, 0.45)
const COLOR_TORCH: Color = Color(1, 0.75, 0.35)
const COLOR_OUCH: Color = Color(1, 0.6, 0.45)
## More would run under the toasts beside the banner.
const NAMES_A_LINE: int = 4


func _hook_progress() -> void:
	ProgressionManager.level_up.connect(_on_level_up)
	CraftingManager.crafted.connect(_on_crafted)
	Profile.badge_earned.connect(func(badge: BadgeDefinition) -> void:
		toast("Badge earned: %s!" % badge.display_name, badge.icon)
		if GameManager.is_playing():  # the end screen names what a win opens
			for building in BuildingUnlocks.told_by(badge):
				toast("New building: %s!" % building.display_name, building.icon.resource_path.get_file().get_basename()))
	GameManager.day_chest_placed.connect(_on_day_chest_placed)


## Hands a toast to the display: a short note such as a badge earned or
## a perk taken. Modules with something to note call it. False with no
## display to show it.
func toast(text: String, icon: String = "", color: Color = UiKit.COLOR_GOLD_LIGHT, seconds: float = HudToast.SECONDS) -> bool:
	if not _has_display():
		return false
	_display.call(&"show_toast", text, icon, color, seconds)
	return true


## The player's hero levelling up, held back while a save is restored
## (its level-ups are replayed quietly).
func _on_level_up(character: Node, _new_level: int) -> void:
	if Party.role_of(character) == Party.PLAYER and not RunSession.is_restoring():
		_banner("Level up!", COLOR_LEVEL_UP)


func _on_crafted(recipe: CraftingRecipe, _crafter: Node) -> void:
	if recipe.output_id == &"torch":
		_banner("Torch!  Q", COLOR_TORCH)


## Says what the camp's new rank opened.
func _on_rank_raised(rank: int) -> void:
	var told: PackedStringArray = []
	for part in [["You can build: ", BuildOffer.opened_by(rank)], ["Upgrades: ", BuildOffer.upgrades_opened_by(rank)]]:
		if not (part[1] as Array).is_empty():
			told.append(part[0] + _names_of(part[1]))
	var banner: Banner = Banner.new("Camp rank %d!" % rank, COLOR_LEVEL_UP, "\n".join(told))
	banner.lasts = true
	_news.append(banner)


## The buildings' names, on as many lines as a banner has room for.
func _names_of(buildings: Array[BuildingDefinition]) -> String:
	var text: String = ""
	for i in buildings.size():
		if i > 0:
			text += ",\n" if i % NAMES_A_LINE == 0 else ", "
		text += buildings[i].display_name
	return text


func _on_day_chest_placed(chest: Node3D) -> void:
	_news.append(Banner.new("A chest by the trees!", _moon_color(), "Find it before night"))
	(chest as DayChest).opened.connect(func(page: JournalPage) -> void:
		toast("Mum's journal: %s!" % page.title, "crate", UiKit.COLOR_MOON.lightened(0.5)))


func _on_lantern_stage(stage: int, max_stage: int) -> void:
	if stage >= max_stage:
		_banner("The Moon Lantern shines!", _moon_color())
	elif stage > 0:
		_banner("The lantern glows brighter!", _moon_color())


## The companion going down is announced, saying how to help them up
## while that is still possible; the HUD's rescue plate says the rest.
func _on_hero_down_changed(is_down: bool, hero: Node) -> void:
	if is_down and Party.role_of(hero) == Party.COMPANION:
		var rescue: Rescue = Rescue.find(get_tree())
		var help: String = "Stand by {companion} to help!" if rescue != null and rescue.can_rescue(hero as Hero) else ""
		_banner("Ouch!", COLOR_OUCH, UiKit.party_text(help))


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
	if not _has_display():
		return false
	_perk_pick_open = true
	_news_up = false  # the pick covers it
	_perk_pick_number += 1
	_perk_picked = on_picked
	_display.call(&"pick_perk", cards, auto_pick_seconds, _answer_perk_pick.bind(_perk_pick_number, on_picked))
	return true


## Whether a perk pick is open (asked and not yet answered).
func is_picking_perk() -> bool:
	return _perk_pick_open


## Closes the open pick without a card (the run ended, or a new run):
## the pick is answered with null, once, and the display closes its
## picker. The banner held through it is dropped.
func close_perk_pick() -> void:
	if not _perk_pick_open:
		return
	var on_picked: Callable = _perk_picked
	_end_perk_pick()
	_held_banner = null
	# Already answered: the display's own answer as it closes is ignored.
	if _has_display() and _display.has_method(&"close_perk_pick"):
		_display.call(&"close_perk_pick")
	on_picked.call(null)


func _answer_perk_pick(perk: PerkDefinition, number: int, on_picked: Callable) -> void:
	if not _perk_pick_open or number != _perk_pick_number:
		return
	_end_perk_pick()
	on_picked.call(perk)
	# The answer may have asked for the next pick: the banner waits for it.
	if not _perk_pick_open:
		_release_held_banner()


func _end_perk_pick() -> void:
	_perk_pick_open = false
	_perk_picked = Callable()


# --- Story cards ---------------------------------------------------------
# A card still talking is never cut short: the next waits in the queue.

## A story card waiting behind the open one.
class QueuedStory:
	var beat: StoryBeat
	var hint: String

	func _init(beat_: StoryBeat, hint_: String) -> void:
		beat = beat_
		hint = hint_


## Cards waiting behind the open one, in order; kept while no display is
## registered.
var _story_queue: Array[QueuedStory] = []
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
	_story_queue.append(QueuedStory.new(beat, hint))
	_open_next_story()


func _open_next_story() -> void:
	if _story_shown or _story_queue.is_empty() or not GameManager.is_playing():
		return
	if not _has_display():
		return
	var next: QueuedStory = _story_queue.pop_front()
	_story_shown = true
	_story_serial += 1
	var serial: int = _story_serial
	_display.call(&"show_story", next.beat, next.hint, func() -> void:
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


## Saving system: a fresh run has met no mob kinds, and nothing from the
## last run waits to be shown in it.
func reset() -> void:
	_met_mobs = {}
	_story_queue.clear()
	_close_story()
	_held_banner = null
	_news.clear()
	_news_up = false
	_banner_gone_after = 0.0


## Hooks the camp's announcing nodes as they enter: each mob spawner's
## arrivals, the lantern's stages, the campfire's ranks and each hero
## going down.
func _on_node_added(node: Node) -> void:
	# A node that leaves and re-enters the tree is hooked once.
	if node is MobSpawner:
		var spawned: Signal = (node as MobSpawner).mob_spawned
		if not spawned.is_connected(_on_mob_spawned):
			spawned.connect(_on_mob_spawned)
			(node as MobSpawner).push_warned.connect(_on_push_warned)
	elif node is MoonLantern:
		var stage: Signal = (node as MoonLantern).stage_changed
		if not stage.is_connected(_on_lantern_stage):
			stage.connect(_on_lantern_stage)
	elif node is BaseCore:
		var raised: Signal = (node as BaseCore).rank_raised
		if not raised.is_connected(_on_rank_raised):
			raised.connect(_on_rank_raised)
	elif node is Hero:
		var down: Signal = (node as Hero).down_changed
		var on_down: Callable = _on_hero_down_changed.bind(node)
		if not down.is_connected(on_down):
			down.connect(on_down)


## A heavy mob, a thief and the boss each get their own warning; the
## first of a kind in a run also says what it is.
func _on_mob_spawned(mob: Node3D, definition: MobDefinition) -> void:
	if definition == null:
		return
	var about: String = "" if _met_mobs.has(definition.id) else definition.description
	var meets: StringName = definition.id if about != "" else &""
	if definition.is_boss and mob is BossController:
		_boss_rises(mob as BossController, definition, about, meets)
	elif definition.prefers_buildings:
		_banner("%s!" % definition.display_name, COLOR_BEAST, about, meets)
	elif definition.steals_resources:
		_banner("%s!" % definition.display_name, COLOR_SNEAK, about, meets)
		mob.stole.connect(func(_m: Node3D, item: StringName, amount: int) -> void:
			_banner("Thief! -%d %s" % [amount, _item_name(item)], COLOR_THEFT))
		mob.escaped.connect(func(_m: Node3D, item: StringName, amount: int) -> void:
			_banner("It got away with %d %s!" % [amount, _item_name(item)], COLOR_THEFT))
	elif about != "":
		var name_text: String = "%s!" % definition.display_name
		get_tree().create_timer(FIRST_SIGHTING_DELAY, false).timeout.connect(func() -> void:
			# Another of its kind may have been introduced meanwhile.
			if GameManager.is_playing() and not _met_mobs.has(meets):
				_banner(name_text, _moon_color(), about, meets))


## The boss bar goes up with the boss; its reach for the lantern and its
## calming are announced, and calmed, the bar comes down.
func _boss_rises(boss: BossController, definition: MobDefinition, about: String, meets: StringName) -> void:
	_to_display(&"show_boss_bar", [boss])
	_banner("%s rises!" % definition.display_name, _moon_color(), about, meets)
	boss.phase_changed.connect(func(_phase: int) -> void:
		if boss.is_draining():
			_banner("It wants the lantern!", _moon_color()))
	boss.calmed.connect(func(_b: Node3D) -> void:
		_to_display(&"hide_boss_bar", [])
		_banner("It let the moon go!", _moon_color()))


## A push is coming from `points` in `seconds`: marked at once, even
## under a perk pick (held back, it would come too late to help).
func _on_push_warned(points: Array[Vector3], seconds: float) -> void:
	_to_display(&"show_push_warning", [points, seconds])


func _moon_color() -> Color:
	return UiKit.COLOR_MOON.lightened(0.4)


func _item_name(id: StringName) -> String:
	var definition: ResourceDefinition = ResourceManager.get_definition(id)
	return definition.display_name if definition != null else String(id)


func _to_display(method: StringName, args: Array) -> void:
	if _has_display():
		_display.callv(method, args)
