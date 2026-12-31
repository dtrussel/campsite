class_name BuildGhost
extends Node3D

## BuildGhost
##
## The see-through building of build mode: green where it can go, red
## where it cannot. It blocks nothing, and knows what is in its way.

const NODE_NAME: StringName = &"_BuildGhost"
## Resources, buildings, mobs, characters and gates.
const BLOCKING_LAYERS: int = 62
const VALID_COLOR: Color = Color(0.3, 1.0, 0.4, 0.55)
const INVALID_COLOR: Color = Color(1.0, 0.3, 0.3, 0.55)

static var _valid_material: StandardMaterial3D = null
static var _invalid_material: StandardMaterial3D = null

## Whether it shows as one that can go there.
var is_shown_valid: bool = false
var _definition: BuildingDefinition
var _meshes: Array[MeshInstance3D] = []


func _init(definition: BuildingDefinition) -> void:
	name = NODE_NAME
	_definition = definition
	if _valid_material == null:
		_valid_material = make_material(VALID_COLOR)
		_invalid_material = make_material(INVALID_COLOR)
	var look: Node = definition.get_scene().instantiate()
	look.set_meta(&"build_ghost", true)
	var body: CollisionObject3D = look as CollisionObject3D
	if body != null:
		body.collision_layer = 0
		body.collision_mask = 0
	_collect_meshes(look)
	add_child(look)
	show_valid(false)


func show_valid(is_valid: bool) -> void:
	is_shown_valid = is_valid
	for mesh in _meshes:
		mesh.material_override = _valid_material if is_valid else _invalid_material


## What stands where the ghost is, less `except` (a building being
## moved). Touching it is not being in the way.
func blockers(except: Building = null) -> Array[Node]:
	var size: Vector3 = _definition.footprint_size
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(size.x - FenceSnap.TOUCH, size.y, size.z - FenceSnap.TOUCH)
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = global_transform * Transform3D(Basis(), Vector3(0, size.y * 0.5, 0))
	query.collision_mask = BLOCKING_LAYERS
	var out: Array[Node] = []
	for hit in get_world_3d().direct_space_state.intersect_shape(query):
		var body: Node = hit["collider"] as Node
		var is_except: bool = except != null and (body == except or except.is_ancestor_of(body))
		if body != null and not is_except and not body.is_in_group(BuildManager.GROUND_GROUP):
			out.append(body)
	out.append_array(_flat_buildings_under(except))
	return out


## Buildings that block nothing (traps), which no physics query meets.
func _flat_buildings_under(except: Building) -> Array[Building]:
	var out: Array[Building] = []
	var ground: PackedVector2Array = _corners(global_transform, _definition.footprint_size)
	for node in get_tree().get_nodes_in_group(Building.BUILDINGS_GROUP):
		var building: Building = node as Building
		if building != except and building.collision_layer == 0 and building.is_standing() and not Geometry2D.intersect_polygons(
				ground, _corners(building.global_transform, building.footprint_size())).is_empty():
			out.append(building)
	return out


## The ground a footprint of `size` covers at `where`, as blockers() sees it.
static func _corners(where: Transform3D, size: Vector3) -> PackedVector2Array:
	var half: Vector2 = Vector2(size.x - FenceSnap.TOUCH, size.z - FenceSnap.TOUCH) * 0.5
	var out: PackedVector2Array = []
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var at: Vector3 = where * Vector3(corner.x * half.x, 0.0, corner.y * half.y)
		out.append(Vector2(at.x, at.z))
	return out


## The see-through look of the ghost.
static func make_material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _collect_meshes(node: Node) -> void:
	for child in node.get_children():
		# Range rings (Glow Lantern) keep their own faint look as a preview.
		if child is MeshInstance3D and not child.has_meta(&"build_ghost_keep"):
			_meshes.append(child)
		_collect_meshes(child)
