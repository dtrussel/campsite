class_name LoadingScreen
extends CanvasLayer

## LoadingScreen
##
## The team's key art shown while the camp loads after
## Play / Continue / Again, instead of a frozen frame. It sits on the
## root (so it survives the scene change), loads the gameplay scene and
## the run's campsite and mobs on a background thread, swaps the camp in, and fades
## away once the WarmUp has shown everything the run needs. Keys do
## nothing meanwhile. A tip for kids runs along the bottom.
##
##   LoadingScreen.load_scene("res://scenes/main/Main.tscn")

## Shown at least this long, so the art never just flashes by.
const MIN_SECONDS: float = 1.2
const FADE_IN: float = 0.2
const FADE_OUT: float = 0.35

## The team's paintings, each with tips that fit it:
## [art, [[tip, icon], ...]]. Short, simple words for young players.
const SCREENS: Array = [
	["res://assets/ui/key_art.webp", [
		["Give {companion} a job: gather, guard or repair.", "{companion_portrait}"],
		["Hurt? Press R to eat berries and heal.", "res://assets/icons/berries.png"],
		["Keep the campfire burning all night long!", "res://assets/icons/campfire.png"],
		["Did you fall down? {companion} comes to help you up!", "{companion_portrait}"],
		["Is {companion} down? Stand close to help!", "{companion_portrait}"],
		["Put big stones around the campfire: your camp grows, and you can build more!", "res://assets/icons/stone_ring.png"],
		["Press B to build. Pick what you want by its picture.", "res://assets/icons/table.png"],
		["Win chapters and earn badges to open new buildings!", "res://assets/icons/scarecrow.png"],
	]],
	# The two storybook paintings that give nothing away.
	["res://assets/ui/story/story_c1_1.webp", [
		["Mum left pages from her notebook. Look for them at dawn.", "res://assets/icons/tent.png"],
		["Keep the fire burning, no matter what.", "res://assets/icons/campfire.png"],
	]],
	["res://assets/ui/story/story_c2_2.webp", [
		["Glow Shards are bits of moonlight. Bring them to the Moon Lantern!", "res://assets/icons/glow_shards.png"],
		["Each shard makes the Moon Lantern's safe ring bigger.", "res://assets/icons/lantern.png"],
	]],
	["res://assets/ui/loading_imp.webp", [
		["Torches slow the Shadow Imps down.", "res://assets/icons/torch.png"],
		["Wait for a bunch of imps, then press Space!", "res://assets/icons/portrait_imp.png"],
		["The pink badge shows where the monsters will come from.", "res://assets/icons/portrait_imp.png"],
		["What comes tonight? Look at the picture by the clock.", "res://assets/icons/omen_swarm.png"],
		["Glow Lanterns zap imps that come too close.", "res://assets/icons/lantern.png"],
		["Imps love the campfire: build fences around it!", "res://assets/icons/fence.png"],
		["Hold the mouse button and pull: that makes a whole row of fences!", "res://assets/icons/fence.png"],
		["A Gate opens for you, but not for monsters.", "res://assets/icons/gate.png"],
		["Shadow Imps aren't mean. They're lost and cold, so they crowd the light.", "res://assets/icons/portrait_imp.png"],
	]],
	["res://assets/ui/loading_beast.webp", [
		["Watch the Bramble Beast's fists: step away before the SLAM!", ""],
		["Bramble Beasts smash fences first. Reinforced Walls last longer.", "res://assets/icons/stone.png"],
		["Click a fence to turn it into a strong wall. Other buildings can get better too!", "res://assets/icons/wall.png"],
		["No fence? Then the Bramble Beast goes for your fire!", "res://assets/icons/fence.png"],
		["Bramble Beasts are old fallen trees that the dark woke up.", "res://assets/icons/tree.png"],
	]],
	["res://assets/ui/loading_gremlin.webp", [
		["Build a Storage Crate so Mushroom Gremlins can't grab everything.", "res://assets/icons/crate.png"],
		["Wrong place? Click a building by day to move it.", "res://assets/icons/tower.png"],
		["Don't need it? Take a building down by day and get half back.", "res://assets/icons/wood.png"],
		["Catch a gremlin to get your things back!", "res://assets/icons/mushrooms.png"],
		["Gremlins run home to the Hollow with what they grab. Be quick!", "res://assets/icons/mushrooms.png"],
	]],
]

## The picture shown last time, so the next load shows another one.
static var _last_screen: int = -1

## How full the bar is when everything is loaded; the WarmUp does the rest.
const LOADED: float = 0.7

var _path: String = ""
## What is still to load: `_path`, then the run's campsite and mobs.
var _to_load: Array[String] = []
var _load_count: int = 1
## Keeps what is loaded alive until the camp's own definitions hold it.
var _loaded: Dictionary = {}  # path -> Resource
var _warm_up: WarmUp = null
## When loading and the warm-up began, by the real clock: `_elapsed` falls
## behind when a frame is long.
var _load_from: int = 0
var _warm_from: int = 0
var _root: Control = null
var _art: TextureRect = null
var _bar: ProgressBar = null
var _elapsed: float = 0.0
var _screen: int = -1
var _tip: int = -1
var _swapped: bool = false
var _finishing: bool = false


## Shows the loading screen and switches to `path` when it has loaded.
static func load_scene(path: String) -> LoadingScreen:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var screen: LoadingScreen = LoadingScreen.new()
	screen._path = path
	tree.root.add_child(screen)
	return screen


## A still copy for screenshots and the validator: no loading.
## `index` picks the painting and `tip` its tip (-1 = random).
static func preview(progress: float = 0.6, index: int = -1, tip: int = -1) -> LoadingScreen:
	var screen: LoadingScreen = LoadingScreen.new()
	screen._screen = index
	screen._tip = tip
	screen._build()
	screen._bar.value = progress
	screen.set_process(false)
	return screen


## Whether the camp is open and being warmed up.
func is_warming_up() -> bool:
	return _warm_up != null and not _finishing


func _ready() -> void:
	if _root == null:
		_build()
	if _path == "":
		return
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, FADE_IN)
	_load_from = Time.get_ticks_msec()
	_to_load = [_path]
	_to_load.append_array(WarmUp.scene_paths(RunSession.config))
	_load_count = _to_load.size()
	_request_next()


## One at a time: they share models and scripts.
func _request_next() -> void:
	if not _to_load.is_empty() and ResourceLoader.load_threaded_request(_to_load[0]) != OK:
		_take_loaded(null)


## The front of the queue is loaded, or null: it could not be.
func _take_loaded(resource: Resource) -> void:
	var path: String = _to_load.pop_front()
	if resource == null:
		push_warning("LoadingScreen: could not load %s in the background" % path)
		resource = load(path)
	_loaded[path] = resource
	_request_next()


## No key reaches the camp (its controls overlay) under the painting.
func _input(event: InputEvent) -> void:
	if _path != "" and not _finishing and event is InputEventKey and not event.is_action("toggle_frame_rate"):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _path == "":
		return
	_elapsed += delta
	# The slowest possible zoom, for a little life.
	_art.scale = Vector2.ONE * (1.0 + minf(_elapsed, 6.0) * 0.007)
	if not _to_load.is_empty():
		_poll_load()
	elif not _swapped:
		_swapped = true
		get_tree().change_scene_to_packed(_loaded[_path] as PackedScene)
	elif _warm_up == null:
		# The camp is in the tree, and has started its run.
		_warm_from = Time.get_ticks_msec()
		_warm_up = WarmUp.new()
		add_child(_warm_up)
		_warm_up.show_all(RunSession.config)
	else:
		_bar.value = lerpf(LOADED, 1.0, _warm_up.progress)
		if not _finishing and _elapsed >= MIN_SECONDS and _warm_up.progress >= 1.0:
			_finish()


func _poll_load() -> void:
	var progress: Array = []
	var status: int = ResourceLoader.load_threaded_get_status(_to_load[0], progress)
	var part: float = float(progress[0]) if not progress.is_empty() else 0.0
	_bar.value = maxf(_bar.value, LOADED * (_load_count - _to_load.size() + part) / _load_count)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		_take_loaded(ResourceLoader.load_threaded_get(_to_load[0]))
	elif status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_take_loaded(null)


func _finish() -> void:
	_finishing = true
	var now: int = Time.get_ticks_msec()
	PlaytestLog.write("loaded seconds=%.1f warm_up=%.1f" % [(now - _load_from) / 1000.0, (now - _warm_from) / 1000.0])
	var tween: Tween = create_tween()
	tween.tween_property(_root, "modulate:a", 0.0, FADE_OUT)
	tween.tween_callback(queue_free)


func _build() -> void:
	_root = Control.new()
	UiKit.full_rect(_root)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP  # nothing clicks through
	_root.theme = UiKit.theme()
	add_child(_root)

	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.06, 0.035, 0.02)
	UiKit.full_rect(backdrop)
	_root.add_child(backdrop)

	if _screen < 0 or _screen >= SCREENS.size():
		_screen = _pick_screen()
	var entry: Array = SCREENS[_screen]
	_art = TextureRect.new()
	_art.texture = load(String(entry[0])) as Texture2D
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UiKit.full_rect(_art)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.resized.connect(func() -> void: _art.pivot_offset = _art.size * 0.5)
	_root.add_child(_art)

	# A dark band along the bottom so the text reads over the painting.
	var shade: TextureRect = TextureRect.new()
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(0.07, 0.035, 0.02, 0.0))
	gradient.set_color(1, Color(0.07, 0.035, 0.02, 0.88))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	shade.offset_top = -190
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)

	var column: VBoxContainer = UiKit.vbox(10)
	column.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	column.custom_minimum_size = Vector2(760, 0)
	column.position = Vector2(-380, -128)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(column)

	var heading: Label = UiKit.title("Loading the camp...", 30, UiKit.COLOR_GOLD)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)

	_bar = ProgressBar.new()
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(760, 10)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = UiKit.COLOR_GOLD
	fill.set_corner_radius_all(4)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = Color(0.12, 0.07, 0.04, 0.85)
	back.border_color = UiKit.COLOR_GOLD_DARK
	back.set_border_width_all(1)
	back.set_corner_radius_all(4)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.add_theme_stylebox_override("background", back)
	column.add_child(_bar)

	var tips: Array = entry[1]
	var tip: Array = tips[_tip if _tip >= 0 else randi() % tips.size()]
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	var tip_icon: Texture2D = null
	if String(tip[1]) == "{companion_portrait}":
		tip_icon = RunSession.config.companion().portrait
	elif String(tip[1]) != "" and ResourceLoader.exists(String(tip[1])):
		tip_icon = load(String(tip[1])) as Texture2D
	if tip_icon != null:
		var icon: TextureRect = TextureRect.new()
		icon.texture = tip_icon
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(40, 40)
		row.add_child(icon)
	var text: Label = UiKit.label(UiKit.party_text(String(tip[0])), 22, UiKit.COLOR_GOLD_LIGHT)
	text.add_theme_constant_override("outline_size", 6)
	text.add_theme_color_override("font_outline_color", UiKit.COLOR_INK)
	row.add_child(text)


## A random painting, never the same as last time.
static func _pick_screen() -> int:
	var index: int = randi() % SCREENS.size()
	if SCREENS.size() > 1 and index == _last_screen:
		index = (index + 1 + randi() % (SCREENS.size() - 1)) % SCREENS.size()
	_last_screen = index
	return index

