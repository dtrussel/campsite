class_name ToolLook
extends BoneAttachment3D

## ToolLook
##
## What a hero's tool tiers look like: a set of add-ons over the tool in
## the right hand, of which only the owned tier's shows (CharacterVisual
## makes one the first time a tier is shown). `looks` is the hero's
## <hero>_tiers.glb (art/characters/tool_tiers.py, HeroDefinition.
## tier_looks): a painted mesh "Tier<n>" per tier, whole in itself, and
## its unlit "Tier<n>_Glow".

const GLOW_SHADER: Shader = preload("res://shaders/tool_glow.gdshader")

## The tier shown (0: only the tool the hero starts with).
var tier: int = 0

var _looks: Node3D = null

static var _glow: ShaderMaterial = null


## Hangs `looks` on `bone` of `skeleton`, dressed in the Stylize `style`.
static func attach(skeleton: Skeleton3D, bone: String, looks: PackedScene, style: String) -> ToolLook:
	var index: int = skeleton.find_bone(bone)
	if index == -1:
		return null
	var look: ToolLook = ToolLook.new()
	look.name = &"ToolLook"
	look.bone_name = bone
	skeleton.add_child(look)
	look._looks = looks.instantiate() as Node3D
	# The meshes are left where the tool is in the rig's rest pose.
	look._looks.transform = skeleton.get_bone_global_rest(index).affine_inverse()
	look.add_child(look._looks)
	for mesh: MeshInstance3D in look._looks.find_children("*", "MeshInstance3D", true, false):
		if mesh.name.ends_with("_Glow"):
			mesh.set_surface_override_material(0, glow_material())
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			Stylize.apply_mesh(mesh, style)
	look.show_tier(0)
	return look


## The embers' and crystals' material, shared by every tool.
static func glow_material() -> ShaderMaterial:
	if _glow == null:
		_glow = ShaderMaterial.new()
		_glow.shader = GLOW_SHADER
	return _glow


## The name of tier `n`'s painted mesh.
static func mesh_name(n: int) -> String:
	return "Tier%d" % n


func show_tier(n: int) -> void:
	tier = n
	for mesh: MeshInstance3D in _looks.find_children("*", "MeshInstance3D", true, false):
		mesh.visible = n > 0 and String(mesh.name).trim_suffix("_Glow") == mesh_name(n)
