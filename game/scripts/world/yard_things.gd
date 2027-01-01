class_name YardThings
extends MultiMeshInstance3D

## YardThings
##
## All the things of one kind in the yard (HollowWoodYard), drawn in one go
## (yard.gdshader). `spots` says where each lies. Those under a building
## are hidden while it stands (MakesWay).

const SHADER: Shader = preload("res://shaders/yard.gdshader")

## One material a texture, for every kind and every world.
static var _paints: Dictionary = {}

var spots: Array[Transform3D] = []


## `model` is the thing itself, painted (art/props/yard.py). What lies flat
## needs no shadow.
func _init(kind: String, model: MeshInstance3D, at: Array[Transform3D], shades: Array[Color], casts: bool) -> void:
	name = kind
	spots = at
	multimesh = PlantField.many(model.mesh, spots, shades)
	if not casts:
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint: ShaderMaterial = _paint((model.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture)
	material_override = paint
	GroundGlow.light(self, paint)
	MakesWay.join(self, spots)


static func _paint(texture: Texture2D) -> ShaderMaterial:
	if not _paints.has(texture):
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = SHADER
		paint.set_shader_parameter("albedo_texture", texture)
		Stylize.outline_prop(paint)
		_paints[texture] = paint
	return _paints[texture]
