class_name PlantField
extends MultiMeshInstance3D

## PlantField
##
## All the plants of one kind on the map, drawn in one go (plant.gdshader).
## `spots` says where each stands. Those under a building are hidden while
## it stands (MakesWay).

const SHADER: Shader = preload("res://shaders/plant.gdshader")
## Every field, for whoever has to find the plants at a spot.
const GROUP: StringName = &"plant_fields"

var spots: Array[Transform3D] = []


func _init(kind: String, mesh: ArrayMesh, at: Array[Transform3D], colours: Array[Color], wind: float, gold: float) -> void:
	name = kind
	add_to_group(GROUP)
	spots = at
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = spots.size()
	for i in spots.size():
		multimesh.set_instance_transform(i, spots[i])
		multimesh.set_instance_color(i, colours[i])
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter("wind_strength", wind)
	paint.set_shader_parameter("gold_amount", gold)
	material_override = paint
	GroundGlow.light(self, paint)
	MakesWay.join(self, spots)
