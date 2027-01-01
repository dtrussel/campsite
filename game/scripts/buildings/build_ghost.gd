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
## Asked every frame by every ghost of a row, so made once.
var _query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()


func _init(definition: BuildingDefinition) -> void:
	name = NODE_NAME
	_definition = definition
	var box: BoxShape3D = BoxShape3D.new()
	box.size = definition.footprint_size - Vector3(FenceSnap.TOUCH, 0.0, FenceSnap.TOUCH)
	_query.shape = box
	_query.collision_mask = BLOCKING_LAYERS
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
	_query.transform = global_transform * Transform3D(Basis(), Vector3(0, _definition.footprint_size.y * 0.5, 0))
	var out: Array[Node] = []
	for hit in get_world_3d().direct_space_state.intersect_shape(_query):
		var body: Node = hit["collider"] as Node
		var is_except: bool = except != null and (body == except or except.is_ancestor_of(body))
		if body != null and not is_except and not body.is_in_group(BuildManager.GROUND_GROUP) and not _only_touches(body as Building):
			out.append(body)
	_add_flat_buildings(out, except)
	return out


## Whether `building` is of the ghost's own snap family and beside it.
func _only_touches(building: Building) -> bool:
	if building == null or _definition.snap_family == &"" or building.definition.snap_family != _definition.snap_family:
		return false
	return not FenceSnap.overlap(FenceSnap.Piece.new(global_transform, _definition.footprint_size),
		FenceSnap.Piece.new(building.global_transform, building.footprint_size()))


## Buildings that block nothing (traps), which no physics query meets.
func _add_flat_buildings(out: Array[Node], except: Building) -> void:
	for node in get_tree().get_nodes_in_group(Building.BUILDINGS_GROUP):
		var building: Building = node as Building
		if building == except or building.collision_layer != 0 or not building.is_standing():
			continue
		if not Geometry2D.intersect_polygons(FenceSnap.outline(global_transform, _definition.footprint_size),
				FenceSnap.outline(building.global_transform, building.footprint_size())).is_empty():
			out.append(building)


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
