class_name BuildingCard
extends CanvasLayer

## BuildingCard
##
## The small card beside a finished building the player clicked: its name,
## its HP and what can be done with it (BuildingAction.of), each off with
## its reason. The game keeps running. It closes on Esc, on a click
## elsewhere, when the building is gone, and when something else takes
## over (build mode, a hero down, the end of the run).

const GROUP: StringName = &"building_card"
const WIDTH: float = 250.0
## What the card keeps clear of at the screen's edges, in pixels: the top
## strip and the hero bar.
const MARGIN_TOP: float = 104.0
const MARGIN_BOTTOM: float = 140.0
const MARGIN_SIDE: float = 10.0
## Pixels between the building and the card.
const GAP: float = 26.0
const _BUTTON_HEIGHT: float = 44.0
## More actions than this (a choice of upgrades) stand in two columns: one
## would run off the bottom of the screen.
const _MOST_IN_A_COLUMN: int = 3

## The building the card is for, or null while it is closed.
var building: Building = null

var _panel: PanelContainer = null
var _name: Label = null
var _hp: HudWidgets.StatBar = null
var _hint: Label = null
var _rows: GridContainer = null
var _actions: Array[BuildingAction] = []
var _shown_hp: int = -1
var _shown_stage: Upgrade.Stage = Upgrade.Stage.NONE
## Which side of the building it is on: 1 right, -1 left.
var _side: float = 1.0


## Opens the camp's card for `target`, a finished building.
static func open_for(target: Building) -> void:
	var card: BuildingCard = target.get_tree().get_first_node_in_group(GROUP) as BuildingCard
	if card != null:
		card.open(target)


func _init() -> void:
	name = "BuildingCard"
	layer = 0  # under the HUD, so a perk pick or a story card covers it
	add_to_group(GROUP)


func _ready() -> void:
	_panel = UiKit.panel(12)
	_panel.theme = UiKit.theme()
	_panel.custom_minimum_size = Vector2(WIDTH, 0)
	_panel.visible = false
	add_child(_panel)
	ScreenRoom.keep_clear(_panel)
	var column: VBoxContainer = UiKit.vbox(6)
	_panel.add_child(column)
	_name = UiKit.label("", 20, UiKit.COLOR_GOLD_LIGHT)
	_name.add_theme_font_override("font", Fx.bold_font())
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_name)
	_hp = HudWidgets.StatBar.new()
	_hp.custom_minimum_size = Vector2(0, 17)
	column.add_child(_hp)
	_hint = _line("", UiKit.COLOR_LEAF)
	column.add_child(_hint)
	_rows = GridContainer.new()
	_rows.add_theme_constant_override("h_separation", 14)
	_rows.add_theme_constant_override("v_separation", 6)
	column.add_child(_rows)
	ResourceManager.resource_changed.connect(func(_id: StringName, _value: int, _delta: int) -> void: _refresh())
	ResourceManager.caps_changed.connect(_refresh)
	TimeManager.phase_changed.connect(func(_phase: int) -> void: _refresh())
	PerkManager.perks_changed.connect(_refresh)


func is_open() -> bool:
	return building != null


func open(target: Building) -> void:
	building = target
	var fire: BaseCore = get_tree().get_first_node_in_group("base_core") as BaseCore
	if fire != null and not fire.rank_raised.is_connected(_on_rank_raised):
		fire.rank_raised.connect(_on_rank_raised)
	_name.text = target.definition.display_name
	_clear_rows()
	_refresh()
	_panel.visible = true
	_panel.reset_size()
	_side = _best_side()
	_place()


func _on_rank_raised(_rank: int) -> void:
	_refresh()


func close() -> void:
	building = null
	_panel.visible = false


# Before the pause menu and the clicks on the world hear of it.
func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] \
			and not _panel.get_global_rect().has_point(click.position):
		close()  # the click goes on to what it hit


func _process(_delta: float) -> void:
	if not is_open():
		return
	if not _is_still_up():
		close()
		return
	if building.current_hp != _shown_hp or Upgrade.stage_of(building) != _shown_stage \
			or _right_click_hint() != _hint.text:
		_refresh()
	_place()


func _is_still_up() -> bool:
	return is_instance_valid(building) and building.is_standing() and GameManager.is_playing() \
		and not BuildManager.is_in_build_mode() and not Party.is_player_down()


func _refresh() -> void:
	if not is_open() or not is_instance_valid(building) or not building.is_standing():
		return
	_shown_hp = building.current_hp
	_shown_stage = Upgrade.stage_of(building)
	_hp.set_values(building.current_hp, building.get_max_hp())
	_hint.text = _right_click_hint()
	_hint.visible = _hint.text != ""
	# The same rows stay, so a button under the mouse is not swapped out
	# in the middle of a click.
	var now: Array[BuildingAction] = BuildingAction.of(building)
	if _shows(now):
		return
	_clear_rows()
	_actions = now
	_rows.columns = 1 if now.size() <= _MOST_IN_A_COLUMN else 2
	for action in now:
		_rows.add_child(_make_row(action))
	_panel.reset_size()


func _shows(actions: Array[BuildingAction]) -> bool:
	if actions.size() != _actions.size():
		return false
	for i in actions.size():
		if not actions[i].looks_like(_actions[i]):
			return false
	return true


func _clear_rows() -> void:
	_actions = []
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()


func _right_click_hint() -> String:
	if building.is_build_site():
		return "Right-click it to work on it"
	if building is BerryPlanter and (building as BerryPlanter).is_ripe_for_picking():
		return "Right-click it to pick %d Berries" % (building as BerryPlanter).berries()
	if Repair.needs_repair(building):
		if building is CampBell and (building as CampBell).reason_off() == "":
			return "Right-click it to repair, or E beside it to ring it"
		return "Right-click it to repair"
	if building is CampBell:
		return (building as CampBell).card_hint()
	return "Right-click it to craft" if building is CraftingTable else ""


## An action: its button, the items it costs or gives, what it does, and
## why it is off.
func _make_row(action: BuildingAction) -> Control:
	var row: VBoxContainer = UiKit.vbox(2)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(UiKit.divider(WIDTH - 40.0))
	var button: Button = HudWidgets.icon_button(action.glyph, action.label, _on_action.bind(action),
		UiKit.COLOR_GOLD_LIGHT, action.picture, false, _BUTTON_HEIGHT)
	button.custom_minimum_size.x = 0.0
	button.add_theme_font_size_override("font_size", 17)
	button.disabled = action.reason_off != ""
	row.add_child(button)
	if action.items_word != "" or not action.items.is_empty():
		var items: HBoxContainer = HBoxContainer.new()
		items.alignment = BoxContainer.ALIGNMENT_CENTER
		items.add_theme_constant_override("separation", 8)
		items.add_child(UiKit.label(action.items_word, 16))
		for id in action.items.keys():
			var item: ResourceDefinition = ResourceManager.get_definition(StringName(id))
			items.add_child(HudWidgets.icon_count(item.icon if item != null else null, "star",
				str(action.items[id]), 28))
		row.add_child(items)
	if action.note != "":
		row.add_child(_line(action.note, UiKit.COLOR_TEXT))
	if action.reason_off != "":
		row.add_child(_line(action.reason_off, UiKit.COLOR_EMBER))
	return row


func _line(text: String, color: Color) -> Label:
	var line: Label = UiKit.label(text, 15, color)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(WIDTH - 40.0, 0)
	return line


func _on_action(action: BuildingAction) -> void:
	if is_open() and _is_still_up() and action.reason_off == "":
		action.run.call()
		_refresh()


# --- Place -------------------------------------------------------------------

func _place() -> void:
	_panel.position = _rect_on(_side).position


## The side where the card hides least of the HUD, the building and the
## fighters.
func _best_side() -> float:
	var others: Array[Rect2] = ScreenRoom.fighters(get_viewport())
	_panel.visible = false
	ScreenRoom.add_plates(get_tree(), others)
	_panel.visible = true
	others.append(Rect2(_spot(), Vector2.ZERO).grow(_half_width()))
	return 1.0 if ScreenRoom.covered(_rect_on(1.0), others) <= ScreenRoom.covered(_rect_on(-1.0), others) else -1.0


## Beside the building, but always whole on the screen.
func _rect_on(side: float) -> Rect2:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var size: Vector2 = _panel.size
	var spot: Vector2 = _spot()
	var reach: float = _half_width() + GAP
	var x: float = spot.x + reach if side > 0.0 else spot.x - reach - size.x
	return Rect2(clampf(x, MARGIN_SIDE, maxf(MARGIN_SIDE, view.x - MARGIN_SIDE - size.x)),
		clampf(spot.y - size.y * 0.5, MARGIN_TOP, maxf(MARGIN_TOP, view.y - MARGIN_BOTTOM - size.y)), size.x, size.y)


## The building's middle on the screen.
func _spot() -> Vector2:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return get_viewport().get_visible_rect().size * 0.5
	return camera.unproject_position(building.global_position + Vector3.UP * building.definition.footprint_size.y * 0.5)


## Half the building's width on the screen, whichever way it is turned.
func _half_width() -> float:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return 0.0
	var size: Vector3 = building.definition.footprint_size
	var side: Vector3 = camera.global_basis.x * maxf(size.x, size.z) * 0.5
	return absf(camera.unproject_position(building.global_position + side).x
		- camera.unproject_position(building.global_position).x)
