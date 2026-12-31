class_name BuildSlot
extends Button

## BuildSlot
##
## One building on the build bar: its picture with its number key, and
## under it what it costs now. Dimmed while it cannot be paid for, with
## what is short in red. A locked building wears a padlock, and its
## reason stands in the tooltip.

const WIDTH: float = 68.0
const _PICTURE: float = 56.0
const _COST_ICON: float = 21.0
## A line of costs; a third item goes on a second line.
const _COST_LINE: float = 23.0
const _SHORT_COLOR: Color = Color(1.0, 0.5, 0.42)

var definition: BuildingDefinition = null
var _picture: HudWidgets.AbilitySlot = null
var _lock: HudWidgets.Glyph = null
var _cost_row: HFlowContainer = null
var _cost: Dictionary = {}
var _cost_labels: Dictionary = {}  # item id -> Label


func _init(building: BuildingDefinition, key: String) -> void:
	definition = building
	focus_mode = Control.FOCUS_NONE
	# On the press, as placing is.
	action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var column: VBoxContainer = UiKit.vbox(3)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(column)
	add_child(column)
	_picture = HudWidgets.AbilitySlot.new(building.icon, key)
	_picture.custom_minimum_size = Vector2(_PICTURE, _PICTURE)
	_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_picture)
	_lock = HudWidgets.Glyph.new("lock", UiKit.COLOR_GOLD_LIGHT, _PICTURE * 0.6)
	_lock.position = Vector2.ONE * _PICTURE * 0.2
	_lock.visible = false
	_picture.add_child(_lock)
	_cost_row = HFlowContainer.new()
	_cost_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_cost_row.add_theme_constant_override("h_separation", 3)
	_cost_row.add_theme_constant_override("v_separation", 0)
	_cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_cost_row)
	custom_minimum_size = Vector2(WIDTH, _PICTURE + 3.0 + _COST_LINE * 2.0)


## Shows the building as it stands now: its cost, whether the stash has
## that, and whether it is the one chosen. `lock_reason` says why it is
## not on offer yet ("" when it is).
func refresh(chosen: bool, lock_reason: String = "") -> void:
	_show_cost(BuildManager.cost_of(definition))
	_picture.highlight = chosen
	_picture.set_state(lock_reason == "" and ResourceManager.can_afford(_cost))
	_lock.visible = lock_reason != ""
	_cost_row.modulate.a = 1.0 if lock_reason == "" else 0.5
	var about: String = lock_reason if lock_reason != "" else UiKit.party_text(definition.description)
	tooltip_text = "%s: %s" % [definition.display_name, about]


func key_text() -> String:
	return _picture.key_text


func picture() -> Texture2D:
	return _picture.icon


## The cost on the slot, as {item id: count}, read off its labels.
func cost_shown() -> Dictionary:
	var out: Dictionary = {}
	for id: StringName in _cost_labels:
		out[id] = int((_cost_labels[id] as Label).text)
	return out


func is_dimmed() -> bool:
	return not _picture.enabled


func is_chosen() -> bool:
	return _picture.highlight


func is_locked() -> bool:
	return _lock.visible


func _show_cost(cost: Dictionary) -> void:
	if cost != _cost:
		_cost = cost
		_build_cost_row()
	for id: StringName in _cost_labels:
		var is_short: bool = not ResourceManager.has(id, int(_cost[id]))
		(_cost_labels[id] as Label).add_theme_color_override("font_color", _SHORT_COLOR if is_short else UiKit.COLOR_TEXT)


func _build_cost_row() -> void:
	for child in _cost_row.get_children():
		_cost_row.remove_child(child)
		child.queue_free()
	_cost_labels.clear()
	for key in _cost:
		var item: ResourceDefinition = ResourceManager.get_definition(StringName(key))
		var entry: HBoxContainer = HudWidgets.icon_count(item.icon if item != null else null, "star", str(int(_cost[key])), _COST_ICON)
		entry.add_theme_constant_override("separation", -2)
		for child in entry.get_children():
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		var count: Label = entry.get_child(1) as Label
		count.add_theme_font_size_override("font_size", 16)
		entry.custom_minimum_size.y = _COST_LINE
		count.custom_minimum_size.y = _COST_LINE
		count.add_theme_constant_override("outline_size", 4)
		_cost_labels[StringName(key)] = count
		_cost_row.add_child(entry)
