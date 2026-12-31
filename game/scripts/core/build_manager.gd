extends Node

## BuildManager
##
## Autoload that owns build-mode state and the active placement ghost.
## On enter_build_mode it instantiates the building's scene as a ghost,
## disables its physics, swaps its meshes to a translucent material, and
## attaches an Area3D footprint that drives overlap-based validity.
## On confirm_build it spends the resources via ResourceManager and
## spawns the real building. Stays in build mode after a placement so
## the player can drop several buildings in a row.
##
## A placed building is a *blueprint* (see
## Building) that the hero walks over to and hammers up; XP comes when
## it is finished (`building_completed`). Clicking an unstarted
## blueprint in build mode takes it back with a full refund.

signal build_mode_entered(definition: BuildingDefinition)
signal build_mode_exited
## The player chose `definition` on the bar, but it is not on offer yet.
signal choice_refused(definition: BuildingDefinition, reason: String)
signal building_placed(building: Node)
signal building_completed(building: Node)
signal blueprint_removed(building: Node)
## A building or blueprint is gone, for whatever reason.
signal building_removed(building: Node)
signal placement_validity_changed(is_valid: bool)

const BUILDINGS_DIR: String = "res://resources/buildings/"
const GHOST_NODE_NAME: StringName = &"_BuildGhost"
const FOOTPRINT_NODE_NAME: StringName = &"_GhostFootprint"
const GROUND_GROUP: StringName = &"ground"
## How many buildings have a number key.
const NUMBER_KEYS: int = 10
const BUILD_XP_REWARD: int = 5
const WOOD_ID: StringName = &"wood"
const BUILDERS_KNACK: StringName = &"builders_knack"

var _definitions: Array[BuildingDefinition] = []
var _by_id: Dictionary = {}                  # StringName -> BuildingDefinition

var _active_definition: BuildingDefinition = null
var _ghost: Node3D = null
var _ghost_meshes: Array[MeshInstance3D] = []
var _ghost_footprint: Area3D = null
var _is_valid: bool = false
var _has_ground_hit: bool = false
var _ghost_yaw_degrees: float = 0.0  # kept between placements
## The party's Builder's Knack discount in Wood, or -1 when it must be
## worked out again. The HUD asks cost_of() for every building each
## frame, so it is cached; PerkManager.perks_changed (a card taken,
## perks restored, a reset, a hero leaving) clears it.
var _wood_off: int = -1

var _valid_material: StandardMaterial3D
var _invalid_material: StandardMaterial3D


func _ready() -> void:
	_valid_material = make_ghost_material(Color(0.3, 1.0, 0.4, 0.55))
	_invalid_material = make_ghost_material(Color(1.0, 0.3, 0.3, 0.55))
	_load_definitions()
	# PerkManager is the next autoload but one: connect once it is ready.
	_connect_perks.call_deferred()


func _connect_perks() -> void:
	if not PerkManager.perks_changed.is_connected(clear_cost_cache):
		PerkManager.perks_changed.connect(clear_cost_cache)


## Forgets the cached Wood discount (cost_of works it out again).
func clear_cost_cache() -> void:
	_wood_off = -1


## What `definition` costs now: its `cost`, less the party's perks. The
## Builder's Knack perk takes its `value` in Wood
## off, never below 0; an item that drops to 0 is left out. Spending,
## refunds, can-afford checks and the build bar all go through it.
func cost_of(definition: BuildingDefinition) -> Dictionary:
	if definition == null:
		return {}
	var cost: Dictionary = definition.cost.duplicate()
	var wood_off: int = _wood_discount()
	if wood_off > 0:
		for key in cost.keys():
			if StringName(key) == WOOD_ID:
				var left: int = maxi(0, int(cost[key]) - wood_off)
				if left > 0:
					cost[key] = left
				else:
					cost.erase(key)
	return cost


func _wood_discount() -> int:
	if _wood_off < 0:
		_wood_off = _party_wood_discount()
	return _wood_off


func _party_wood_discount() -> int:
	var party: Array[Node] = get_tree().get_nodes_in_group("player")
	party.append_array(get_tree().get_nodes_in_group("companions"))
	for member in party:
		if PerkManager.has_flag(member, BUILDERS_KNACK):
			var perk: PerkDefinition = PerkManager.get_definition(BUILDERS_KNACK)
			return roundi(perk.value) if perk != null else 0
	return 0


## The buildings on the build bar, in its order. BuildOffer says which of
## them can be built yet.
func get_known_definitions() -> Array[BuildingDefinition]:
	return _definitions


func get_definition(id: StringName) -> BuildingDefinition:
	return _by_id.get(id, null) as BuildingDefinition


func get_active_definition() -> BuildingDefinition:
	return _active_definition


## Whether the chosen building can go where the ghost stands now.
func can_place_here() -> bool:
	return _is_valid


func is_in_build_mode() -> bool:
	return _ghost != null


func enter_build_mode(definition: BuildingDefinition) -> bool:
	if definition == null or not BuildOffer.is_on(definition) or definition.get_scene() == null:
		return false
	if is_in_build_mode():
		_destroy_ghost()
	_active_definition = definition
	if not _spawn_ghost(definition):
		_active_definition = null
		return false
	build_mode_entered.emit(definition)
	_update_validity(false, true)  # force initial emit
	return true


func exit_build_mode() -> void:
	if not is_in_build_mode() and _active_definition == null:
		return
	_destroy_ghost()
	_active_definition = null
	build_mode_exited.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not GameManager.is_playing() or Party.is_player_down():
		return
	if event.is_action_pressed("toggle_build_mode"):
		if is_in_build_mode():
			exit_build_mode()
		else:
			for definition in _definitions:
				if enter_build_mode(definition):
					break
		return

	if not is_in_build_mode():
		return

	if event.is_action_pressed("rotate_building"):
		_ghost_yaw_degrees = fmod(_ghost_yaw_degrees + 90.0, 360.0)
		get_viewport().set_input_as_handled()
	elif _selected_number(event) > 0:
		_select_index(_selected_number(event) - 1)
	elif event.is_action_pressed("confirm_build"):
		_try_confirm()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("cancel_build") or event.is_action_pressed("pause"):
		exit_build_mode()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not is_in_build_mode():
		return
	_update_ghost_transform()
	_update_validity(_compute_validity(), false)


## Which building the number key pressed stands for, counted along the build
## bar: 1-9, then 10 for the 0 key. 0 when it is none of them.
func _selected_number(event: InputEvent) -> int:
	for n in range(1, NUMBER_KEYS + 1):
		if event.is_action_pressed("select_building_%d" % n):
			return n
	return 0


func _select_index(idx: int) -> void:
	if idx >= 0 and idx < _definitions.size():
		choose(_definitions[idx])


## The number key of the building at `idx` along the build bar: "1" to
## "9", then "0"; blank for the rest, which are by click only.
static func number_key(idx: int) -> String:
	return str((idx + 1) % 10) if idx < NUMBER_KEYS else ""


## The player picks `definition` in build mode, by its picture on the
## build bar or its number key. One not on offer yet leaves the choice as
## it was.
func choose(definition: BuildingDefinition) -> void:
	if not is_in_build_mode() or definition == _active_definition:
		return
	if BuildOffer.is_on(definition):
		enter_build_mode(definition)
	else:
		choice_refused.emit(definition, BuildOffer.reason_off(definition))


func _try_confirm() -> void:
	var unstarted: Building = _blueprint_under_ghost()
	if unstarted != null:
		remove_blueprint(unstarted)
		_update_validity(_compute_validity(), true)
		return
	if not _is_valid:
		return
	if _active_definition == null or _active_definition.get_scene() == null:
		return
	var cost: Dictionary = cost_of(_active_definition)
	if get_tree().current_scene == null or not ResourceManager.spend_costs(cost):
		return
	# It refunds what was paid, even if the perks change before it is
	# taken back (the save keeps it too).
	place_blueprint(_active_definition, _ghost.global_transform if _ghost != null else Transform3D.IDENTITY, cost)
	# Force a validity re-eval so the ghost flips to red if the cost can
	# no longer be afforded after spending.
	_update_validity(_compute_validity(), true)


## Puts down a paid-for blueprint of `definition` at `where`. `paid` is
## the cost Dictionary paid for it, refunded if it is taken back; null
## refunds cost_of at that time.
func place_blueprint(definition: BuildingDefinition, where: Transform3D, paid: Variant = null) -> Building:
	var building: Building = definition.get_scene().instantiate() as Building
	building.start_as_blueprint(0.0, paid)
	get_tree().current_scene.add_child(building)
	building.global_transform = where
	building_placed.emit(building)
	AudioManager.play_sfx(&"stone_place", building.global_position)
	Fx.burst(&"dust", building.global_position)
	return building


## Takes back a blueprint nobody has started on, refunding its cost.
func remove_blueprint(building: Building) -> bool:
	if building == null or not building.is_blueprint() or building.build_progress > 0.0:
		return false
	if building.definition != null:
		var paid: Dictionary = building.paid_cost() if building.has_paid_cost() else cost_of(building.definition)
		for id in paid.keys():
			ResourceManager.add(StringName(id), int(paid[id]))
	Fx.burst(&"dust", building.global_position)
	AudioManager.play_sfx(&"ui_click")
	building.remove_from_group(Building.BLUEPRINT_GROUP)
	blueprint_removed.emit(building)
	building.queue_free()
	return true


## The oldest blueprint still waiting (the hero's next job).
func next_blueprint() -> Building:
	for node in get_tree().get_nodes_in_group(Building.BLUEPRINT_GROUP):
		var building: Building = node as Building
		if building != null and is_instance_valid(building) and building.current_hp > 0 and not building.is_queued_for_deletion():
			return building
	return null


## Called by Building.complete_construction(): the builder (or the
## player) gets the build XP.
func on_construction_finished(building: Building, builder: Node) -> void:
	var earner: Node = builder
	if earner == null:
		var players: Array = get_tree().get_nodes_in_group("player")
		earner = players[0] if not players.is_empty() else null
	if earner != null:
		ProgressionManager.award_xp(earner, BUILD_XP_REWARD, &"build")
	building_completed.emit(building)


func _blueprint_under_ghost() -> Building:
	if _ghost_footprint == null or not _has_ground_hit:
		return null
	for body in _ghost_footprint.get_overlapping_bodies():
		var building: Building = body as Building
		if building != null and is_instance_valid(building) and building.is_blueprint() and building.build_progress <= 0.0:
			return building
	return null


func _spawn_ghost(definition: BuildingDefinition) -> bool:
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		return false
	var instance: Node = definition.get_scene().instantiate()
	var ghost: Node3D = instance as Node3D
	if ghost == null:
		instance.queue_free()
		return false
	ghost.name = GHOST_NODE_NAME
	ghost.set_meta(&"build_ghost", true)

	# Disable physics on the root so the ghost neither blocks nor is hit.
	var sb: StaticBody3D = ghost as StaticBody3D
	if sb != null:
		sb.collision_layer = 0
		sb.collision_mask = 0

	# Cache the mesh instances so we can flip materials cheaply.
	_ghost_meshes.clear()
	_collect_meshes(ghost, _ghost_meshes)
	for mesh in _ghost_meshes:
		mesh.material_override = _invalid_material

	# Add the footprint area for overlap detection.
	_ghost_footprint = Area3D.new()
	_ghost_footprint.name = FOOTPRINT_NODE_NAME
	_ghost_footprint.collision_layer = 0
	_ghost_footprint.collision_mask = 30  # resources, buildings, mobs, characters
	_ghost_footprint.monitoring = true
	# Left monitorable: Godot takes an area that is not for a static one,
	# which never meets the static bodies here (buildings, trees, the fire).
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = definition.footprint_size
	shape.shape = box
	# Lift the footprint up so it sits on the ground rather than half-buried.
	shape.transform = Transform3D(Basis(), Vector3(0, definition.footprint_size.y * 0.5, 0))
	_ghost_footprint.add_child(shape)
	ghost.add_child(_ghost_footprint)

	scene_root.add_child(ghost)
	_ghost = ghost
	return true


func _destroy_ghost() -> void:
	if _ghost != null and is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null
	_ghost_footprint = null
	_ghost_meshes.clear()
	_has_ground_hit = false
	_is_valid = false


func _update_ghost_transform() -> void:
	if _ghost == null:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		_ghost.visible = false
		_has_ground_hit = false
		return
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var origin: Vector3 = camera.project_ray_origin(mouse_pos)
	var direction: Vector3 = camera.project_ray_normal(mouse_pos)
	var space: PhysicsDirectSpaceState3D = _ghost.get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		origin, origin + direction * 200.0
	)
	query.collision_mask = 1  # ground layer only
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty() or not (hit.collider is Node):
		_ghost.visible = false
		_has_ground_hit = false
		return
	var collider: Node = hit.collider
	if not collider.is_in_group(GROUND_GROUP):
		# The raycast hit something on layer 1 that isn't the ground
		# (e.g. the player). Treat as no ground hit so the ghost hides.
		_ghost.visible = false
		_has_ground_hit = false
		return
	_ghost.visible = true
	_ghost.global_position = hit.position
	_ghost.rotation_degrees.y = _ghost_yaw_degrees
	_has_ground_hit = true


func _compute_validity() -> bool:
	if not _has_ground_hit:
		return false
	if _active_definition == null:
		return false
	if not ResourceManager.can_afford(cost_of(_active_definition)):
		return false
	if _ghost_footprint == null:
		return false
	# Force the physics server to update overlap state for the freshly
	# moved area before we query it.
	for body in _ghost_footprint.get_overlapping_bodies():
		if body == null or not is_instance_valid(body):
			continue
		if body.is_in_group(GROUND_GROUP):
			continue
		return false
	return true


func _update_validity(is_valid: bool, force: bool) -> void:
	if not force and is_valid == _is_valid:
		return
	_is_valid = is_valid
	var material: StandardMaterial3D = _valid_material if is_valid else _invalid_material
	for mesh in _ghost_meshes:
		if mesh != null and is_instance_valid(mesh):
			mesh.material_override = material
	placement_validity_changed.emit(is_valid)


func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	for child in node.get_children():
		# Range rings (Glow Lantern) keep their own faint look as a preview.
		if child is MeshInstance3D and not child.has_meta(&"build_ghost_keep"):
			out.append(child)
		if child.get_child_count() > 0:
			_collect_meshes(child, out)


## The see-through look of the build-mode ghost.
static func make_ghost_material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _load_definitions() -> void:
	_definitions.clear()
	_by_id.clear()
	for loaded in DefinitionLoader.load_all(BUILDINGS_DIR):
		var def: BuildingDefinition = loaded as BuildingDefinition
		if def == null:
			push_warning("BuildManager: %s is not a BuildingDefinition" % loaded.resource_path)
		elif def.id == &"":
			push_warning("BuildManager: %s has empty id; skipping" % loaded.resource_path)
		elif def.get_scene() == null:
			push_warning("BuildManager: %s has no scene; skipping" % loaded.resource_path)
		else:
			_definitions.append(def)
			_by_id[def.id] = def
	_definitions.sort_custom(_compare_definitions)


func _compare_definitions(a: BuildingDefinition, b: BuildingDefinition) -> bool:
	if a.sort_order != b.sort_order:
		return a.sort_order < b.sort_order
	return a.display_name < b.display_name
