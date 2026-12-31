class_name GroundGlow
extends Node

## GroundGlow
##
## How lamps and fires light the ground and what grows on it. Godot's
## Compatibility renderer lights one object with at most eight lamps and
## drops the rest in no set order. The ground and the grass are one object
## each for the whole map, in reach of every lamp there is, so any lantern
## more could put the campfire out on them.
##
## So this paints their light, seen from above, into one small texture
## whenever a lamp has changed (ground_glow.gdshader), which the ground and the plants look
## up (ground_glow.gdshaderinc) in place of the lamps themselves. Every
## lamp that enters the tree takes part by itself, and a pixel of ground
## costs the same however many there are. Sun and moon light it as usual.
## The graphics quality sets how fine the picture is and how often it may
## be painted (set_detail).
##
## For a new kind of plant: include painted_world_light.gdshaderinc and
## ground_glow.gdshaderinc in its shader, and call light() on its node.

const SHADER: Shader = preload("res://shaders/ground_glow.gdshader")
## Godot looks for an object's lamps by its bounds, so these, far under the
## map, spare it the work (a light's cull mask does nothing in this
## renderer). So wide that a camera on the ground still finds them.
const OUT_OF_REACH: AABB = AABB(Vector3(-200.0, -60.0, -200.0), Vector3(400.0, 46.0, 400.0))
## As many as ground_glow.gdshader has room for. Over it the campfire
## stays, then those nearest to what the camera looks at.
const MOST_LAMPS: int = 32
## Metres from side to side round the campfire, a little past the forest
## wall.
const EXTENT: float = 52.0

static var _shared: GroundGlow = null

## Every lamp in the tree, the campfire's first.
var _known: Array[OmniLight3D] = []
## Those that shine now, and what the shader is told of them. Kept from
## frame to frame: this runs in each.
var _shown: Array[OmniLight3D] = []
var _places: Array[Vector4] = []
var _colours: Array[Vector4] = []
var _count: int = 0
var _is_stale: bool = true
## It is painted at most once in so many frames.
var _beat: int = 1
var _frame: int = 0
var _paintings: int = 0
var _paint: ShaderMaterial = ShaderMaterial.new()
var _picture: SubViewport = SubViewport.new()
var _canvas: ColorRect = ColorRect.new()


## Has `node` (the ground, a MultiMesh of plants), drawn with `material`,
## lit from here. Set its shadow first: what casts one keeps its bounds.
static func light(node: GeometryInstance3D, material: ShaderMaterial) -> void:
	if not is_instance_valid(_shared):
		_shared = GroundGlow.new()
		_shared.name = "GroundGlow"
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		tree.node_added.connect(_shared._on_node_added)
		for lamp in tree.root.find_children("*", "OmniLight3D", true, false):
			_shared._on_node_added(lamp)
		# Later in the frame, but before it is drawn.
		tree.root.add_child.call_deferred(_shared)
	if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		node.custom_aabb = OUT_OF_REACH
	material.set_shader_parameter("ground_glow", _shared._picture.get_texture())
	material.set_shader_parameter("ground_glow_extent", EXTENT)


## The lamps that light the ground now, the campfire first.
static func lamps() -> Array[OmniLight3D]:
	if not is_instance_valid(_shared):
		return []
	_shared._find_shining()
	return _shared._shown.duplicate()


## How often the light has been painted so far.
static func paintings() -> int:
	return _shared._paintings if is_instance_valid(_shared) else 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100  # after what moves and flickers
	_places.resize(MOST_LAMPS)
	_colours.resize(MOST_LAMPS)
	_paint.shader = SHADER
	_paint.set_shader_parameter("extent", EXTENT)
	_picture.disable_3d = true
	_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_canvas.material = _paint
	_picture.add_child(_canvas)
	add_child(_picture)
	GraphicsQuality.dress(self)


## `pixels` from side to side, painted at most every `beat` frames.
func set_detail(pixels: int, beat: int) -> void:
	_beat = beat
	if _picture.size.x != pixels:
		_picture.size = Vector2i(pixels, pixels)
		_canvas.size = _picture.size
		_is_stale = true


func _on_node_added(node: Node) -> void:
	var lamp: OmniLight3D = node as OmniLight3D
	if lamp == null or _known.has(lamp):
		return
	if _is_campfire(lamp):
		_known.push_front(lamp)
	else:
		_known.append(lamp)


func _process(_delta: float) -> void:
	_frame += 1
	if _frame % _beat != 0 and not _is_stale:
		return
	_find_shining()
	if _shown.size() != _count:
		_count = _shown.size()
		_is_stale = true
	for i in _count:
		var lamp: OmniLight3D = _shown[i]
		var at: Vector3 = lamp.global_position
		var colour: Color = lamp.light_color.srgb_to_linear() * lamp.light_energy
		var place: Vector4 = Vector4(at.x, at.y, at.z, lamp.omni_range)
		var light_now: Vector4 = Vector4(colour.r, colour.g, colour.b, lamp.omni_attenuation)
		if place != _places[i] or light_now != _colours[i]:
			_places[i] = place
			_colours[i] = light_now
			_is_stale = true
	if not _is_stale:
		return
	_is_stale = false
	_paintings += 1
	_paint.set_shader_parameter("lamp_count", _count)
	_paint.set_shader_parameter("lamp_places", _places)
	_paint.set_shader_parameter("lamp_colours", _colours)
	_picture.render_target_update_mode = SubViewport.UPDATE_ONCE


func _find_shining() -> void:
	_shown.clear()
	for i in range(_known.size() - 1, -1, -1):
		if not is_instance_valid(_known[i]):
			_known.remove_at(i)
	for lamp in _known:
		if lamp.is_visible_in_tree() and lamp.light_energy > 0.0:
			_shown.append(lamp)
	if _shown.size() > MOST_LAMPS:
		_keep_nearest()


## Drops the lamps there is no room for: never the campfire.
func _keep_nearest() -> void:
	var centre: Vector3 = _looked_at()
	var distance: Callable = func(lamp: OmniLight3D) -> float:
		return -1.0 if _is_campfire(lamp) else lamp.global_position.distance_squared_to(centre)
	_shown.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool: return distance.call(a) < distance.call(b))
	_shown.resize(MOST_LAMPS)


func _is_campfire(lamp: Node) -> bool:
	var above: Node = lamp.get_parent()
	while above != null and not above is BaseCore:
		above = above.get_parent()
	return above != null


## The spot of ground in the middle of the picture.
func _looked_at() -> Vector3:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return Vector3.ZERO
	var ahead: Vector3 = -camera.global_basis.z
	return camera.global_position + ahead * (camera.global_position.y / maxf(-ahead.y, 0.1))
