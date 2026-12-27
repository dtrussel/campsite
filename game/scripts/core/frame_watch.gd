extends Node

## FrameWatch
##
## Watches how smoothly the game runs on the player's machine. Writes one
## line per phase of a run (day, sunset, night, dawn) to the playtest log,
## and shows the frame rate in a corner while F3 is on. When play stays
## slow it has GraphicsQuality suggest Low. Time spent paused
## or in another window is left out.

const SHOW_EVERY_SECONDS: float = 0.5

## The last line written to the playtest log.
var last_line: String = ""

var _phase: FrameTally = FrameTally.new()
var _phase_name: String = ""
var _day: int = 0
var _slow_spell: SlowSpell = SlowSpell.new()
var _shown: FrameTally = FrameTally.new()
var _shown_for: float = 0.0
var _last_usec: int = 0
var _focused: bool = true
var _display: CanvasLayer = null
var _label: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TimeManager.phase_changed.connect(func(_phase_id: int) -> void: _next_phase())
	GameManager.run_ended.connect(func(_won: bool, _reason: String) -> void: _write_phase())


func _exit_tree() -> void:
	_write_phase()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_focused = false
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_focused = true
			_last_usec = 0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_frame_rate"):
		if _display == null:
			_build_display()
		else:
			_display.visible = not _display.visible


func is_display_shown() -> bool:
	return _display != null and _display.visible


func _process(_delta: float) -> void:
	# The clock, not delta: the engine scales delta and caps long frames.
	var now: int = Time.get_ticks_usec()
	var ms: float = (now - _last_usec) / 1000.0
	var first: bool = _last_usec == 0
	_last_usec = now
	if first or not _focused:
		return
	if TimeManager.is_running and not get_tree().paused:
		_phase.add(ms)
		# With nothing drawn (the tests) a frame says nothing of the graphics.
		if _slow_spell.add(ms) and DisplayServer.get_name() != "headless":
			GraphicsQuality.suggest_low()
	if is_display_shown():
		_shown.add(ms)
		_shown_for += ms / 1000.0
		if _shown_for >= SHOW_EVERY_SECONDS:
			_label.text = "%.0f fps   worst %.0f ms" % [_shown.average_fps(), _shown.worst_ms()[0]]
			_shown.clear()
			_shown_for = 0.0


func _next_phase() -> void:
	_write_phase()
	_phase_name = TimeManager.get_phase_name().to_lower()
	_day = TimeManager.day_number


func _write_phase() -> void:
	if _phase.frames == 0 or _phase_name == "":
		_phase.clear()
		return
	var size: Vector2i = DisplayServer.window_get_size()
	last_line = "frames phase=%s day=%d %s window=%dx%d quality=%s" % [
		_phase_name, _day, _phase.summary(), size.x, size.y, GraphicsQuality.NAMES[GraphicsQuality.level].to_lower()]
	PlaytestLog.write(last_line)
	_phase.clear()


func _build_display() -> void:
	_display = CanvasLayer.new()
	_display.layer = 120  # over the loading screen too
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.position = Vector2(8, 690)
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_constant_override("outline_size", 6)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.text = "..."
	_display.add_child(_label)
	add_child(_display)
