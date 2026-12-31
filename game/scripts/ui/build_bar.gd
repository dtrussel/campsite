class_name BuildBar
extends PanelContainer

## BuildBar
##
## Build mode's bar along the bottom of the screen, above the hero bar: a
## BuildSlot for every building, in the order of the number keys, under a
## line with the chosen one's name and whether it can go where the ghost
## stands. One not on offer yet wears a padlock, and choosing it only says
## why. A click on a slot chooses it, as its key does
## (BuildManager has the keys). It shows while build mode is on, except
## under a perk pick, which has the mouse and the keys 1-3 to itself.
## While a finished building is moved it is only the line: there is
## nothing to choose or to pay.

## The bottom edge's offset from the screen's.
const PLACE_Y: float = -140.0
const CAN_PLACE: String = "Click to place it"
const CAN_PUT_DOWN: String = "Click to put it down"
const BLOCKED: String = "It can't go here"
const TOO_DEAR: String = "You need more for it"
## How long the line says why a building cannot be chosen.
const REFUSED_SECONDS: float = 2.5
const _GAP: float = 6.0
const _GOOD_COLOR: Color = Color(0.62, 0.92, 0.5)
const _BAD_COLOR: Color = Color(1.0, 0.6, 0.5)

var _slots: Array[BuildSlot] = []
var _row: HBoxContainer = null
var _name: Label = null
var _status: Label = null
## The building last refused, and how long that is still said.
var _refused: BuildingDefinition = null
var _refused_left: float = 0.0


func _init() -> void:
	name = "BuildBar"
	# It takes the clicks between the slots too, so none builds behind it.
	mouse_filter = Control.MOUSE_FILTER_STOP
	var style: StyleBox = UiKit.panel_style(UiKit.COLOR_WOOD, UiKit.COLOR_BRASS_DARK, 7)
	style.content_margin_left = 10
	style.content_margin_right = 10
	add_theme_stylebox_override("panel", style)
	var column: VBoxContainer = UiKit.vbox(6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var heading: HBoxContainer = HBoxContainer.new()
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.add_theme_constant_override("separation", 12)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(heading)
	_name = UiKit.label("", 19, UiKit.COLOR_GOLD_LIGHT)
	_name.add_theme_font_override("font", Fx.bold_font())
	heading.add_child(_name)
	_status = UiKit.label("", 16)
	heading.add_child(_status)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 4)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_row)
	visible = false


func _ready() -> void:
	BuildManager.build_mode_entered.connect(func(_definition: BuildingDefinition) -> void:
		_refused_left = 0.0
		_refresh())
	BuildManager.choice_refused.connect(func(definition: BuildingDefinition, _reason: String) -> void:
		_refused = definition
		_refused_left = REFUSED_SECONDS)
	BuildManager.build_mode_exited.connect(_refresh)


func _process(delta: float) -> void:
	_refused_left -= delta
	_refresh()


## A right-click on the bar cancels, as anywhere else.
func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("cancel_build"):
		accept_event()
		BuildManager.exit_build_mode()


func slots() -> Array[BuildSlot]:
	return _slots


func status_text() -> String:
	return _status.text


## Moves right, beside `card`, while that reaches down to the bar; null
## when no story card is open.
func make_room_for(card: Control) -> void:
	var shift: float = 0.0
	if visible and card != null:
		var screen: Vector2 = get_viewport_rect().size
		var card_rect: Rect2 = card.get_global_rect()
		if card_rect.end.y > screen.y + PLACE_Y - size.y:
			shift = maxf(0.0, card_rect.end.x + _GAP - (screen.x - size.x) * 0.5)
	offset_left = shift
	offset_right = shift  # it grows both ways from there


func _refresh() -> void:
	visible = BuildManager.is_in_build_mode() and not PerkManager.is_picking()
	if not visible:
		return
	_row.visible = not BuildManager.is_moving()
	var known: Array[BuildingDefinition] = BuildManager.get_known_definitions()
	if _slots.map(func(slot: BuildSlot) -> BuildingDefinition: return slot.definition) != known:
		_fill(known)
	var chosen: BuildingDefinition = BuildManager.get_active_definition()
	for slot in _slots:
		slot.refresh(slot.definition == chosen, BuildOffer.reason_off(slot.definition))
	if _refused_left > 0.0:
		_name.text = _refused.display_name
		_say(BuildOffer.reason_off(_refused), _BAD_COLOR)
		return
	_name.text = chosen.display_name
	if BuildManager.can_place_here():
		_say(CAN_PUT_DOWN if BuildManager.is_moving() else CAN_PLACE, _GOOD_COLOR)
	elif not BuildManager.is_moving() and not BuildOffer.is_on(chosen):
		_say(BuildOffer.reason_off(chosen), _BAD_COLOR)  # the one just placed was the only one
	elif BuildManager.is_moving() or ResourceManager.can_afford(BuildManager.cost_of(chosen)):
		_say(BLOCKED, _BAD_COLOR)
	else:
		_say(TOO_DEAR, _BAD_COLOR)


func _fill(known: Array[BuildingDefinition]) -> void:
	for slot in _slots:
		_row.remove_child(slot)
		slot.queue_free()
	_slots.clear()
	for i in known.size():
		var slot: BuildSlot = BuildSlot.new(known[i], BuildManager.number_key(i))
		# A right-click goes on to the bar (_gui_input).
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		slot.pressed.connect(func() -> void:
			AudioManager.play_sfx(&"ui_click")
			BuildManager.choose(slot.definition))
		_row.add_child(slot)
		_slots.append(slot)


func _say(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)
