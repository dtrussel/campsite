class_name RescuePlate
extends PanelContainer

## RescuePlate
##
## The HUD's plate for a rescue (Rescue has the rules), above the hero
## bar. Down, the player sees who is coming and the seconds left, then
## the rescue's progress; helping the companion up shows its progress
## too. Hidden the rest of the time. While a perk pick is open it drops
## over the hero bar, clear of the cards; while the build bar is open it
## goes up above that.

## The bottom edge's offset from the screen's: above the hero bar, or over
## it during a perk pick.
const PLACE_Y: float = -136.0
const PLACE_Y_PICKING: float = -20.0
const _BUILD_BAR_GAP: float = 6.0
const BAR_SIZE: Vector2 = Vector2(300, 16)
const _WAIT_COLOR: Color = Color(0.85, 0.32, 0.22)
const _WAIT_TOP: Color = Color(1.0, 0.62, 0.42)
const _HELP_COLOR: Color = Color(0.33, 0.62, 0.24)
const _HELP_TOP: Color = Color(0.62, 0.86, 0.42)

## The build bar, which has the place above the hero bar first.
var build_bar: Control = null
var _text: Label = null
var _seconds: Label = null
var _bar: HudWidgets.StatBar = null


func _init() -> void:
	name = "RescuePlate"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.COLOR_WOOD, UiKit.COLOR_BRASS_DARK, 10))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	# Always the companion's face: the one coming, or the one being helped.
	var portrait: HudWidgets.Portrait = HudWidgets.Portrait.new(RunSession.config.companion().portrait)
	portrait.custom_minimum_size = Vector2(56, 56)
	portrait.show_level = false
	row.add_child(portrait)
	var column: VBoxContainer = UiKit.vbox(6)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(column)
	_text = UiKit.label("", 22, UiKit.COLOR_GOLD_LIGHT)
	_text.add_theme_font_override("font", Fx.bold_font())
	column.add_child(_text)
	_bar = HudWidgets.StatBar.new()
	_bar.custom_minimum_size = BAR_SIZE
	_bar.show_text = false
	_bar.tick_every = 0.0
	column.add_child(_bar)
	_seconds = UiKit.title("", 38, UiKit.COLOR_GOLD_LIGHT)
	_seconds.custom_minimum_size = Vector2(56, 0)
	_seconds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seconds.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_seconds)
	visible = false


func _process(_delta: float) -> void:
	var rescue: Rescue = Rescue.find(get_tree())
	var player: Hero = Party.player_hero()
	var companion: Hero = Party.companion()
	visible = false
	if rescue == null:
		return
	if rescue.is_under_way(player):
		_show("{companion} is helping you up!", rescue.progress(player), _HELP_COLOR, _HELP_TOP)
	elif rescue.can_rescue(player):
		_show("{companion} is coming!", rescue.seconds_left() / rescue.wait_seconds, _WAIT_COLOR, _WAIT_TOP,
			str(ceili(rescue.seconds_left())))
	elif rescue.is_under_way(companion):
		_show("Helping {companion} up!", rescue.progress(companion), _HELP_COLOR, _HELP_TOP)


func _show(text: String, ratio: float, color: Color, top: Color, seconds: String = "") -> void:
	visible = true
	offset_bottom = PLACE_Y_PICKING if PerkManager.is_picking() else PLACE_Y
	if build_bar != null and build_bar.visible:
		offset_bottom = build_bar.offset_bottom - build_bar.size.y - _BUILD_BAR_GAP
	offset_top = offset_bottom  # it grows up from there
	_text.text = UiKit.party_text(text)
	_seconds.text = seconds
	_seconds.visible = seconds != ""
	_bar.fill_color = color
	_bar.fill_top = top
	_bar.set_values(ratio, 1.0)
