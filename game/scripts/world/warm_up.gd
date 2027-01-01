class_name WarmUp
extends Node3D

## WarmUp
##
## Gets everything a run can show ready behind the loading screen: the
## scenes to load (scene_paths), then each mob kind, building, torch and
## effect put in front of the camera for a frame (show_all), so the
## graphics driver prepares it now and not in the middle of a night. The
## things shown are for looks only: no scripts of their own, no sound, no
## groups. The run waits meanwhile, paused under the controls overlay.

const MOBS_DIR: String = "res://resources/mobs"
## How far in front of the camera things stand, in metres.
const DISTANCE: float = 9.0
## Any painted texture: a shader is prepared again for its first real one.
const PAINTING: Texture2D = preload("res://assets/custom/fence_fence_paint.png")
## How much farther no lamp or fire of the camp reaches.
const OUT_OF_LIGHT: float = 16.0

## The effects' materials. Godot drops a prepared material when the last
## one of its kind goes, and would prepare it again at the next push mark
## or ground ring; so one of each is kept.
static var _kept: Array[Material] = []

## 0 to 1.
var progress: float = 0.0


## The kinds of mob a run can bring: all, but the boss only where it comes.
static func mobs_of(run: RunConfig) -> Array[MobDefinition]:
	var out: Array[MobDefinition] = []
	for loaded in DefinitionLoader.load_all(MOBS_DIR):
		var mob: MobDefinition = loaded as MobDefinition
		if mob != null and (not mob.is_boss or run.has_moon_eater()):
			out.append(mob)
	return out


## The scenes to have loaded by then, besides the camp's own. Buildings
## are loaded with the game (BuildManager).
static func scene_paths(run: RunConfig) -> Array[String]:
	var out: Array[String] = run.campsite().scene_paths()
	for mob in mobs_of(run):
		out.append(mob.scene_path)
	return out


## Shows everything `run` needs once; done when progress is 1. Call
## with the camp open and this in the tree.
func show_all(run: RunConfig) -> void:
	var makers: Array[Callable] = [_effects, _buildings]
	for mob in mobs_of(run):
		makers.append(_look_of.bind(mob.get_scene()))
	var lamp: OmniLight3D = OmniLight3D.new()
	add_child(lamp)
	for i in makers.size():
		_stand_before_camera()
		var shown: Array[Node3D] = []
		# By a lamp and out of any light: each is prepared on its own.
		for place in [Vector3.ZERO, Vector3.FORWARD * OUT_OF_LIGHT]:
			var look: Node3D = makers[i].call() as Node3D
			look.position = place
			add_child(look)
			Fx.flash(look)
			shown.append(look)
		await get_tree().process_frame  # drawn at the end of this frame
		for look in shown:
			look.free()
		progress = float(i + 1) / makers.size()


func _stand_before_camera() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		global_transform = camera.global_transform.translated_local(Vector3.FORWARD * DISTANCE)


## A mob or building without its script: only how it looks.
func _look_of(scene: PackedScene) -> Node3D:
	var look: Node3D = scene.instantiate() as Node3D
	look.set_script(null)
	look.set_meta(&"build_ghost", true)  # keeps a Glow Lantern's light inert
	var body: CollisionObject3D = look as CollisionObject3D
	if body != null:
		body.collision_layer = 0
		body.collision_mask = 0
	var fire: Node = look.get_node_or_null("Fire")
	if fire != null:
		fire.set("crackle", false)
	return look


func _buildings() -> Node3D:
	var all: Node3D = Node3D.new()
	# Unlocked or not: a badge can open one mid-run, and a run keeps those it has.
	for building in BuildManager.get_all_definitions():
		all.add_child(_look_of(building.get_scene()))
	all.add_child(_look_of(Torch.SCENE))
	for rank in range(2, BaseCore.MAX_RANK + 1):
		all.add_child(BaseCore.look_of(rank))
	return all


## The effects made in code. Those that share a kind of material with one
## of these, or with the camp or a mob, need no turn of their own.
func _effects() -> Node3D:
	var materials: Array[Material] = [
		Fx.particle_material(true), Fx.particle_material(false),
		PointerCommands.marker_material(Color.WHITE), BuildGhost.make_material(Color.WHITE),
		ToolLook.glow_material(),
	]
	var all: Node3D = Node3D.new()
	all.add_child(Fx.ground_ring(1.0, 0.1, Color.WHITE))
	all.add_child(Fx.popup_sprite(Fx.icon("berries")))
	all.add_child(PushMark.new())  # with its Telegraph
	all.add_child(StarShot.new())
	var patch: StandardMaterial3D = StandardMaterial3D.new()  # a blueprint's ground
	patch.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	patch.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materials.append(patch)
	# A plain colour in the house look: a blueprint's stakes, rope and pile.
	var stake: MeshInstance3D = MeshInstance3D.new()
	stake.mesh = BoxMesh.new()
	(stake.mesh as BoxMesh).material = StandardMaterial3D.new()
	Stylize.apply_mesh(stake, "prop")
	all.add_child(stake)
	for shader in [SiteLook.BUILD_SHADER, SiteLook.GHOST_SHADER, PointerCommands.RIM_SHADER]:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("albedo_texture", PAINTING)
		materials.append(material)
	for material in materials:
		var box: MeshInstance3D = MeshInstance3D.new()
		box.mesh = BoxMesh.new()
		box.material_override = material
		box.set_meta(&"stylized", "skip")
		all.add_child(box)
	all.ready.connect(_keep_materials.bind(all))
	return all


func _keep_materials(root: Node) -> void:
	_kept.clear()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.material_override != null:
			_kept.append(mesh.material_override)
		elif mesh.mesh.surface_get_material(0) != null:
			_kept.append(mesh.mesh.surface_get_material(0))
