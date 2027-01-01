class_name Lake
extends Node3D

## Lake
##
## The lake on a campsite's north side: its water, drawn as the pond's is,
## from CampsiteDefinition.lake_edge() to the end of the ground, and what
## keeps everyone out of it. The water is no floor for anyone: its collider
## is on the buildings' layer, so characters stop at it, paths go round it
## (NavigationBaker) and nothing can be built on it (BuildGhost).

const WATER_SHADER: Shader = preload("res://shaders/pond_water.gdshader")
## Metres from the campfire to the end of the water, which is the ground's,
## and to where its collider ends, past where anyone can walk.
const REACH: float = 60.0
const WALKED: float = 26.0
## Metres out from the waterline, and the shader's measure of the shore
## there: 1 on it, 0 where the water is deep. It laps a little over the land.
const ROWS: Array = [[-0.25, 1.0], [1.1, 0.6], [3.2, 0.2], [7.0, 0.0]]
const STEP: float = 1.0
## Higher than NavigationBaker looks, or the top would be one more floor.
const TALL: float = 4.0

var _campsite: CampsiteDefinition


func _init(campsite: CampsiteDefinition) -> void:
	_campsite = campsite
	name = "Lake"
	position = Vector3(0.0, 0.0, campsite.lake_line)
	var water: MeshInstance3D = MeshInstance3D.new()
	water.name = "Water"
	water.mesh = _surface()
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = WATER_SHADER
	water.material_override = material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position.y = 0.03
	add_child(water)
	add_child(_shore_wall())


## Bands along the shore, each row of them further out.
func _surface() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns: int = int(2.0 * REACH / STEP)
	for i in columns + 1:
		var x: float = -REACH + i * STEP
		for row: Array in ROWS:
			_corner(st, x, _edge(x) - float(row[0]), row[1])
		_corner(st, x, -REACH - _campsite.lake_line, 0.0)
	var across: int = ROWS.size() + 1
	for i in columns:
		for k in across - 1:
			var near: int = i * across + k
			for index: int in [near, near + 1, near + across, near + across, near + 1, near + across + 1]:
				st.add_index(index)
	return st.commit()


func _corner(st: SurfaceTool, x: float, z: float, shore: float) -> void:
	st.set_uv(Vector2(shore, 0.0))
	st.set_normal(Vector3.UP)
	st.add_vertex(Vector3(x, 0.0, z))


## The waterline at `x`, from this node.
func _edge(x: float) -> float:
	return _campsite.lake_edge(x) - _campsite.lake_line


func _shore_wall() -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "ShoreWall"
	body.collision_layer = 4
	body.collision_mask = 0
	var x: float = -WALKED
	while x < WALKED:
		var corners: PackedVector3Array = PackedVector3Array()
		for at: Vector2 in [Vector2(x, _edge(x)), Vector2(x + STEP, _edge(x + STEP)), Vector2(x + STEP, -WALKED - _campsite.lake_line),
				Vector2(x, -WALKED - _campsite.lake_line)]:
			corners.append(Vector3(at.x, 0.0, at.y))
			corners.append(Vector3(at.x, TALL, at.y))
		var stretch: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
		stretch.points = corners
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = stretch
		body.add_child(shape)
		x += STEP
	return body
