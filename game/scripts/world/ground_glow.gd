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
## each frame (ground_glow.gdshader), which the ground and the plants look
## up (ground_glow.gdshaderinc) in place of the lamps themselves. Every
## lamp that enters the tree takes part by itself, and a pixel of ground
## costs the same however many there are. Sun and moon light it as usual.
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
## wall, and pixels: 20 cm to one.
const EXTENT: float = 52.0
const PIXELS: int = 256

static var _shared: GroundGlow = null

var _known: Array[OmniLight3D] = []
var _paint: ShaderMaterial = ShaderMaterial.new()
var _picture: SubViewport = SubViewport.new()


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
	return _shared._shining() if is_instance_valid(_shared) else ([] as Array[OmniLight3D])


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100  # after what moves and flickers
	_paint.shader = SHADER
	_paint.set_shader_parameter("extent", EXTENT)
	_picture.size = Vector2i(PIXELS, PIXELS)
	_picture.disable_3d = true
	_picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var canvas: ColorRect = ColorRect.new()
	canvas.size = _picture.size
	canvas.material = _paint
	_picture.add_child(canvas)
	add_child(_picture)


func _on_node_added(node: Node) -> void:
	var lamp: OmniLight3D = node as OmniLight3D
	if lamp != null and not _known.has(lamp):
		_known.append(lamp)


func _process(_delta: float) -> void:
	var places: Array[Vector4] = []
	var colours: Array[Vector4] = []
	for lamp in _shining():
		var at: Vector3 = lamp.global_position
		var colour: Color = lamp.light_color.srgb_to_linear() * lamp.light_energy
		places.append(Vector4(at.x, at.y, at.z, lamp.omni_range))
		colours.append(Vector4(colour.r, colour.g, colour.b, lamp.omni_attenuation))
	_paint.set_shader_parameter("lamp_count", places.size())
	if not places.is_empty():
		_paint.set_shader_parameter("lamp_places", places)
		_paint.set_shader_parameter("lamp_colours", colours)


func _shining() -> Array[OmniLight3D]:
	_known = _known.filter(func(lamp: Variant) -> bool: return is_instance_valid(lamp))
	var fires: Array[OmniLight3D] = []
	var others: Array[OmniLight3D] = []
	for lamp in _known:
		if not lamp.is_visible_in_tree() or lamp.light_energy <= 0.0:
			continue
		(fires if _is_campfire(lamp) else others).append(lamp)
	if fires.size() + others.size() > MOST_LAMPS:
		var centre: Vector3 = _looked_at()
		others.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool:
			return a.global_position.distance_squared_to(centre) < b.global_position.distance_squared_to(centre))
	fires.append_array(others)
	return fires.slice(0, MOST_LAMPS)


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
