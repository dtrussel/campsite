extends Node

## render_icons.gd
##
## Renders UI icons and character portraits from the 3D models into
## res://assets/icons/*.png, so the HUD uses the same art as the world.
## Needs a real renderer (not --headless). From the repo root:
##
##   xvfb-run -a godot --path game --rendering-driver opengl3 \
##       res://tools/render_icons.tscn
##
## The PNGs are committed; re-run only when the art changes. Pass icon
## names after `--` to render just those (e.g. `-- clay trap`).

const OUT_DIR: String = "res://assets/icons/"
const SIZE: int = 128
const KAY: String = "res://assets/kaykit/"
const CUSTOM: String = "res://assets/custom/"


## An icon: what builds its model, and the camera in front of it.
class Job:
	var icon: String
	var build: Callable
	var distance: float
	var height: float
	var look_height: float
	var yaw: float
	## How near the camera is; at 1 the model's bounding sphere just fits.
	var near: float

	func _init(of_icon: String, builder: Callable, away: float, camera_height: float, look_at_height: float, turn: float, nearness: float = 1.0) -> void:
		icon = of_icon
		build = builder
		distance = away
		height = camera_height
		look_height = look_at_height
		yaw = turn
		near = nearness


var _viewport: SubViewport = null
var _camera: Camera3D = null
var _stage: Node3D = null


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_setup_stage()
	var jobs: Array[Job] = [
		Job.new("stone", func() -> Node3D: return _custom("rock_a.glb", 1.0), 2.6, 1.6, 0.4, 0.5),
		Job.new("berries", _berries, 1.6, 1.0, 0.25, 0.0),
		Job.new("fiber", _fiber, 1.8, 1.0, 0.35, 0.0),
		Job.new("leaves", _leaves, 1.6, 1.1, 0.2, 0.0),
		Job.new("resin", _resin, 1.4, 0.8, 0.25, 0.0),
		Job.new("torch", func() -> Node3D: return _custom("torch.glb", 1.0), 2.4, 1.4, 0.65, 0.4),
		Job.new("fence", func() -> Node3D: return _custom("fence.glb", 1.0), 3.0, 1.6, 0.55, 0.35),
		Job.new("gate", _gate.bind(""), 3.0, 1.6, 0.55, 0.35),
		Job.new("reinforced_gate", _gate.bind("reinforced_"), 3.0, 1.6, 0.55, 0.35),
		Job.new("tower", func() -> Node3D: return _custom("watch_post.glb", 1.0), 5.2, 3.2, 1.35, 0.6),
		Job.new("tower_long", func() -> Node3D: return _custom("long_sling_post.glb", 1.0), 5.2, 1.6, 1.35, 0.6, 0.64),
		Job.new("tower_boulder", func() -> Node3D: return _custom("boulder_sling_post.glb", 1.0), 5.2, 1.6, 1.35, 0.6, 0.64),
		Job.new("axe", func() -> Node3D: return _prop("adventurers/axe_1handed.gltf", 1.6, Vector3(0, 0, 0.6)), 2.2, 0.4, 0.4, 0.0),
		Job.new("campfire", _campfire_custom, 2.9, 2.2, 0.25, 0.3),
		Job.new("tent", func() -> Node3D: return _custom("tent.glb", 1.0), 4.6, 2.8, 0.9, 2.3),
		Job.new("wood", func() -> Node3D: return _custom("woodpile.glb", 1.0), 2.6, 1.6, 0.25, 0.6),
		Job.new("bush", func() -> Node3D: return _custom("berry_bush.glb", 1.0), 2.6, 1.8, 0.4, 0.3),
		Job.new("tree", func() -> Node3D: return _custom("tree_a.glb", 1.0), 2.6, 1.2, 0.4, 0.3),
		Job.new("pumpkin", func() -> Node3D: return _custom("jack_o_lantern.glb", 1.0), 2.4, 1.2, 0.6, 0.0),
		# New items, buildings and upgrades.
		Job.new("clay", func() -> Node3D: return _custom("clay_pit.glb", 1.0), 2.6, 1.8, 0.3, 0.4),
		Job.new("mushrooms", func() -> Node3D: return _custom("mushrooms.glb", 1.0), 2.4, 1.6, 0.3, 0.3),
		Job.new("scrap", func() -> Node3D: return _custom("junk_pile.glb", 1.0), 2.6, 1.8, 0.3, 0.5),
		Job.new("glow_shards", _glow_shard, 1.6, 1.0, 0.25, 0.3),
		Job.new("snack", _snack, 1.8, 1.4, 0.2, 0.0),
		Job.new("trap", _trap.bind("snap"), 2.2, 2.0, 0.15, 0.5),
		Job.new("wide_trap", _trap.bind("wide"), 3.0, 2.6, 0.15, 0.9),
		Job.new("lantern", func() -> Node3D: return _custom("glow_lantern.glb", 1.0), 4.0, 2.4, 0.9, 0.5),
		Job.new("stone_ring", _camp_rank.bind(2), 3.2, 2.4, 0.25, 0.3),
		Job.new("hearth", _camp_rank.bind(3), 3.2, 2.4, 0.25, 0.3),
		# Buildings and Crafting Table recipes.
		Job.new("scarecrow", func() -> Node3D: return _custom("scarecrow.glb", 1.0), 3.4, 1.8, 0.95, 0.35),
		Job.new("planter", _planter, 2.6, 1.8, 0.4, 0.35),
		Job.new("camp_bell", func() -> Node3D: return _custom("camp_bell.glb", 1.0), 1.6, 0.8, 0.9, 0.45),
		Job.new("wall", func() -> Node3D: return _custom("reinforced_wall.glb", 1.0), 3.0, 1.6, 0.55, 0.35),
		Job.new("bramble_wall", func() -> Node3D: return _custom("bramble_wall.glb", 1.0), 3.0, 1.6, 0.55, 0.35),
		Job.new("big_lantern", func() -> Node3D: return _custom("big_lantern.glb", 1.0), 4.0, 2.4, 0.9, 0.5),
		Job.new("crate", func() -> Node3D: return _custom("storage_crate.glb", 1.0), 2.6, 1.8, 0.35, 0.5),
		Job.new("table", func() -> Node3D: return _custom("crafting_table.glb", 1.0), 2.8, 2.0, 0.45, 0.4),
		Job.new("stick", _stick, 2.0, 0.6, 0.3, 0.0),
		Job.new("slingshot", _slingshot, 1.8, 0.5, 0.3, 0.0),
		Job.new("bandage", _bandage, 1.4, 1.0, 0.15, 0.4),
		Job.new("refill", _refill, 2.2, 2.0, 0.15, 0.5),
	]
	var only: PackedStringArray = OS.get_cmdline_user_args()
	for job in jobs:
		if only.is_empty() or only.has(job.icon):
			await _render(job.icon, job.build.call(), job.distance, job.height, job.look_height, job.yaw, job.near)
	# The tool tiers: the head of each hero's tool, as it looks in the game.
	for hero: HeroDefinition in HeroRoster.all():
		for n in range(1, hero.tier_count() + 1):
			var icon: String = hero.tier(n).icon
			if only.is_empty() or only.has(icon):
				await _tool_tier(icon, hero, n)
	# Portraits: head-and-shoulders of each character.
	var portraits: Array = [
		["portrait_leo", "custom/leo.glb", "hero", ["Leo_Stick"], 0.17, 2.7],
		["portrait_nela", "custom/nela.glb", "hero", ["Nela_Sling"], 0.17, 2.7],
		["portrait_imp", "custom/shadow_imp.glb", "shadow", [], -0.12, 3.1, {&"idle": "Imp_Idle", &"move": "Imp_Run"}],
	]
	for p in portraits:
		if only.is_empty() or only.has(p[0]):
			await _portrait(p[0], p[1], p[2], p[3], p[4], p[5], p[6] if p.size() > 6 else {})
	# The kids' story portraits: art/ui/story_art.py rounds them off.
	for hero: HeroDefinition in HeroRoster.all():
		var faces: FaceAtlas = load(STORY_FACES % hero.id) as FaceAtlas
		for face in faces.states:
			if only.is_empty() or only.has("story") or only.has("%s_%s" % [hero.id, face]):
				await _story_portrait(hero, faces, face)
	# The omens: whole creatures, and pictures composed of the icons above.
	var omens: Dictionary = {
		"omen_thieves": _omen_thieves, "omen_stomping": _omen_stomping, "omen_swarm": _omen_swarm, "omen_dark": _omen_dark,
	}
	for omen in omens.keys():
		if only.is_empty() or only.has(omen):
			await (omens[omen] as Callable).call()
	print("render_icons: done")
	get_tree().quit()


func _setup_stage() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(SIZE, SIZE)
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.own_world_3d = true
	add_child(_viewport)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.85)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.environment = env
	_viewport.add_child(world_env)
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, 30, 0)
	key.light_energy = 1.2
	_viewport.add_child(key)
	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 200, 0)
	rim.light_energy = 0.8
	rim.light_color = Color(1.0, 0.85, 0.6)
	_viewport.add_child(rim)
	_camera = Camera3D.new()
	_camera.fov = 30.0
	_viewport.add_child(_camera)
	_stage = Node3D.new()
	_viewport.add_child(_stage)


func _render(name: String, subject: Node3D, _distance: float, height: float, _look_y: float, yaw: float, near: float = 1.0) -> void:
	for child in _stage.get_children():
		child.queue_free()
	subject.rotation.y = yaw
	_stage.add_child(subject)
	await RenderingServer.frame_post_draw
	# Frame the subject from its bounds: look at the centre, back off
	# until the bounding sphere fits the field of view.
	var bounds: AABB = _bounds(subject)
	var center: Vector3 = bounds.get_center()
	var radius: float = bounds.size.length() * 0.5
	var direction: Vector3 = Vector3(0.0, clampf(height / 2.5, 0.2, 0.9), 1.0).normalized()
	var fit: float = radius / tan(deg_to_rad(_camera.fov * 0.5)) * 1.02 * near
	_camera.position = center + direction * fit
	_camera.look_at(center)
	for i in range(4):
		await RenderingServer.frame_post_draw
	var image: Image = _viewport.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(OUT_DIR + name + ".png"))
	print("render_icons: ", name)


## How the tools' icons are framed: the tool's tilt, then for each tier how
## far up the tool (metres from the grip) it looks and how much it shows.
const TOOL_FRAMES: Dictionary = {
	&"leo": [-0.3, Vector2(0.86, 0.95), Vector2(0.93, 1.05), Vector2(1.05, 1.34)],
	&"nela": [-0.2, Vector2(0.42, 1.0), Vector2(0.42, 1.0), Vector2(0.42, 1.0)],
}


## The hero's own tool with tier `n`'s look on it, without the hero.
func _tool_tier(name: String, hero: HeroDefinition, n: int) -> void:
	for child in _stage.get_children():
		child.queue_free()
	var tilt: float = TOOL_FRAMES[hero.id][0]
	var frame: Vector2 = TOOL_FRAMES[hero.id][n]
	var holder: Node3D = Node3D.new()
	var model: Node3D = hero.model_scene.instantiate() as Node3D
	holder.add_child(model)
	_stage.add_child(holder)
	var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false) as Skeleton3D
	skeleton.reset_bone_poses()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.visible = hero.tool_hidden_parts.has(String(mesh.name))
		Stylize.apply_mesh(mesh, "hero")
	ToolLook.attach(skeleton, CharacterVisual.TOOL_BONE, hero.tier_looks, "hero").show_tier(n)
	_light_plainly(holder)
	# The hand's axes: X down the tool, Y forward (to the camera here).
	var hand: Transform3D = skeleton.get_bone_global_rest(skeleton.find_bone(CharacterVisual.TOOL_BONE))
	var upright: Basis = Basis(Vector3.DOWN, Vector3.BACK, Vector3.LEFT)
	holder.basis = Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.UP, 0.35) * upright
	model.transform = hand.affine_inverse()
	var middle: Vector3 = holder.basis * Vector3(-frame.x, 0, 0)
	_camera.position = middle + Vector3(0, 0, frame.y * 0.5 / tan(deg_to_rad(_camera.fov * 0.5)))
	_camera.look_at(middle)
	for i in range(6):
		await RenderingServer.frame_post_draw
	_viewport.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT_DIR + name + ".png"))
	print("render_icons: ", name)


func _bounds(root: Node) -> AABB:
	var result: AABB = AABB()
	var first: bool = true
	var stack: Array = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh != null and mesh.mesh != null and mesh.is_visible_in_tree():
			var box: AABB = mesh.global_transform * mesh.mesh.get_aabb()
			result = box if first else result.merge(box)
			first = false
		stack.append_array(node.get_children())
	return result


func _portrait(name: String, path: String, style: String, hidden: Array, raise: float = 0.0, distance: float = 2.6,
		clips: Dictionary = {}) -> void:
	var visual: CharacterVisual = CharacterVisual.new()
	if not clips.is_empty():
		visual.clips = clips  # creatures with their own clips (the imp)
	visual.model_scene = load("res://assets/" + path)
	visual.model_scale = 1.0
	visual.hidden_parts = PackedStringArray(hidden)
	visual.style = style
	visual.rotation.y = 0.35 if distance < 3.0 else 0.15
	for child in _stage.get_children():
		child.queue_free()
	_stage.add_child(visual)
	_light_plainly(visual)
	_camera.position = Vector3(0.0, 1.95 + raise, distance)
	_camera.look_at(Vector3(0, 1.62 + raise, 0))
	for i in range(6):
		await RenderingServer.frame_post_draw
	var image: Image = _viewport.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(OUT_DIR + name + ".png"))
	print("render_icons: ", name)


## The heroes' faces for these (art/characters/story_faces.py), where the
## pictures go, their size, and each face's turn: yaw, nod and head tilt.
const STORY_FACES: String = "res://tools/story_faces/%s_story.tres"
const STORY_OUT: String = "res://../art/ui/source/story_faces/%s_%s.webp"
const STORY_SIZE: int = 576
const STORY_POSES: Dictionary = {
	"smile": Vector3(0.14, 0.0, 0.0), "laugh": Vector3(0.06, -0.1, 0.08), "curious": Vector3(0.2, 0.0, -0.13),
	"surprised": Vector3(0.0, -0.04, 0.0), "worried": Vector3(0.14, 0.06, 0.05), "proud": Vector3(0.24, -0.08, -0.04),
}


## A hero's head and shoulders with a story face on, on nothing.
func _story_portrait(hero: HeroDefinition, faces: FaceAtlas, face: String) -> void:
	for child in _stage.get_children():
		child.queue_free()
	var visual: CharacterVisual = CharacterVisual.new()
	visual.model_scene = hero.model_scene
	visual.clips = hero.clips.duplicate()
	visual.hidden_parts = hero.tool_hidden_parts
	visual.style = "hero"
	visual.face_atlas = faces
	_stage.add_child(visual)
	_light_plainly(visual, 0.86, 0.86)
	var pose: Vector3 = STORY_POSES[face]
	visual.rotation = Vector3(pose.y, pose.x, pose.z)
	var head: MeshInstance3D = visual.find_child(faces.mesh, true, false) as MeshInstance3D
	await RenderingServer.frame_post_draw
	visual.set_process(false)
	visual.set_physics_process(false)
	for surface in head.get_surface_override_material_count():
		var material: ShaderMaterial = head.get_surface_override_material(surface) as ShaderMaterial
		if material != null and material.shader == CharacterFace.SHADER:
			material.set_shader_parameter("cell_origin", faces.cell_origin(face))
	var middle: Vector3 = head.global_transform * head.get_aabb().get_center()
	_viewport.size = Vector2i(STORY_SIZE, STORY_SIZE)
	_camera.position = middle + Vector3(0.0, 0.1, 2.08)
	_camera.look_at(middle + Vector3(0.0, 0.05, 0.0))
	for i in range(4):
		await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(STORY_OUT % [hero.id, face])
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	_viewport.get_texture().get_image().save_webp(path, true, 0.92)
	_viewport.size = Vector2i(SIZE, SIZE)
	print("render_icons: %s_%s" % [hero.id, face])


## The heroes' light (painted_hero_light.gdshaderinc) makes up for the
## camp's warm sun and grade. This stage has neither, so it is taken out.
func _light_plainly(root: Node3D, gain: float = 1.15, saturation: float = 0.95) -> void:
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.get_surface_override_material_count():
			var material: ShaderMaterial = mesh.get_surface_override_material(surface) as ShaderMaterial
			if material != null:
				material.set_shader_parameter("neutral_tint", Vector3.ONE)
				material.set_shader_parameter("light_gain", gain)
				material.set_shader_parameter("paint_saturation", saturation)


## Thieves' Night: the gremlin and the wood it is after.
func _omen_thieves() -> void:
	await _render("omen_thieves", _creature("mushroom_gremlin.glb", "Gremlin_Idle"), 0.0, 0.7, 0.0, 0.35)
	var picture: Image = _blank()
	_place(picture, _saved("omen_thieves"), 1.02, Vector2(0.46, 0.54))
	_place(picture, _saved("wood"), 0.62, Vector2(0.68, 0.76))
	_save(picture, "omen_thieves")


## Stomping Night: a Bramble Beast.
func _omen_stomping() -> void:
	await _render("omen_stomping", _creature("bramble_beast.glb", "Beast_Idle"), 0.0, 0.7, 0.0, 0.35)
	var picture: Image = _blank()
	_place(picture, _saved("omen_stomping"), 1.06, Vector2(0.5, 0.54))
	_save(picture, "omen_stomping")


## Swarm Night: three imps, one in front.
func _omen_swarm() -> void:
	var picture: Image = _blank()
	_place(picture, _saved("portrait_imp"), 0.52, Vector2(0.27, 0.34))
	_place(picture, _saved("portrait_imp"), 0.52, Vector2(0.73, 0.34))
	_place(picture, _saved("portrait_imp"), 0.74, Vector2(0.5, 0.66))
	_save(picture, "omen_swarm")


## Dark Night: a torch whose light hardly reaches into the black.
func _omen_dark() -> void:
	var picture: Image = _blank()
	for y in SIZE:
		for x in SIZE:
			var at: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5)) / SIZE
			var glow: float = 1.0 - smoothstep(0.08, 0.34, at.distance_to(Vector2(0.5, 0.36)))
			picture.set_pixel(x, y, Color(0.03, 0.03, 0.08).lerp(Color(0.95, 0.45, 0.12), glow * 0.8))
	_place(picture, _saved("torch"), 0.9, Vector2(0.5, 0.64))
	# The flame, a drop with a bright heart.
	for y in SIZE:
		for x in SIZE:
			var at: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5)) / SIZE - Vector2(0.5, 0.29)
			var width: float = 0.1 * clampf((at.y + 0.17) / 0.17, 0.0, 1.0)
			var inside: float = 1.0 - Vector2(at.x / maxf(width, 0.001), at.y / 0.12 if at.y > 0.0 else 0.0).length()
			if at.y > -0.17 and inside > 0.0:
				picture.set_pixel(x, y, Color(1.0, 0.6, 0.12).lerp(Color(1.0, 0.95, 0.6), smoothstep(0.2, 0.6, inside)))
	_save(picture, "omen_dark")


## A creature standing in `clip`.
func _creature(file: String, clip: String) -> Node3D:
	var visual: CharacterVisual = CharacterVisual.new()
	visual.clips = {&"idle": clip}
	visual.model_scene = load(CUSTOM + file)
	visual.model_scale = 1.0
	visual.style = "shadow"
	return visual


func _blank() -> Image:
	return Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)


## The icon `name` as it is on disk now.
func _saved(name: String) -> Image:
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR + name + ".png"))
	image.convert(Image.FORMAT_RGBA8)
	return image


## Blends what `icon` shows, without its empty border, into `picture`:
## `size` (its longer side) and `middle` are parts of the picture's own.
func _place(picture: Image, icon: Image, size: float, middle: Vector2) -> void:
	var shown: Image = icon.get_region(icon.get_used_rect())
	var by: float = SIZE * size / maxi(shown.get_width(), shown.get_height())
	shown.resize(roundi(shown.get_width() * by), roundi(shown.get_height() * by), Image.INTERPOLATE_LANCZOS)
	picture.blend_rect(shown, Rect2i(Vector2i.ZERO, shown.get_size()), Vector2i(middle * SIZE) - shown.get_size() / 2)


## Saves `picture` cut round, as the HUD's dial frames it.
func _save(picture: Image, name: String) -> void:
	for y in SIZE:
		for x in SIZE:
			var color: Color = picture.get_pixel(x, y)
			color.a *= clampf(SIZE * 0.5 - Vector2(x + 0.5, y + 0.5).distance_to(Vector2.ONE * SIZE * 0.5), 0.0, 1.0)
			picture.set_pixel(x, y, color)
	picture.save_png(ProjectSettings.globalize_path(OUT_DIR + name + ".png"))
	print("render_icons: ", name)


func _custom(file: String, uniform_scale: float) -> Node3D:
	var node: Node3D = (load(CUSTOM + file) as PackedScene).instantiate() as Node3D
	node.scale = Vector3.ONE * uniform_scale
	Stylize.apply(node, "prop")
	return node


func _campfire_custom() -> Node3D:
	var root: Node3D = _custom("campfire.glb", 1.0)
	var flame: MeshInstance3D = _sphere(0.26, Color(1.0, 0.55, 0.15), Vector3(0, 0.5, 0), 2.5)
	flame.scale = Vector3(1.0, 1.8, 1.0)
	root.add_child(flame)
	root.add_child(_sphere(0.15, Color(1.0, 0.9, 0.5), Vector3(0, 0.45, 0.12), 3.0))
	return root


func _model(path: String, uniform_scale: float, tint: Color = Color.WHITE) -> Node3D:
	var node: Node3D = (load(KAY + path) as PackedScene).instantiate() as Node3D
	node.scale = Vector3.ONE * uniform_scale
	if tint != Color.WHITE:
		node.set_meta(Stylize.TINT_META, tint)
	Stylize.apply(node, "prop")
	return node


func _prop(path: String, uniform_scale: float, rotation_rad: Vector3) -> Node3D:
	var holder: Node3D = Node3D.new()
	var node: Node3D = _model(path, uniform_scale)
	node.rotation = rotation_rad
	holder.add_child(node)
	return holder


func _material(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	material.rim_enabled = true
	material.rim = 0.5
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material


func _sphere(radius: float, color: Color, position: Vector3, emission: float = 0.0) -> MeshInstance3D:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	mesh.mesh = sphere
	mesh.material_override = _material(color, emission)
	mesh.position = position
	return mesh


func _berries() -> Node3D:
	var root: Node3D = Node3D.new()
	var spots: Array = [Vector3(0, 0.15, 0), Vector3(0.2, 0.12, 0.05), Vector3(-0.18, 0.12, 0.08),
		Vector3(0.05, 0.3, 0.02), Vector3(-0.08, 0.12, -0.16), Vector3(0.12, 0.12, -0.15)]
	for p in spots:
		root.add_child(_sphere(0.12, Color(0.9, 0.12, 0.28), p, 0.2))
	root.add_child(_sphere(0.1, Color(0.3, 0.65, 0.25), Vector3(0.0, 0.42, -0.02)))
	return root


func _leaves() -> Node3D:
	var root: Node3D = Node3D.new()
	for i in range(5):
		var leaf: MeshInstance3D = _sphere(0.22, Color(0.42, 0.72, 0.28).lerp(Color(0.9, 0.62, 0.2), i * 0.12),
			Vector3(cos(i * 1.3) * 0.15, 0.1 + i * 0.05, sin(i * 1.3) * 0.15))
		leaf.scale = Vector3(1.0, 0.25, 0.55)
		leaf.rotation = Vector3(0.3, i * 1.3, 0.2)
		root.add_child(leaf)
	return root


func _fiber() -> Node3D:
	var root: Node3D = Node3D.new()
	for i in range(9):
		var blade: MeshInstance3D = MeshInstance3D.new()
		var cylinder: CylinderMesh = CylinderMesh.new()
		cylinder.top_radius = 0.012
		cylinder.bottom_radius = 0.03
		cylinder.height = 0.75
		blade.mesh = cylinder
		blade.material_override = _material(Color(0.62, 0.72, 0.3).lerp(Color(0.85, 0.8, 0.45), float(i) / 9.0))
		blade.position = Vector3((i - 4) * 0.025, 0.35, 0)
		blade.rotation.z = (i - 4) * 0.09
		root.add_child(blade)
	var tie: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.1
	torus.outer_radius = 0.14
	tie.mesh = torus
	tie.material_override = _material(Color(0.55, 0.35, 0.2))
	tie.position = Vector3(0, 0.3, 0)
	root.add_child(tie)
	return root


func _resin() -> Node3D:
	var root: Node3D = Node3D.new()
	var drop: MeshInstance3D = _sphere(0.22, Color(1.0, 0.62, 0.12), Vector3(0, 0.22, 0), 0.5)
	drop.scale = Vector3(1.0, 1.25, 1.0)
	root.add_child(drop)
	root.add_child(_sphere(0.1, Color(1.0, 0.8, 0.3), Vector3(0.18, 0.1, 0.1), 0.5))
	return root


func _glow_shard() -> Node3D:
	var root: Node3D = _custom("glow_shard.glb", 1.0)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(0.5, 0.95, 1.0)
	light.light_energy = 1.5
	light.omni_range = 1.5
	light.position = Vector3(0, 0.2, 0.3)
	root.add_child(light)
	return root


## Berry Snack: a leaf plate with berries and a little mushroom.
func _snack() -> Node3D:
	var root: Node3D = Node3D.new()
	var plate: MeshInstance3D = _sphere(0.45, Color(0.4, 0.7, 0.25), Vector3.ZERO)
	plate.scale = Vector3(1.0, 0.12, 0.8)
	root.add_child(plate)
	for p in [Vector3(-0.12, 0.1, 0.05), Vector3(0.05, 0.1, 0.12), Vector3(0.12, 0.1, -0.05), Vector3(-0.02, 0.2, 0.0),
			Vector3(-0.15, 0.1, -0.12)]:
		root.add_child(_sphere(0.1, Color(0.9, 0.12, 0.28), p, 0.2))
	var stem: MeshInstance3D = _sphere(0.06, Color(0.95, 0.9, 0.78), Vector3(0.22, 0.12, 0.12))
	stem.scale = Vector3(1.0, 2.0, 1.0)
	root.add_child(stem)
	var cap: MeshInstance3D = _sphere(0.13, Color(0.6, 0.36, 0.2), Vector3(0.22, 0.25, 0.12))
	cap.scale = Vector3(1.0, 0.6, 1.0)
	root.add_child(cap)
	return root


func _planter() -> Node3D:
	var planter: Node3D = (load("res://scenes/buildings/BerryPlanter.tscn") as PackedScene).instantiate() as Node3D
	planter.set_script(null)
	Stylize.apply(planter, "prop")
	return planter


func _gate(kind: String) -> Node3D:
	var root: Node3D = _custom(kind + "gate_posts.glb", 1.0)
	var leaf: Node3D = _custom(kind + "gate_leaf.glb", 1.0)
	leaf.position.x = -0.63
	root.add_child(leaf)
	return root


## Snap trap with its jaws open, as it sits in the world.
func _trap(kind: String) -> Node3D:
	var root: Node3D = _custom(kind + "_trap_base.glb", 1.0)
	for side in [-1.0, 1.0]:
		var hinge: Node3D = Node3D.new()
		hinge.position = Vector3(side * 0.05, 0.1, 0)
		hinge.rotation = Vector3(0, 0.0 if side > 0 else PI, deg_to_rad(35))
		hinge.add_child(_custom(kind + "_trap_jaw.glb", 1.0))
		root.add_child(hinge)
	return root


func _cylinder(radius: float, height: float, color: Color, position: Vector3, rotation_rad: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var cylinder: CylinderMesh = CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	mesh.mesh = cylinder
	mesh.material_override = _material(color)
	mesh.position = position
	mesh.rotation = rotation_rad
	return mesh


## Sturdy Stick: a thick club bound with iron bands, tilted.
func _stick() -> Node3D:
	var root: Node3D = Node3D.new()
	var club: MeshInstance3D = _cylinder(0.07, 1.0, Color(0.55, 0.36, 0.2), Vector3.ZERO)
	(club.mesh as CylinderMesh).top_radius = 0.1
	root.add_child(club)
	for y in [0.18, 0.32]:
		root.add_child(_cylinder(0.105, 0.05, Color(0.35, 0.37, 0.42), Vector3(0, y, 0)))
	root.add_child(_sphere(0.1, Color(0.55, 0.36, 0.2), Vector3(0, 0.5, 0)))
	root.rotation = Vector3(0, 0, -0.7)
	return root


## Slingshot: a wooden Y with a rubber band.
func _slingshot() -> Node3D:
	var root: Node3D = Node3D.new()
	var wood: Color = Color(0.62, 0.42, 0.24)
	root.add_child(_cylinder(0.04, 0.45, wood, Vector3(0, -0.2, 0)))
	root.add_child(_cylinder(0.035, 0.35, wood, Vector3(-0.1, 0.12, 0), Vector3(0, 0, 0.5)))
	root.add_child(_cylinder(0.035, 0.35, wood, Vector3(0.1, 0.12, 0), Vector3(0, 0, -0.5)))
	root.add_child(_cylinder(0.012, 0.34, Color(0.85, 0.3, 0.25), Vector3(0, 0.26, 0.02), Vector3(0, 0, PI / 2)))
	return root


## Bandage: a white roll with a loose end.
func _bandage() -> Node3D:
	var root: Node3D = Node3D.new()
	root.add_child(_cylinder(0.18, 0.2, Color(0.97, 0.95, 0.9), Vector3(0, 0.18, 0), Vector3(PI / 2, 0, 0)))
	root.add_child(_cylinder(0.06, 0.21, Color(0.85, 0.8, 0.72), Vector3(0, 0.18, 0), Vector3(PI / 2, 0, 0)))
	var strip: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.35, 0.01, 0.2)
	strip.mesh = box
	strip.material_override = _material(Color(0.97, 0.95, 0.9))
	strip.position = Vector3(0.28, 0.01, 0)
	root.add_child(strip)
	root.add_child(_cylinder(0.02, 0.2, Color(0.9, 0.2, 0.2), Vector3(0.3, 0.02, 0), Vector3(PI / 2, 0, 0)))
	return root


## Trap Refill: a snap trap with a fresh coil of spring next to it.
func _refill() -> Node3D:
	var root: Node3D = _trap("snap")
	for k in range(4):
		var coil: MeshInstance3D = MeshInstance3D.new()
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 0.1
		torus.outer_radius = 0.13
		coil.mesh = torus
		coil.material_override = _material(Color(0.6, 0.62, 0.68))
		coil.position = Vector3(0.62, 0.05 + k * 0.05, 0.3)
		root.add_child(coil)
	root.add_child(_sphere(0.1, Color(0.4, 1.0, 0.45), Vector3(0.62, 0.35, 0.3), 1.2))
	return root


func _camp_rank(rank: int) -> Node3D:
	var root: Node3D = _campfire_custom()
	root.add_child(BaseCore.look_of(rank))
	return root

