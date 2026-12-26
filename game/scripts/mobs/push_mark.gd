class_name PushMark
extends Node3D

## PushMark
##
## Marks in the world the side a push is about to come from: a ring that
## fills as its mobs get closer, under a column of light tall enough to
## see over the trees. It goes when they come.

const GROUP: StringName = &"push_marks"
const RADIUS: float = 2.4
const BEAM_HEIGHT: float = 6.0

var _seconds: float = 5.0


static func show_at(parent: Node, point: Vector3, seconds: float) -> PushMark:
	var mark: PushMark = PushMark.new()
	mark._seconds = seconds
	parent.add_child(mark)
	mark.global_position = Vector3(point.x, 0.0, point.z)
	return mark


func _ready() -> void:
	add_to_group(GROUP)
	Telegraph.show_at(self, Vector3.ZERO, RADIUS, _seconds)
	var glow: OmniLight3D = OmniLight3D.new()
	glow.light_color = Telegraph.COLOR
	glow.light_energy = 2.0
	glow.omni_range = RADIUS * 2.5
	glow.shadow_enabled = false
	glow.position.y = 1.2
	add_child(glow)
	var beam: MeshInstance3D = _beam()
	add_child(beam)
	var pulse: Tween = create_tween().set_loops()
	pulse.tween_property(beam, "transparency", 0.55, 0.4).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(beam, "transparency", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	create_tween().tween_callback(queue_free).set_delay(_seconds)


## An open column that fades out toward its top.
func _beam() -> MeshInstance3D:
	var fade: Gradient = Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.45)])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = fade
	texture.fill_to = Vector2(0, 1)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(Telegraph.COLOR, 1.0)
	material.albedo_texture = texture
	material.uv1_scale = Vector3(1, 2, 1)  # a cylinder's side is the top half of its UVs
	var column: CylinderMesh = CylinderMesh.new()
	column.top_radius = RADIUS * 0.55
	column.bottom_radius = RADIUS * 0.55
	column.height = BEAM_HEIGHT
	column.cap_top = false
	column.cap_bottom = false
	var beam: MeshInstance3D = MeshInstance3D.new()
	beam.mesh = column
	beam.material_override = material
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position.y = BEAM_HEIGHT * 0.5
	return beam
