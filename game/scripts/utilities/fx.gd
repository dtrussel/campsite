class_name Fx
extends RefCounted

## Fx
##
## Tiny, asset-free feedback helpers shared by every damageable thing:
## a hit flash, floating numbers, and an overhead HP label. All of it
## is "juice" built from engine primitives; burst() also plays the
## matching sound through AudioManager.

const FLASH_SECONDS: float = 0.12
const FLOAT_SECONDS: float = 0.9
const FLOAT_RISE: float = 1.2
## A float text that comes with a banner starts at this height, so that it
## ends its rise below the ribbon.
const UNDER_BANNER: float = 1.6
## An ordinary hit's number beside a big one's.
const ORDINARY_NUMBER_SIZE: float = 0.6

static var _flash_materials: Dictionary = {}  # Color -> StandardMaterial3D
static var _fonts: Dictionary = {}  # key -> Font

const BODY_FONT_PATH: String = "res://assets/fonts/NunitoSans.ttf"
const TITLE_FONT_PATH: String = "res://assets/fonts/Cinzel.ttf"


## Nunito Sans at a given weight (variable font).
static func body_font(weight: int = 600) -> Font:
	return _variable_font(BODY_FONT_PATH, weight)


static func bold_font() -> Font:
	return _variable_font(BODY_FONT_PATH, 850)


## Cinzel, the LoL-like display serif used for titles.
static func title_font(weight: int = 700) -> Font:
	return _variable_font(TITLE_FONT_PATH, weight)


static func _variable_font(path: String, weight: int) -> Font:
	var key: String = "%s@%d" % [path, weight]
	if not _fonts.has(key):
		var base: FontFile = load(path) as FontFile
		if base == null:
			return ThemeDB.fallback_font
		var variation: FontVariation = FontVariation.new()
		variation.base_font = base
		var tag: int = TextServerManager.get_primary_interface().name_to_tag("wght")
		variation.variation_opentype = { tag: weight }
		_fonts[key] = variation
	return _fonts[key]


## Briefly tints every mesh under `node` with a bright overlay.
static func flash(node: Node, color: Color = Color(1, 0.35, 0.3, 0.75)) -> void:
	if node == null or not node.is_inside_tree():
		return
	var material: StandardMaterial3D = _get_flash_material(color)
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(node, meshes)
	for mesh in meshes:
		mesh.material_overlay = material
	var tween: Tween = node.create_tween()
	tween.tween_interval(FLASH_SECONDS)
	tween.tween_callback(func() -> void:
		for mesh in meshes:
			if is_instance_valid(mesh):
				mesh.material_overlay = null
	)


## Spawns a billboard label that pops, rises and fades, e.g. "-4" or
## "+5 XP" (LoL-style combat text), at `size` times the usual.
static func float_text(anchor: Node3D, text: String, color: Color, height: float = 1.6, size: float = 1.0) -> void:
	if anchor == null or not anchor.is_inside_tree():
		return
	var scene_root: Node = anchor.get_tree().current_scene
	if scene_root == null:
		return
	var label: Label3D = Label3D.new()
	label.text = text
	label.font = bold_font()
	label.modulate = color
	label.outline_modulate = Color(0.05, 0.03, 0.02, 1)
	label.outline_size = 14
	label.font_size = 56
	label.pixel_size = 0.009 * size
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 20
	label.outline_render_priority = 19
	scene_root.add_child(label)
	var jitter: Vector3 = Vector3(randf_range(-0.35, 0.35), 0.0, randf_range(-0.2, 0.2))
	label.global_position = anchor.global_position + Vector3(0, height, 0) + jitter
	label.scale = Vector3.ONE * 1.7
	var tween: Tween = label.create_tween()
	tween.tween_property(label, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y + FLOAT_RISE, FLOAT_SECONDS) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, FLOAT_SECONDS * 0.5).set_delay(FLOAT_SECONDS * 0.5)
	tween.tween_property(label, "outline_modulate:a", 0.0, FLOAT_SECONDS * 0.5).set_delay(FLOAT_SECONDS * 0.5)
	tween.chain().tween_callback(label.queue_free)


## The "-4" of a hit: small for an ordinary one, so that a fight stays
## readable, and at full size for a big one (a signature move, the hit
## that finishes someone).
static func damage_number(anchor: Node3D, amount: int, color: Color, is_big: bool, height: float = 1.6) -> void:
	float_text(anchor, "-%d" % amount, color, height, 1.0 if is_big else ORDINARY_NUMBER_SIZE)


## Icon pop-up above a unit: a picture with "+2" (or a red X for "you
## can't"). Replaces most in-world text so kids can read it at a glance.
static func icon_popup(anchor: Node3D, icon: Texture2D, text: String = "", color: Color = Color.WHITE,
		cross: bool = false, height: float = 2.4, offset_x: float = 0.0) -> void:
	if anchor == null or not anchor.is_inside_tree() or icon == null:
		return
	var scene_root: Node = anchor.get_tree().current_scene
	if scene_root == null:
		return
	var holder: Node3D = Node3D.new()
	scene_root.add_child(holder)
	holder.global_position = anchor.global_position + Vector3(offset_x, height, 0)
	holder.add_child(popup_sprite(icon))
	if cross:
		var x: Label3D = Label3D.new()
		x.text = "X"
		x.font = bold_font()
		x.font_size = 96
		x.pixel_size = 0.008
		x.modulate = Color(1.0, 0.2, 0.15)
		x.outline_size = 16
		x.outline_modulate = Color(0.1, 0.02, 0.02)
		x.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		x.no_depth_test = true
		x.render_priority = 22
		x.outline_render_priority = 21
		holder.add_child(x)
	if text != "":
		var label: Label3D = Label3D.new()
		label.text = text
		label.font = bold_font()
		label.font_size = 60
		label.pixel_size = 0.009
		label.modulate = color
		label.outline_size = 14
		label.outline_modulate = Color(0.05, 0.03, 0.02)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.render_priority = 22
		label.outline_render_priority = 21
		label.position = Vector3(0.62, 0, 0)
		holder.add_child(label)
	holder.scale = Vector3.ONE * 0.4
	var tween: Tween = holder.create_tween()
	tween.tween_property(holder, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(holder, "global_position:y", holder.global_position.y + 0.8, 1.0).set_ease(Tween.EASE_OUT)
	tween.tween_property(holder, "scale", Vector3.ONE * 0.01, 0.2)
	tween.tween_callback(holder.queue_free)


## The picture of an icon_popup.
static func popup_sprite(picture: Texture2D) -> Sprite3D:
	var sprite: Sprite3D = Sprite3D.new()
	sprite.texture = picture
	sprite.pixel_size = 0.0075
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.no_depth_test = true
	sprite.render_priority = 20
	sprite.shaded = false
	return sprite


static func icon(name: String) -> Texture2D:
	var path: String = "res://assets/icons/%s.png" % name
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func _get_flash_material(color: Color) -> StandardMaterial3D:
	if not _flash_materials.has(color):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = color
		_flash_materials[color] = material
	return _flash_materials[color]


static func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	for child in node.get_children():
		# Skip effect cards (flames): a flash would fill the whole quad.
		if child is MeshInstance3D and child.get_meta(&"stylized", "") != "skip":
			out.append(child)
		_collect_meshes(child, out)


# --- Particle bursts --------------------------------------------------------

## kind -> [amount, lifetime, color_start, color_end, speed, gravity_y,
##          size, additive, spread_degrees]
const BURSTS: Dictionary = {
	&"hit": [14, 0.35, Color(1, 0.98, 0.75), Color(1, 0.55, 0.15, 0), 5.0, -4.0, 0.16, true, 180.0],
	&"dust": [16, 0.8, Color(0.75, 0.62, 0.45, 0.8), Color(0.6, 0.5, 0.4, 0), 1.6, 0.4, 0.5, false, 90.0],
	&"wood": [14, 0.7, Color(0.72, 0.48, 0.25), Color(0.5, 0.32, 0.16, 0), 3.5, -9.0, 0.14, false, 60.0],
	&"stone": [14, 0.7, Color(0.8, 0.8, 0.85), Color(0.5, 0.5, 0.55, 0), 3.5, -9.0, 0.13, false, 60.0],
	&"berries": [12, 0.8, Color(0.95, 0.25, 0.35), Color(0.6, 0.1, 0.2, 0), 2.8, -7.0, 0.13, false, 60.0],
	&"build_done": [26, 0.9, Color(1, 0.92, 0.55), Color(1, 0.75, 0.3, 0), 3.2, -1.5, 0.15, true, 180.0],
	&"heal": [18, 1.0, Color(0.55, 1.0, 0.55), Color(0.3, 1.0, 0.6, 0), 1.0, 2.5, 0.16, true, 40.0],
	&"level_up": [48, 1.4, Color(1.0, 0.9, 0.45), Color(1.0, 0.7, 0.2, 0), 1.6, 3.5, 0.2, true, 25.0],
	&"shadow_death": [26, 1.0, Color(0.55, 0.2, 0.8, 0.9), Color(0.1, 0.0, 0.2, 0), 1.8, 1.5, 0.6, false, 70.0],
	&"shadow_spawn": [30, 1.3, Color(0.35, 0.1, 0.55, 0.9), Color(0.05, 0.0, 0.1, 0), 1.2, 2.0, 0.6, false, 25.0],
	&"build": [22, 0.9, Color(0.8, 0.68, 0.5, 0.85), Color(0.65, 0.55, 0.45, 0), 2.4, 0.3, 0.55, false, 85.0],
	&"sparkle": [10, 0.7, Color(1.0, 0.95, 0.7), Color(1.0, 0.8, 0.3, 0), 1.5, 1.0, 0.12, true, 60.0],
	&"repair": [14, 0.6, Color(0.9, 0.75, 0.45), Color(0.6, 1.0, 0.6, 0), 3.0, -6.0, 0.12, false, 70.0],
	&"clay": [14, 0.7, Color(0.85, 0.5, 0.3), Color(0.6, 0.3, 0.18, 0), 3.0, -9.0, 0.13, false, 60.0],
	&"scrap": [12, 0.6, Color(0.7, 0.72, 0.78), Color(0.6, 0.35, 0.2, 0), 3.5, -9.0, 0.1, false, 70.0],
	&"shard": [16, 0.9, Color(0.6, 1.0, 1.0), Color(0.5, 0.4, 1.0, 0), 2.0, 2.0, 0.14, true, 60.0],
	&"bramble_spawn": [34, 1.4, Color(0.45, 0.35, 0.22, 0.9), Color(0.3, 0.45, 0.15, 0), 2.2, -3.0, 0.5, false, 50.0],
	&"step_dust": [5, 0.5, Color(0.78, 0.68, 0.52, 0.5), Color(0.7, 0.62, 0.5, 0), 0.8, 0.5, 0.2, false, 70.0],
	&"step_thud": [12, 0.8, Color(0.62, 0.52, 0.38, 0.65), Color(0.55, 0.48, 0.38, 0), 1.6, 0.3, 0.4, false, 85.0],
	&"gremlin_spawn": [26, 1.1, Color(0.7, 0.35, 0.85, 0.9), Color(0.95, 0.9, 0.7, 0), 1.6, 1.5, 0.35, false, 60.0],
	&"gremlin_death": [24, 0.9, Color(0.95, 0.9, 0.75), Color(0.6, 0.25, 0.7, 0), 2.6, -1.0, 0.25, false, 90.0],
	&"bramble_slam": [28, 0.9, Color(0.66, 0.52, 0.34, 0.85), Color(0.45, 0.36, 0.22, 0), 3.4, -5.0, 0.3, false, 85.0],
	&"bramble_death": [30, 1.2, Color(0.45, 0.7, 0.22), Color(0.85, 0.5, 0.18, 0), 3.2, -4.0, 0.2, false, 80.0],
	&"moon_eater_rise": [60, 2.2, Color(0.3, 0.12, 0.5, 0.9), Color(0.05, 0.0, 0.12, 0), 3.0, -2.0, 1.1, false, 45.0],
	&"moon_eater_stomp": [48, 1.1, Color(0.62, 0.5, 0.4, 0.85), Color(0.4, 0.2, 0.55, 0), 5.0, -6.0, 0.7, false, 88.0],
	&"moon_eater_sweep": [30, 0.8, Color(0.45, 0.25, 0.7, 0.8), Color(0.2, 0.05, 0.3, 0), 4.0, -3.0, 0.6, false, 70.0],
	&"moon_eater_summon": [50, 1.6, Color(0.55, 0.3, 0.95, 0.9), Color(0.15, 0.0, 0.3, 0), 3.5, 1.0, 0.6, true, 180.0],
	&"moon_eater_sigh": [90, 3.0, Color(0.75, 0.85, 1.0), Color(0.6, 0.7, 1.0, 0), 4.0, 3.5, 0.35, true, 25.0],
}

## Bursts that are purely visual (footsteps): no AudioLibrary sound.
const SILENT_BURSTS: Array[StringName] = [&"step_dust", &"step_thud", &"build_done"]

static var _soft_texture: Texture2D = null
static var _burst_materials: Dictionary = {}  # additive(bool) -> material


## One-shot particle burst at a world position. Safe to call from
## anywhere; does nothing outside the scene tree or for unknown kinds.
static func burst(kind: StringName, position: Vector3) -> void:
	# Every burst kind has a matching sound (AudioLibrary), so feedback
	# is always seen and heard together.
	AudioManager.play_sfx(kind, position)
	if not BURSTS.has(kind):
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var spec: Array = BURSTS[kind]
	var particles: CPUParticles3D = CPUParticles3D.new()
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.amount = spec[0]
	particles.lifetime = spec[1]
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, spec[2])
	ramp.set_color(1, spec[3])
	particles.color_ramp = ramp
	particles.direction = Vector3.UP
	particles.spread = spec[8]
	particles.initial_velocity_min = float(spec[4]) * 0.5
	particles.initial_velocity_max = float(spec[4])
	particles.gravity = Vector3(0, spec[5], 0)
	particles.damping_min = 1.0
	particles.damping_max = 2.0
	particles.scale_amount_min = float(spec[6]) * 0.6
	particles.scale_amount_max = float(spec[6])
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0, 0.6))
	curve.add_point(Vector2(0.25, 1.0))
	curve.add_point(Vector2(1, 0.2))
	particles.scale_amount_curve = curve
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _get_burst_material(spec[7])
	particles.mesh = quad
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tree.current_scene.add_child(particles)
	particles.global_position = position
	particles.emitting = true
	tree.create_timer(float(spec[1]) + 0.5, false).timeout.connect(particles.queue_free)


## Soft round sprite shared by every particle effect.
static func soft_texture() -> Texture2D:
	if _soft_texture == null:
		var gradient: Gradient = Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		gradient.add_point(0.45, Color(1, 1, 1, 0.8))
		var texture: GradientTexture2D = GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 64
		texture.height = 64
		_soft_texture = texture
	return _soft_texture


## Billboard particle material: soft sprite tinted by the color ramp.
static func particle_material(additive: bool) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Without this the particle scale is dropped and every sprite is 1 m wide.
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = soft_texture()
	material.disable_receive_shadows = true
	return material


## Glowing stars that appear anywhere within `radius` of the node and
## fade out, on and on. The caller adds it, and sets their size and any
## drift.
static func star_particles(color: Color, amount: int, lifetime: float, radius: float) -> CPUParticles3D:
	var stars: CPUParticles3D = CPUParticles3D.new()
	stars.amount = amount
	stars.lifetime = lifetime
	stars.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	stars.emission_sphere_radius = radius
	stars.gravity = Vector3.ZERO
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color, 0.0))
	stars.color_ramp = ramp
	var quad: QuadMesh = QuadMesh.new()
	quad.material = _get_burst_material(true)
	stars.mesh = quad
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stars.set_meta(&"stylized", "skip")
	return stars


## A glowing ring flat on the ground, drawn over grass and mobs' smoke;
## the caller places it. Its material is its own, so it can be faded. Keep
## it thin and faint, so it does not hide the fighters: only the rings that
## warn of a hit (Telegraph) are bold.
static func ground_ring(radius: float, width: float, color: Color) -> MeshInstance3D:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = radius - width
	torus.outer_radius = radius
	torus.rings = 40
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material.no_depth_test = true
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.set_meta(&"stylized", "skip")
	ring.scale.y = 0.05
	return ring


static func _get_burst_material(additive: bool) -> StandardMaterial3D:
	if not _burst_materials.has(additive):
		_burst_materials[additive] = particle_material(additive)
	return _burst_materials[additive]


## Adds camera shake (0..1). The active camera rig decays it.
static func shake(amount: float) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var rig: Node = tree.get_first_node_in_group("camera_rig")
	if rig != null and rig.has_method("add_trauma"):
		rig.add_trauma(amount)
