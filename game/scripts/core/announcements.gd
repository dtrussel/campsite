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
## So far the time-of-day banners, the mob arrivals and the boss bar go
## through here; the HUD still raises its other announcements itself.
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


func _banner(text: String, color: Color, subtitle: String = "") -> void:
	if _display != null and is_instance_valid(_display):
		_display.call(&"show_banner", text, color, subtitle)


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


func _on_node_added(node: Node) -> void:
	if node is MobSpawner:
		(node as MobSpawner).mob_spawned.connect(_on_mob_spawned)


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
