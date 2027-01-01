class_name SiteLook
extends RefCounted

## SiteLook
##
## How a building under construction looks: a see-through blue ghost of the
## finished shape, the solid part rising inside it up to a glowing build
## line, a staked-out site with a pile of materials that shrinks, and a
## progress bar. Used by a blueprint, whose shape is its own model, and by
## an upgrade, whose shape stands over the old building.

const GHOST_SHADER: Shader = preload("res://shaders/blueprint_ghost.gdshader")
const BUILD_SHADER: Shader = preload("res://shaders/painted_prop_build.gdshader")
## Share of the height already solid before the first blow.
const START_HEIGHT: float = 0.04
## Site props: stake and rope colours, and the pile piece per cost item.
const STAKE_COLOR: Color = Color(0.55, 0.36, 0.2)
const ROPE_COLOR: Color = Color(0.9, 0.8, 0.58)
const PILE_PIECES: Dictionary = {
	&"wood": [Vector3(0.6, 0.07, 0.13), Color(0.74, 0.5, 0.28)],
	&"stone": [Vector3(0.17, 0.12, 0.15), Color(0.6, 0.6, 0.62)],
	&"clay": [Vector3(0.2, 0.08, 0.11), Color(0.72, 0.4, 0.26)],
	&"scrap": [Vector3(0.18, 0.05, 0.14), Color(0.45, 0.47, 0.52)],
	&"glow_shard": [Vector3(0.08, 0.16, 0.08), Color(0.45, 0.95, 1.0)],
}
const MAX_PILE_PIECES: int = 7

var _building: Node3D = null
var _shape: Node3D = null
var _shape_scale: Vector3
var _ghost: Node3D = null
var _ghost_material: ShaderMaterial = null
var _site: Node3D = null
var _pile: Array[Node3D] = []
var _bar: HealthBar3D = null
## The shape's cut-off materials, and its own to put back.
var _build_materials: Array[ShaderMaterial] = []
var _restore_materials: Array = []  # [mesh, surface, material]
## The shape's height span in the building's own space.
var _bottom: float = 0.0
var _top: float = 1.0
var _progress: float = 0.0


## Dresses `building`, which is in the tree: `shape` is the model, a child
## of it, that is built up, `size` the finished footprint, `cost` what lies
## in the pile, and `bar_height` where the progress bar goes.
func _init(building: Node3D, shape: Node3D, size: Vector3, cost: Dictionary, bar_height: float) -> void:
	_building = building
	_shape = shape
	_shape_scale = shape.scale
	# Style now (not a frame later via StyleDirector) so the painted
	# materials exist to copy.
	Stylize.apply(shape, "prop")
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(shape, meshes)
	var to_local: Transform3D = building.global_transform.affine_inverse()
	var span: AABB = AABB()
	for i in range(meshes.size()):
		var box: AABB = (to_local * meshes[i].global_transform) * meshes[i].get_aabb()
		span = box if i == 0 else span.merge(box)
	_bottom = span.position.y
	_top = maxf(span.end.y, _bottom + 0.1)
	_make_ghost()
	_cut(meshes)
	_site = _make_site(size, cost)
	building.add_child(_site)
	_bar = HealthBar3D.attach(building, bar_height, "build", 0.9)


## Moves the build line up to `progress` (0..1), solid below it and ghost
## above, and shrinks the pile. Again after the building was moved.
func show_progress(progress: float) -> void:
	_progress = progress
	if _building.is_inside_tree():
		var cut: float = _building.global_position.y + _line_height()
		for material in _build_materials:
			material.set_shader_parameter("build_clip_y", cut)
		_ghost_material.set_shader_parameter("clip_y", cut)
	var left: int = ceili(_pile.size() * (1.0 - progress))
	for i in range(_pile.size()):
		_pile[i].visible = i < left
	_bar.set_value(int(round(progress * 20.0)), 20)


## A builder's hammer lands: a squash on the solid part, a flash on the
## ghost, and chips (with their knock).
func hit() -> void:
	_shape.scale = _shape_scale * Vector3(1.03, 0.95, 1.03)
	_building.create_tween().tween_property(_shape, "scale", _shape_scale, 0.14).set_ease(Tween.EASE_OUT)
	_ghost_material.set_shader_parameter("hit_flash", 1.0)
	_building.create_tween().tween_property(_ghost_material, "shader_parameter/hit_flash", 0.0, 0.3)
	Fx.burst(&"wood", _building.global_position + Vector3(0, _line_height() + 0.05, 0))


## The finish, on the `finished` building (the same one, or what it has
## become): the ghost fades, the site sinks away, and the solid building
## bounces in its own materials.
func finish(finished: Building) -> void:
	_restore()
	_bar.queue_free()
	if finished != _building:
		_ghost.reparent(finished)
		_site.reparent(finished)
	var fade: Tween = finished.create_tween().set_parallel(true)
	fade.tween_property(_ghost_material, "shader_parameter/fade", 0.0, 0.25)
	fade.tween_property(_ghost, "scale", Vector3.ONE * 1.08, 0.25)
	fade.chain().tween_callback(_ghost.queue_free)
	var sink: Tween = finished.create_tween()
	sink.tween_property(_site, "position:y", -0.6, 0.25).set_ease(Tween.EASE_IN)
	sink.tween_callback(_site.queue_free)
	var visual: Node3D = finished.get_node_or_null("Visual") as Node3D
	if visual != null:
		var pop: Tween = finished.create_tween()
		pop.tween_property(visual, "scale", Vector3(1.1, 1.12, 1.1), 0.12).set_ease(Tween.EASE_OUT)
		pop.tween_property(visual, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.burst(&"build", finished.global_position + Vector3(0, 0.4, 0))
	Fx.burst(&"build_done", finished.global_position + Vector3(0, _top * 0.6, 0))
	Fx.shake(0.05)
	if finished.definition != null:
		AudioManager.play_sfx(finished.definition.place_sound, finished.global_position)


## Takes the site away at once, unfinished.
func clear() -> void:
	_restore()
	for part: Node3D in [_ghost, _site, _bar]:
		part.queue_free()


func _restore() -> void:
	for entry in _restore_materials:
		if is_instance_valid(entry[0]):
			(entry[0] as MeshInstance3D).set_surface_override_material(entry[1], entry[2])
	_restore_materials.clear()
	_build_materials.clear()
	_pile.clear()


## The build line above the building's origin.
func _line_height() -> float:
	return lerpf(_bottom, _top, lerpf(START_HEIGHT, 1.0, _progress))


func _make_ghost() -> void:
	_ghost = _shape.duplicate() as Node3D
	_ghost.name = &"Ghost"
	_ghost_material = ShaderMaterial.new()
	_ghost_material.shader = GHOST_SHADER
	_ghost_material.set_shader_parameter("fade", 1.0)
	_ghost_material.set_shader_parameter("hit_flash", 0.0)
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(_ghost, meshes)
	for mesh in meshes:
		mesh.set_meta(&"stylized", "skip")
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in range(mesh.mesh.get_surface_count()):
			mesh.set_surface_override_material(surface, _ghost_material)
	_building.add_child(_ghost)


func _cut(meshes: Array[MeshInstance3D]) -> void:
	for mesh in meshes:
		for surface in range(mesh.mesh.get_surface_count()):
			var painted: ShaderMaterial = mesh.get_surface_override_material(surface) as ShaderMaterial
			if painted == null or painted.shader != Stylize.PAINTED_SHADER:
				continue
			var cut: ShaderMaterial = ShaderMaterial.new()
			cut.shader = BUILD_SHADER
			for uniform in Stylize.PAINTED_SHADER.get_shader_uniform_list():
				var value: Variant = painted.get_shader_parameter(uniform["name"])
				if value != null:
					cut.set_shader_parameter(uniform["name"], value)
			_restore_materials.append([mesh, surface, painted])
			_build_materials.append(cut)
			mesh.set_surface_override_material(surface, cut)


static func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		out.append(node)
	for child in node.get_children():
		_collect_meshes(child, out)


## Corner stakes with a rope line, a dirt patch, and a pile of what it
## costs (planks, stones, ...) that shrinks as it is built.
func _make_site(size: Vector3, cost: Dictionary) -> Node3D:
	var half: Vector2 = Vector2(size.x * 0.5 + 0.25, size.z * 0.5 + 0.25)
	var site: Node3D = Node3D.new()
	site.name = &"Site"
	var patch: MeshInstance3D = _site_box(Vector3(half.x * 2.0, 0.01, half.y * 2.0), Color(0.55, 0.42, 0.28, 0.3))
	patch.position.y = 0.02
	patch.set_meta(&"stylized", "skip")
	site.add_child(patch)
	var corners: Array[Vector3] = [Vector3(-half.x, 0, -half.y), Vector3(half.x, 0, -half.y),
		Vector3(half.x, 0, half.y), Vector3(-half.x, 0, half.y)]
	for i in range(4):
		var stake: MeshInstance3D = _site_box(Vector3(0.08, 0.5, 0.08), STAKE_COLOR)
		stake.position = corners[i] + Vector3(0, 0.25, 0)
		stake.rotation = Vector3(0.08 * signf(corners[i].z), 0.4, -0.08 * signf(corners[i].x))
		site.add_child(stake)
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var rope: MeshInstance3D = _site_box(Vector3(a.distance_to(b), 0.025, 0.025), ROPE_COLOR)
		rope.position = (a + b) * 0.5 + Vector3(0, 0.4, 0)
		rope.rotation.y = -atan2(b.z - a.z, b.x - a.x)
		site.add_child(rope)
	# The pile sits just outside the front-right corner.
	var anchor: Vector3 = Vector3(half.x + 0.35, 0, half.y - 0.1)
	var count: int = 0
	for id in cost.keys():
		var piece: Array = PILE_PIECES.get(StringName(id), PILE_PIECES[&"wood"])
		for k in range(clampi(int(cost[id]), 1, 3 if StringName(id) != &"wood" else 4)):
			if count >= MAX_PILE_PIECES:
				break
			var part: MeshInstance3D = _site_box(piece[0], piece[1])
			var layer: int = count / 2
			var side: float = -0.08 if count % 2 == 0 else 0.08
			part.position = anchor + Vector3(side if layer % 2 == 0 else 0.0, 0.0, 0.0 if layer % 2 == 0 else side)
			part.position.y = (piece[0] as Vector3).y * 0.5 + layer * 0.075
			part.rotation.y = (PI * 0.5 if layer % 2 == 1 else 0.0) + 0.1 * float((count * 7) % 3 - 1)
			site.add_child(part)
			_pile.append(part)
			count += 1
	for child in site.get_children():
		if child != patch:
			Stylize.apply_mesh(child as MeshInstance3D, "prop")
	return site


func _site_box(box_size: Vector3, color: Color) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = box_size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box.material = material
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = box
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh
