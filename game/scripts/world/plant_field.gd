class_name PlantField
extends MultiMeshInstance3D

## PlantField
##
## All the plants of one kind on a campsite, drawn in one go (plant.gdshader).
## `spots` says where each stands. Those under a building are hidden while
## it stands (MakesWay). In the yard and the mob lanes a plant too tall for
## them is made smaller, so that it hides no mob.

const SHADER: Shader = preload("res://shaders/plant.gdshader")
## Every field, for whoever has to find the plants at a spot.
const GROUP: StringName = &"plant_fields"

var spots: Array[Transform3D] = []


func _init(campsite: CampsiteDefinition, kind: String, mesh: ArrayMesh, at: Array[Transform3D], colours: Array[Color], wind: float, gold: float) -> void:
	name = kind
	add_to_group(GROUP)
	var height: float = mesh.get_aabb().end.y
	for spot in at:
		var size: float = spot.basis.get_scale().y
		if size * height > CampsiteDefinition.KNEE and campsite.is_fought_on(Vector2(spot.origin.x, spot.origin.z)):
			spot.basis = spot.basis.scaled(Vector3.ONE * (CampsiteDefinition.KNEE / (size * height)))
		spots.append(spot)
	multimesh = many(mesh, spots, colours)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter("wind_strength", wind)
	paint.set_shader_parameter("gold_amount", gold)
	material_override = paint
	GroundGlow.light(self, paint)
	MakesWay.join(self, spots)


## `mesh` once at each of `at`, each in its own colour.
static func many(mesh: Mesh, at: Array[Transform3D], colours: Array[Color]) -> MultiMesh:
	var all: MultiMesh = MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.use_colors = true
	all.mesh = mesh
	all.instance_count = at.size()
	for i in at.size():
		all.set_instance_transform(i, at[i])
		all.set_instance_color(i, colours[i])
	return all


## A plant at `p`, `size` times as big as its mesh and turned by `turn`.
static func standing(p: Vector2, size: float, turn: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(p.x, 0.0, p.y))


## Never seen, only its shadow: a simple shape under detailed plants that
## cast none themselves.
func cast_only() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	custom_aabb = AABB()  # its own: under the map it would cast nothing
