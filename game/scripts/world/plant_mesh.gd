class_name PlantMesh
extends RefCounted

## PlantMesh
##
## Builds a plant out of broad folded leaves, painted in vertex colours
## for plant.gdshader. UV.x is how far a vertex sways, UV.y how much sun
## gold it takes.

var _st: SurfaceTool = SurfaceTool.new()


func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func commit() -> ArrayMesh:
	return _st.commit()


func vertex(p: Vector3, normal: Vector3, colour: Color, sway: float = 0.0, gold: float = 0.0) -> void:
	_st.set_normal(normal)
	_st.set_color(colour)
	_st.set_uv(Vector2(sway, gold))
	_st.add_vertex(p)


## A leaf from `base` along `along`, folded down its middle: one half a
## shade darker, dark at the foot, widest at `belly` of its length. Four
## triangles. `round_normal` is the whole plant's there; `sway` is that of
## the leaf's foot and tip.
func leaf(base: Vector3, along: Vector3, across: Vector3, length: float, width: float, droop: float, foot: Color, tip: Color,
		round_normal: Vector3, sway: Vector2, gold: float, fold: float = 0.12, belly: float = 0.45) -> void:
	var up: Vector3 = along.cross(across).normalized()
	if up.dot(round_normal) < 0.0:
		up = -up
	var end: Vector3 = base + along * length - Vector3(0, droop * length, 0)
	var mid: Vector3 = base + along * length * belly - Vector3(0, droop * length * 0.25, 0) - up * fold * width
	var left: Vector3 = mid + across * width * 0.5 + up * fold * width * 2.0
	var right: Vector3 = mid - across * width * 0.5 + up * fold * width * 2.0
	var middle: Color = foot.lerp(tip, 0.6)
	var mid_sway: float = lerpf(sway.x, sway.y, belly)
	for half: Array in [[left, 1.07], [right, 0.9]]:
		var side: Vector3 = half[0]
		var shade: float = half[1]
		vertex(base, round_normal, foot * shade, sway.x)
		vertex(side, round_normal, middle * shade, mid_sway, gold * 0.6)
		vertex(mid, round_normal, middle * shade * 0.94, mid_sway, gold * 0.4)
		vertex(side, round_normal, middle * shade, mid_sway, gold * 0.6)
		vertex(end, round_normal, tip * shade, sway.y, gold)
		vertex(mid, round_normal, middle * shade * 0.94, mid_sway, gold * 0.4)
