extends NavigationRegion3D

## NavigationBaker
##
## Bakes the walkable area for right-click movement at runtime from the
## static colliders in the gameplay scene: the ground is walkable;
## resource nodes, buildings, the campfire and camp props are holes.
## A Gate is none: it is on a layer of its own.
## Re-bakes (debounced, on a thread) whenever a building is placed, moved
## or gone, so paths route around new fences and through where old ones were.

signal baked

const SOURCE_GROUP: StringName = &"nav_source"
const REBAKE_DELAY: float = 0.3

@export var half_extent: float = 21.0
## Off, a bake finishes in the frame it starts, so when its paths change
## does not depend on how busy the machine is (the balance sim).
@export var bake_on_thread: bool = true

var _pending: bool = false


func _ready() -> void:
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1 | 2 | 4  # ground, resources, buildings
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	mesh.geometry_source_group_name = SOURCE_GROUP
	mesh.agent_radius = 0.5
	mesh.agent_height = 1.25
	mesh.agent_max_climb = 0.25
	mesh.cell_size = 0.25
	mesh.cell_height = 0.25
	mesh.filter_baking_aabb = AABB(
		Vector3(-half_extent, -1.0, -half_extent), Vector3(half_extent * 2.0, 4.0, half_extent * 2.0)
	)
	navigation_mesh = mesh
	bake_finished.connect(func() -> void: baked.emit())
	BuildManager.building_placed.connect(_request_bake.unbind(1))
	BuildManager.building_removed.connect(_request_bake.unbind(1))
	BuildManager.building_moved.connect(_request_bake.unbind(1))
	# Bake once the whole scene (and its dressing) is in the tree.
	_request_bake.call_deferred()


func _request_bake() -> void:
	if not is_inside_tree():
		return  # the camp closes
	var scene: Node = get_tree().current_scene
	if scene != null and not scene.is_in_group(SOURCE_GROUP):
		scene.add_to_group(SOURCE_GROUP)
	if _pending:
		return
	_pending = true
	await get_tree().create_timer(REBAKE_DELAY, false).timeout
	_pending = false
	if is_inside_tree():
		if is_baking():
			await bake_finished
		bake_navigation_mesh(bake_on_thread)
