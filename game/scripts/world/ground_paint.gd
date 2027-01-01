class_name GroundPaint
extends Node

## GroundPaint
##
## Paints a campsite's plan (CampsiteDefinition) into textures when its
## ground is first shown, so the ground shader only has to look them up
## instead of working the plan out for every pixel of every frame. One
## campsite's are kept at a time; another's take their place. Never saved
## or shipped: they always match the plan. The pictures stay on the graphics card in
## the viewports they were painted in, so this node lives on the root.

const PLAN_SHADER: Shader = preload("res://shaders/ground_plan.gdshader")
## The part of the plan each of the ground shader's textures holds.
const PARTS: PackedStringArray = ["plan_grass", "plan_leaves", "plan_dirt"]
## Metres from side to side: the ground's own size.
const EXTENT: float = 120.0
## 12 cm to a pixel: twice as fine looks the same and takes 48 MB, not 12.
const PIXELS: int = 1024

static var _painted: GroundPaint = null

var _campsite: CampsiteDefinition = null
var _textures: Array[ViewportTexture] = []


## Gives the ground's material the plan of `campsite`, painting it first if
## need be.
static func apply_to(material: ShaderMaterial, campsite: CampsiteDefinition) -> void:
	if is_instance_valid(_painted) and _painted._campsite != campsite:
		_painted.queue_free()
		_painted = null
	if not is_instance_valid(_painted):
		_painted = GroundPaint.new()
		_painted.name = "GroundPaint"
		_painted._campsite = campsite
		_painted._paint()
		# Later in the frame, but before it is drawn.
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_painted)
	material.set_shader_parameter("plan_extent", EXTENT)
	for i in PARTS.size():
		material.set_shader_parameter(PARTS[i], _painted._textures[i])


## Whether `material` has the paintings of `campsite`'s plan.
static func shows(material: ShaderMaterial, campsite: CampsiteDefinition) -> bool:
	return is_instance_valid(_painted) and _painted._campsite == campsite and range(PARTS.size()).all(func(i: int) -> bool:
		return _painted._textures[i] != null and material.get_shader_parameter(PARTS[i]) == _painted._textures[i])


func _paint() -> void:
	for part in PARTS.size():
		var plan: ShaderMaterial = ShaderMaterial.new()
		plan.shader = PLAN_SHADER
		plan.set_shader_parameter("part", part)
		plan.set_shader_parameter("extent", EXTENT)
		_campsite.apply_to_ground(plan)
		var viewport: SubViewport = SubViewport.new()
		viewport.size = Vector2i(PIXELS, PIXELS)
		viewport.disable_3d = true
		viewport.transparent_bg = true  # keeps the alpha
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		var canvas: ColorRect = ColorRect.new()
		canvas.size = viewport.size
		canvas.material = plan
		viewport.add_child(canvas)
		add_child(viewport)
		_textures.append(viewport.get_texture())
