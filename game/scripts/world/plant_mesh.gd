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


## A small round leaf with a blunt tip, for a plant with many: three flat
## triangles, one side a shade darker, all of one normal.
func leaflet(base: Vector3, along: Vector3, across: Vector3, length: float, width: float, foot: Color, tip: Color,
		round_normal: Vector3, sway: float, gold: float) -> void:
	var up: Vector3 = along.cross(across).normalized()
	if up.dot(round_normal) < 0.0:
		up = -up
	var sunk: Vector3 = -up * width * 0.14
	var middle: Color = foot.lerp(tip, 0.7)
	var corners: Array = [[base, foot, 0.0], [base + along * length * 0.45 + across * width * 0.5 + sunk, middle * 1.08, gold],
		[base + along * length * 0.93 + across * width * 0.24, tip * 1.08, gold],
		[base + along * length + -across * width * 0.16, tip * 0.96, gold],
		[base + along * length * 0.5 - across * width * 0.5 + sunk, middle * 0.86, gold]]
	for corner: int in [0, 1, 2, 0, 2, 3, 0, 3, 4]:
		vertex(corners[corner][0], round_normal, corners[corner][1], sway, corners[corner][2])


## A flower head of `petals` petals, turned to face `up`, its heart a
## shallow cone.
func blossom(at: Vector3, up: Vector3, radius: float, petals: int, petal: Color, heart: Color, sway: float, turn: float = 0.0) -> void:
	var x: Vector3 = up.cross(Vector3(0.3, 0, 1)).normalized()
	var z: Vector3 = x.cross(up)
	var half_width: float = radius * (2.1 / petals) * (1.4 if petals < 7 else 1.1)
	for k in petals:
		var angle: float = TAU * k / petals + turn
		var out: Vector3 = x * cos(angle) + z * sin(angle)
		var across: Vector3 = up.cross(out)
		var foot: Vector3 = at + out * radius * 0.12
		var wide: Vector3 = at + out * radius * 0.68 + up * radius * 0.12
		var shade: Color = petal * (1.0 if k % 2 == 0 else 0.92)
		for v: Array in [[foot, 0.8], [wide - across * half_width, 1.0], [wide + across * half_width, 1.0],
				[wide - across * half_width, 1.0], [at + out * radius, 1.0], [wide + across * half_width, 1.0]]:
			vertex(v[0], Vector3.UP, shade * float(v[1]), sway)
	for k in 4:
		var from: float = TAU * k / 4
		var to: float = TAU * (k + 1) / 4
		vertex(at + up * radius * 0.28, Vector3.UP, heart, sway)
		vertex(at + (x * cos(from) + z * sin(from)) * radius * 0.34 + up * radius * 0.1, Vector3.UP, heart * 0.75, sway)
		vertex(at + (x * cos(to) + z * sin(to)) * radius * 0.34 + up * radius * 0.1, Vector3.UP, heart * 0.75, sway)


## A shape turned round its upright axis on a `foot`: `outline` (radius,
## height) from the bottom up, ending or starting in a point where the
## radius is 0. `paint` lays each corner: func(place: Vector3, out: Vector3,
## ring: int, strip: int, side: int), with the way out from the axis, the
## corner's ring, and the strip (the ring below it) and side it is part of.
static func turn(foot: Vector3, sides: int, outline: Array, size: float, paint: Callable) -> void:
	for strip in outline.size() - 1:
		var corners: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]
		if outline[strip + 1].x <= 0.0:
			corners = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0)]
		elif outline[strip].x <= 0.0:
			corners = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]
		for side in sides:
			for corner in corners:
				var angle: float = TAU * (side + corner.x) / sides
				var out: Vector3 = Vector3(cos(angle), 0, sin(angle))
				var at: Vector2 = outline[strip + corner.y]
				paint.call(foot + (out * at.x + Vector3(0, at.y, 0)) * size, out, strip + corner.y, strip, side)
