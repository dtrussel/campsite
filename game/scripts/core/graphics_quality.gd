extends Node

## GraphicsQuality (autoload)
##
## The one setting for how much of the look is drawn: Low, Medium or High,
## from the pause menu, kept in user://settings.cfg (section "video").
## LEVELS is the only place that knows what each level leaves out. It acts
## on whatever world is open, in a run or behind the title: any sun and
## environment that enters the tree, the nodes WorldDressing puts in
## FAR_FOREST and GRASS, and the lamps' light on the ground (GroundGlow). It never changes the rules of a run.

enum Level { LOW, MEDIUM, HIGH }
const NAMES: PackedStringArray = ["Low", "Medium", "High"]
const DEFAULT: int = Level.MEDIUM
const SETTINGS_PATH: String = "user://settings.cfg"

## Models at the back of the forest: they cast on High only.
const FAR_FOREST: StringName = &"far_forest"
## MultiMeshInstance3Ds that may be thinned out.
const GRASS: StringName = &"thinnable_grass"

## shadow_reach: how far the sun's shadows go, in metres (0: none).
## lamp_pixels, lamp_beat: how fine the picture of the lamps' light on the
## ground is, and how many frames may share one (GroundGlow).
## lines: the most lines the 3D picture has (0: as many as the window).
## Heroes and mobs keep their outlines on every level.
const LEVELS: Dictionary = {
	Level.HIGH: {"shadow_reach": 36.0, "far_forest_casts": true,
		"prop_outlines": true, "glow": true, "grass": 1.0, "lamp_pixels": 256, "lamp_beat": 1, "lines": 0, "blur": PostFx.Blur.SOFT},
	Level.MEDIUM: {"shadow_reach": 26.0, "far_forest_casts": false,
		"prop_outlines": false, "glow": true, "grass": 1.0, "lamp_pixels": 256, "lamp_beat": 1, "lines": 720, "blur": PostFx.Blur.OFF},
	Level.LOW: {"shadow_reach": 0.0, "far_forest_casts": false,
		"prop_outlines": false, "glow": false, "grass": 0.5, "lamp_pixels": 128, "lamp_beat": 2, "lines": 540, "blur": PostFx.Blur.OFF},
}

## Long enough to read in the middle of a fight: it comes only once.
const SUGGESTION_SECONDS: float = 10.0

var level: int = DEFAULT


func _ready() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		level = clampi(int(config.get_value("video", "quality", DEFAULT)), Level.LOW, Level.HIGH)
	Stylize.set_prop_outlines(_now("prop_outlines"))
	get_tree().root.size_changed.connect(_fit_lines)
	_fit_lines()
	get_tree().node_added.connect(_on_node_added)


## Picks a level for this device: saved, with the blur that goes with it
## (the player may change the blur after).
func set_level(new_level: int) -> void:
	var config: ConfigFile = ConfigFile.new()
	config.load(SETTINGS_PATH)  # keep any other sections
	config.set_value("video", "quality", new_level)
	config.save(SETTINGS_PATH)
	PostFx.set_blur_level(LEVELS[new_level]["blur"])
	PlaytestLog.write("graphics_quality %s" % NAMES[new_level].to_lower())
	show_level(new_level)


## Tells the player of a slow game, once per device, that Low exists. It
## changes nothing by itself.
func suggest_low() -> void:
	if level == Level.LOW:
		return
	var config: ConfigFile = ConfigFile.new()
	config.load(SETTINGS_PATH)  # keep any other sections
	if config.get_value("video", "low_suggested", false):
		return
	if not Announcements.toast("Running slowly? Pause and set Quality to Low", "", UiKit.COLOR_GOLD_LIGHT, SUGGESTION_SECONDS):
		return
	config.set_value("video", "low_suggested", true)
	config.save(SETTINGS_PATH)


## Shows a level now without saving it.
func show_level(new_level: int) -> void:
	level = new_level
	Stylize.set_prop_outlines(_now("prop_outlines"))
	_fit_lines()
	for node in get_tree().root.find_children("*", "Node3D", true, false):
		dress(node)
	for kind in ["WorldEnvironment", "GroundGlow"]:
		for node in get_tree().root.find_children("*", kind, true, false):
			dress(node)
	get_tree().call_group(&"post_fx", &"refresh_settings")


## The blur of a player who never picked one.
func default_blur() -> int:
	return _now("blur")


func _now(what: String) -> Variant:
	return LEVELS[level][what]


func _on_node_added(node: Node) -> void:
	# Later in the frame: whoever adds it is still setting it up.
	if node is DirectionalLight3D or node is WorldEnvironment or node.is_in_group(GRASS):
		dress.call_deferred(node)


## Gives `node` this level's look. What enters the tree as a sun, an
## environment or grass gets it by itself, and GroundGlow asks for it.
func dress(node: Node) -> void:
	if not is_instance_valid(node):
		return
	if node is DirectionalLight3D:
		var sun: DirectionalLight3D = node as DirectionalLight3D
		var reach: float = _now("shadow_reach")
		# Without shadows the sun still counts as casting them, over the metre
		# before the lens where nothing stands: Godot blends in a sun that
		# casts in a brighter way, and the day would go dark.
		sun.directional_shadow_max_distance = maxf(reach, 1.0)
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if reach > 0.0 \
			else DirectionalLight3D.SHADOW_ORTHOGONAL
	elif node is WorldEnvironment:
		(node as WorldEnvironment).environment.glow_enabled = _now("glow")
	elif node is GroundGlow:
		(node as GroundGlow).set_detail(_now("lamp_pixels"), _now("lamp_beat"))
	elif node.is_in_group(FAR_FOREST):
		for mesh in node.find_children("*", "GeometryInstance3D", true, false):
			(mesh as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _now("far_forest_casts") \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif node.is_in_group(GRASS):
		var tufts: MultiMesh = (node as MultiMeshInstance3D).multimesh
		tufts.visible_instance_count = roundi(tufts.instance_count * float(_now("grass")))


## Menus and text are drawn over it at the window's own size.
func _fit_lines() -> void:
	var root: Window = get_tree().root
	var most: int = _now("lines")
	root.scaling_3d_scale = 1.0 if most == 0 else minf(1.0, float(most) / maxi(root.size.y, 1))
