class_name PlantField
extends MultiMeshInstance3D

## PlantField
##
## All the plants of one kind on the map, drawn in one go (plant.gdshader).
## `spots` says where each stands. Those under a building are hidden while
## it stands (MakesWay). In the yard and the mob lanes a plant too tall for
## them is made smaller, so that it hides no mob.

const SHADER: Shader = preload("res://shaders/plant.gdshader")
## Every field, for whoever has to find the plants at a spot.
const GROUP: StringName = &"plant_fields"

var spots: Array[Transform3D] = []


func _init(kind: String, mesh: ArrayMesh, at: Array[Transform3D], colours: Array[Color], wind: float, gold: float) -> void:
	name = kind
	add_to_group(GROUP)
	var height: float = mesh.get_aabb().end.y
	for spot in at:
		var size: float = spot.basis.get_scale().y
		if size * height > WorldLayout.KNEE and WorldLayout.is_fought_on(Vector2(spot.origin.x, spot.origin.z)):
			spot.basis = spot.basis.scaled(Vector3.ONE * (WorldLayout.KNEE / (size * height)))
		spots.append(spot)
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


## Never seen, only its shadow: a simple shape under detailed plants that
## cast none themselves.
func cast_only() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	custom_aabb = AABB()  # its own: under the map it would cast nothing
