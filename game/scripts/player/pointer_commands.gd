class_name PointerCommands
extends Node

## PointerCommands
##
## LoL-style mouse control for the boy:
##   Right click ground    -> move there (green click marker)
##   Right/left click imp  -> attack it (walk into range, auto-attack)
##   Right/left click node -> walk over and gather
##   Right/left click fire -> walk over and open crafting
##   Right/left click a blueprint -> walk over and build it
##   Right click a building being upgraded -> walk over and work on it
##   Right click a Berry Planter with berries -> walk over and pick them
##   (then, or with the stash full, a damaged one is repaired)
##   Right click a damaged building -> walk over and repair it
##   Left click a finished building -> open its card (BuildingCard)
##   Right/left click a downed companion -> walk over and help them up
##   Right click a Crafting Table -> walk over and open crafting
##   Right click a Camp Bell -> walk over and ring it
## Also drives the hover feedback: a pulsing rim on the unit under the
## cursor, a context cursor (move / attack / gather / use / repair / look at), and the
## attack-range ring while an attack is targeted.
## Build mode owns the mouse while active (LMB place, RMB cancel).

const RIM_SHADER: Shader = preload("res://shaders/hover_rim.gdshader")
const PICK_MASK: int = 1 | 2 | 4 | 8 | 32
const MOB_PICK_RADIUS: float = 1.0
const RESCUE_PICK_RADIUS: float = 1.0
## How far beside a building that no ray hits a click still means it.
const FLAT_PICK_SLACK: float = 0.2

enum Hover { NONE, GROUND, MOB, RESOURCE, CAMPFIRE, REPAIR, RESCUE, BUILDING }

var _player: Node3D = null
var _hover_kind: int = Hover.NONE
var _hover_target: Node3D = null
var _hover_point: Vector3 = Vector3.ZERO
var _highlighted: Array[MeshInstance3D] = []
var _rim_materials: Dictionary = {}  # Hover -> ShaderMaterial
var _range_ring: MeshInstance3D = null
var _cursors: Dictionary = {}  # Hover -> Texture2D


func _ready() -> void:
	for kind in [Hover.MOB, Hover.RESOURCE, Hover.CAMPFIRE, Hover.REPAIR, Hover.RESCUE, Hover.BUILDING]:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = RIM_SHADER
		material.set_shader_parameter("rim_color", _hover_color(kind))
		_rim_materials[kind] = material
	_build_cursors()
	_apply_cursor(Hover.GROUND)
	tree_exiting.connect(func() -> void: Input.set_custom_mouse_cursor(null))


func _process(_delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player != null and _range_ring == null:
			_range_ring = _make_range_ring()
		return
	if get_tree().paused or not GameManager.is_playing() or BuildManager.is_in_build_mode() or Party.is_player_down():
		_set_hover(Hover.NONE, null)
		_apply_cursor(Hover.GROUND)
		_update_range_ring()
		return
	_pick_at(get_viewport().get_mouse_position())
	_update_range_ring()


func _unhandled_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index != MOUSE_BUTTON_RIGHT and button.button_index != MOUSE_BUTTON_LEFT:
		return
	if _player == null or get_tree().paused or not GameManager.is_playing() or Party.is_player_down():
		return
	if BuildManager.is_in_build_mode():
		return  # BuildManager handles place / cancel
	_pick_at(button.position)
	var is_right: bool = button.button_index == MOUSE_BUTTON_RIGHT
	var building: Building = _hover_target as Building
	if not is_right and building != null and building.is_built():
		BuildingCard.open_for(building)
		get_viewport().set_input_as_handled()
		return
	match _hover_kind:
		Hover.MOB:
			_player.command_attack(_hover_target)
			_spawn_marker(_hover_target.global_position, Color(1.0, 0.3, 0.25))
		Hover.RESOURCE:
			var planter: BerryPlanter = _hover_target as BerryPlanter
			_player.command_gather(planter.patch() if planter != null else _hover_target)
			_spawn_marker(_hover_target.global_position, Color(1.0, 0.85, 0.35))
		Hover.REPAIR:
			if _hover_target is Building and (_hover_target as Building).is_build_site():
				_player.command_build(_hover_target)
			else:
				_player.command_repair(_hover_target)
			_spawn_marker(_hover_target.global_position, Color(0.45, 1.0, 0.5))
		Hover.RESCUE:
			_player.command_rescue(_hover_target)
			_spawn_marker(_hover_target.global_position, _hover_color(Hover.RESCUE))
		Hover.CAMPFIRE:
			_player.command_campfire(_hover_target)
			_spawn_marker(_hover_target.global_position, Color(0.3, 0.95, 0.9))
		Hover.GROUND, Hover.BUILDING:
			if not is_right:
				return  # left click on plain ground does nothing (LoL)
			if building is CampBell:
				if _player.command_ring(building):
					_spawn_marker(building.global_position, _hover_color(Hover.CAMPFIRE))
				get_viewport().set_input_as_handled()
				return
			_player.command_move(_hover_point)
			_spawn_marker(_hover_point, Color(0.45, 1.0, 0.5))
		_:
			return
	get_viewport().set_input_as_handled()


# --- Picking -----------------------------------------------------------------

## What is under the screen point `mouse` (the cursor, or a click).
func _pick_at(mouse: Vector2) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		_set_hover(Hover.NONE, null)
		return
	var origin: Vector3 = camera.project_ray_origin(mouse)
	var direction: Vector3 = camera.project_ray_normal(mouse)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		origin, origin + direction * 300.0, PICK_MASK
	)
	var space: PhysicsDirectSpaceState3D = camera.get_world_3d().direct_space_state
	var hit: Dictionary = space.intersect_ray(query)
	# The ground under the cursor, for proximity picking.
	var ground: Vector3 = _ground_at(camera, mouse)
	_hover_point = ground

	var collider: Node = hit.get("collider") as Node
	if collider != null:
		if collider.is_in_group("mobs"):
			_set_hover(Hover.MOB, collider as Node3D)
			return
	# A downed companion, lying where the cursor meets the ground (heroes
	# are on no layer the ray hits).
	var fallen: Hero = Rescue.target_of(_player as Hero)
	if fallen != null and Ground.distance(fallen.global_position, ground) < RESCUE_PICK_RADIUS:
		_set_hover(Hover.RESCUE, fallen)
		return
	if collider != null:
		if collider is ResourceNode and (collider as ResourceNode).is_gatherable:
			_set_hover(Hover.RESOURCE, collider as Node3D)
			return
		if collider.is_in_group("base_core"):
			_set_hover(Hover.CAMPFIRE, collider as Node3D)
			return
		if collider is BerryPlanter and (collider as BerryPlanter).is_ripe_for_picking():
			_set_hover(Hover.RESOURCE, collider as Node3D)
			return
		if collider is Building and ((collider as Building).is_build_site() or Repair.needs_repair(collider)):
			_set_hover(Hover.REPAIR, collider as Node3D)
			return
		if collider is CraftingTable:
			# A second crafting station: same "walk over and craft" as the fire.
			_set_hover(Hover.CAMPFIRE, collider as Node3D)
			return
	# Forgiving picks: small units near the cursor's ground point.
	var mob: Node3D = _nearest_in_group("mobs", ground, MOB_PICK_RADIUS)
	if mob != null:
		_set_hover(Hover.MOB, mob)
		return
	var base: Node3D = get_tree().get_first_node_in_group("base_core") as Node3D
	if base != null and Ground.distance(base.global_position, ground) < 1.1:
		_set_hover(Hover.CAMPFIRE, base)
		return
	var building: Building = collider as Building if collider is Building else _flat_building_at(ground)
	if building != null:
		_set_hover(Hover.REPAIR if building.is_build_site() else Hover.BUILDING, building)
		return
	_set_hover(Hover.GROUND, null)


## A building that blocks nothing, so that no ray hits it (a Snap Trap),
## at `ground`, or null.
func _flat_building_at(ground: Vector3) -> Building:
	for node in get_tree().get_nodes_in_group(Building.BUILDINGS_GROUP):
		var building: Building = node as Building
		if building != null and building.collision_layer == 0 and building.is_standing() \
				and building.distance_to_footprint(ground) <= FLAT_PICK_SLACK:
			return building
	return null


## The spot on the ground (y = 0) under the mouse.
static func ground_under_mouse(viewport: Viewport) -> Vector3:
	var camera: Camera3D = viewport.get_camera_3d()
	return _ground_at(camera, viewport.get_mouse_position()) if camera != null else Vector3.ZERO


## The spot on the ground at `mouse` on the screen.
static func _ground_at(camera: Camera3D, mouse: Vector2) -> Vector3:
	var origin: Vector3 = camera.project_ray_origin(mouse)
	var direction: Vector3 = camera.project_ray_normal(mouse)
	if absf(direction.y) <= 0.001:
		return origin
	return origin + direction * (-origin.y / direction.y)


func _nearest_in_group(group: StringName, point: Vector3, radius: float) -> Node3D:
	var best: Node3D = null
	var best_d: float = radius
	for node in get_tree().get_nodes_in_group(group):
		var n3d: Node3D = node as Node3D
		if n3d == null:
			continue
		var d: float = Ground.distance(n3d.global_position, point)
		if d < best_d:
			best_d = d
			best = n3d
	return best


# --- Hover feedback --------------------------------------------------------

func _set_hover(kind: int, target: Node3D) -> void:
	if kind == _hover_kind and target == _hover_target:
		# Re-apply if a hit flash cleared the overlay.
		if not _highlighted.is_empty() and is_instance_valid(_highlighted[0]) \
				and _highlighted[0].material_overlay == null:
			_highlight(kind, target)
		return
	_clear_highlight()
	_hover_kind = kind
	_hover_target = target
	if target != null:
		_highlight(kind, target)
	_apply_cursor(kind)


func _highlight(kind: int, target: Node3D) -> void:
	_highlighted.clear()
	_collect_meshes(target, _highlighted)
	var material: ShaderMaterial = _rim_materials.get(kind)
	for mesh in _highlighted:
		mesh.material_overlay = material


func _clear_highlight() -> void:
	for mesh in _highlighted:
		if is_instance_valid(mesh):
			mesh.material_overlay = null
	_highlighted.clear()


func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	for child in node.get_children():
		if child is HealthBar3D:
			continue
		# Effect cards (flames, markers) are flagged "skip": an overlay
		# would fill their whole quad as a pale box.
		if child is MeshInstance3D and (child as MeshInstance3D).visible \
				and child.get_meta(&"stylized", "") != "skip":
			out.append(child)
		if child is Node3D and not (child as Node3D).visible:
			continue
		_collect_meshes(child, out)


func _hover_color(kind: int) -> Color:
	match kind:
		Hover.MOB:
			return Color(1.0, 0.25, 0.2)
		Hover.RESOURCE:
			return Color(1.0, 0.82, 0.3)
		Hover.CAMPFIRE:
			return Color(0.25, 0.95, 0.9)
		Hover.REPAIR:
			return Color(0.45, 1.0, 0.5)
		Hover.RESCUE:
			return Color(1.0, 0.65, 0.8)
		Hover.BUILDING:
			return Color(0.75, 0.85, 1.0)
	return Color.WHITE


# --- Range ring and click markers -------------------------------------------

func _make_range_ring() -> MeshInstance3D:
	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	var reach: float = _player_reach()
	ring.set_meta(&"reach", reach)
	torus.inner_radius = reach - 0.03
	torus.outer_radius = reach + 0.01
	torus.rings = 48
	ring.mesh = torus
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.45, 0.35, 0.45)
	material.no_depth_test = true
	ring.material_override = material
	ring.scale = Vector3(1, 0.05, 1)
	ring.position = Vector3(0, 0.05, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.set_meta(&"stylized", "skip")
	ring.visible = false
	_player.add_child(ring)
	return ring


func _update_range_ring() -> void:
	if _range_ring == null or _player == null:
		return
	var hero: Hero = _player as Hero
	var attacking: bool = hero != null and hero.is_attacking()
	_range_ring.visible = (attacking or _hover_kind == Hover.MOB) and not (hero != null and hero.is_down())
	# The reach can grow during a run (the Slingshot, Eagle Eye).
	var grow: float = _player_reach() / float(_range_ring.get_meta(&"reach", 1.0))
	_range_ring.scale = Vector3(grow, 0.05, grow)


## The player's attack reach now, perks included.
func _player_reach() -> float:
	return (_player as Hero).get_attack_range() if _player is Hero else 1.0


func _spawn_marker(position: Vector3, color: Color) -> void:
	var scene_root: Node = get_tree().current_scene
	var marker: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.48
	torus.outer_radius = 0.55
	torus.rings = 32
	marker.mesh = torus
	var material: StandardMaterial3D = marker_material(Color(color, color.a * 0.6))
	marker.material_override = material
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.set_meta(&"stylized", "skip")
	scene_root.add_child(marker)
	marker.global_position = Vector3(position.x, 0.06, position.z)
	marker.scale = Vector3(1.4, 0.05, 1.4)
	var tween: Tween = marker.create_tween()
	tween.set_parallel(true)
	tween.tween_property(marker, "scale", Vector3(0.3, 0.05, 0.3), 0.35).set_ease(Tween.EASE_IN)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.35).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(marker.queue_free)


## The glow of a click marker.
static func marker_material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = color
	material.no_depth_test = true
	return material


# --- Cursors -----------------------------------------------------------------

func _apply_cursor(kind: int) -> void:
	var texture: Texture2D = _cursors.get(kind, _cursors.get(Hover.GROUND))
	if texture != null and DisplayServer.get_name() != "headless":
		Input.set_custom_mouse_cursor(texture, Input.CURSOR_ARROW, Vector2(2, 2))


## Draws small arrow cursors in the hover colours (gold for move).
func _build_cursors() -> void:
	var fills: Dictionary = {
		Hover.GROUND: Color(0.95, 0.8, 0.45),
		Hover.MOB: Color(1.0, 0.3, 0.25),
		Hover.RESOURCE: Color(1.0, 0.9, 0.4),
		Hover.CAMPFIRE: Color(0.3, 0.95, 0.9),
		Hover.REPAIR: Color(0.5, 1.0, 0.55),
		Hover.RESCUE: Color(1.0, 0.7, 0.85),
		Hover.BUILDING: Color(0.8, 0.88, 1.0),
	}
	var arrow: PackedVector2Array = PackedVector2Array([
		Vector2(2, 2), Vector2(2, 24), Vector2(8, 18), Vector2(12, 28),
		Vector2(16, 26), Vector2(12, 17), Vector2(20, 17),
	])
	for kind in fills.keys():
		var image: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in range(32):
			for x in range(32):
				var p: Vector2 = Vector2(x + 0.5, y + 0.5)
				if Geometry2D.is_point_in_polygon(p, arrow):
					var edge: bool = false
					for offset in [Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
						if not Geometry2D.is_point_in_polygon(p + offset, arrow):
							edge = true
					var fill: Color = fills[kind]
					var shade: float = 1.0 - float(y) / 60.0
					image.set_pixel(x, y, Color(0.08, 0.05, 0.02) if edge else Color(fill.r * shade, fill.g * shade, fill.b * shade))
		_cursors[kind] = ImageTexture.create_from_image(image)
