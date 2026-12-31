class_name PushWarning
extends Control

## PushWarning
##
## The HUD's warning of a push: a badge at the edge of the screen toward
## each side it comes from (or over the place itself when that is in
## view), and a PushMark there in the world. It goes when the push
## starts.

const _BADGE_RADIUS: float = 27.0
## How far the badges keep from the screen's edges: clear of the panels in
## the top corners and the hero bar below.
const _INSET_SIDE: float = 58.0
const _INSET_TOP: float = 130.0
const _INSET_BOTTOM: float = 165.0
## A badge for the top edge goes up beside the clock strip, this far from
## the middle: under the strip it would cover the banner and the hero.
const _TOP_GAP: Vector2 = Vector2(255.0, 58.0)
## The farthest any part of a badge is from its middle (its pointer).
const BADGE_REACH: float = 52.0
const _ICON: Texture2D = preload("res://assets/icons/portrait_imp.png")

var _points: Array[Vector3] = []
var _seconds_left: float = 0.0
var _age: float = 0.0
var _marks: Array[PushMark] = []
## Plates near the bottom of the screen that a badge rises above.
var _plates: Array[Control] = []


## A warning of a push from `points` that starts in `seconds`, its
## badges kept above `plates` while they show.
static func make(points: Array[Vector3], seconds: float, plates: Array[Control] = []) -> PushWarning:
	var warning: PushWarning = PushWarning.new()
	warning._points = points
	warning._seconds_left = seconds
	warning._plates = plates
	return warning


func _ready() -> void:
	UiKit.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for point in _points:
		_marks.append(PushMark.show_at(get_tree().current_scene, point, _seconds_left))


func _exit_tree() -> void:
	for mark in _marks:
		if is_instance_valid(mark):
			mark.queue_free()


func _process(delta: float) -> void:
	_age += delta
	_seconds_left -= delta
	if _seconds_left <= 0.0:
		queue_free()
		return
	queue_redraw()


## Where each side's badge is on the screen, in the order of the points.
func spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for point in _points:
		out.append(_spot(point))
	return out


func _draw() -> void:
	for point in _points:
		_draw_badge(self, _spot(point), _toward(point), _BADGE_RADIUS * (1.0 + 0.1 * sin(_age * TAU * 1.5)))


func _badge_area() -> Rect2:
	return Rect2(_INSET_SIDE, _INSET_TOP, size.x - _INSET_SIDE * 2.0, size.y - _INSET_TOP - _INSET_BOTTOM)


func _spot(point: Vector3) -> Vector2:
	var spot: Vector2 = _spot_on_edge_or_place(point)
	for plate in _plates:
		# The banner is one of them only while it shows low.
		if plate.get_global_rect().get_center().y < size.y * 0.5:
			continue
		if plate.is_visible_in_tree() and plate.get_global_rect().grow(BADGE_REACH).has_point(spot):
			spot.y = plate.get_global_rect().position.y - BADGE_REACH - 4.0
	return spot


func _spot_on_edge_or_place(point: Vector3) -> Vector2:
	var area: Rect2 = _badge_area()
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return area.get_center()
	if not camera.is_position_behind(point):
		var on_screen: Vector2 = camera.unproject_position(point)
		if area.has_point(on_screen):
			return on_screen
	# From the middle out to the area's edge.
	var way: Vector2 = _toward(point)
	var half: Vector2 = area.size * 0.5
	var to_side: float = half.x / maxf(absf(way.x), 0.001)
	var to_end: float = half.y / maxf(absf(way.y), 0.001)
	if way.y < 0.0 and to_end < to_side:
		return Vector2(size.x * 0.5 + (_TOP_GAP.x if way.x >= 0.0 else -_TOP_GAP.x), _TOP_GAP.y)
	var reach: float = minf(to_side, to_end)
	return area.get_center() + way * reach


## The way to `point` on the screen, from what the camera looks at. The
## camera is north-up, so east is right and south is down.
func _toward(point: Vector3) -> Vector2:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return Vector2.UP
	var looks_at: Variant = Plane.PLANE_XZ.intersects_ray(camera.global_position, -camera.global_basis.z)
	var from: Vector3 = looks_at if looks_at != null else camera.global_position
	var way: Vector2 = Vector2(point.x - from.x, point.z - from.z)
	return way.normalized() if way.length() > 0.01 else Vector2.UP


## A badge at `at` on `canvas`, pointing `way`.
static func _draw_badge(canvas: Control, at: Vector2, way: Vector2, radius: float) -> void:
	var side: Vector2 = way.orthogonal()
	var color: Color = Color(Telegraph.COLOR, 1.0)
	var pointer: PackedVector2Array = PackedVector2Array([
		at + way * radius * 1.75, at + way * radius * 0.6 + side * radius * 0.85, at + way * radius * 0.6 - side * radius * 0.85])
	var outline: PackedVector2Array = pointer.duplicate()
	outline.append(pointer[0])
	canvas.draw_polyline(outline, UiKit.COLOR_INK, 6.0, true)
	canvas.draw_circle(at, radius + 3.0, UiKit.COLOR_INK)
	canvas.draw_colored_polygon(pointer, color)
	canvas.draw_circle(at, radius, color)
	canvas.draw_circle(at, radius - 5.0, UiKit.COLOR_INK)
	var icon: Vector2 = Vector2.ONE * (radius - 5.0) * 1.7
	canvas.draw_texture_rect(_ICON, Rect2(at - icon * 0.5, icon), false)


## The badge as a still picture, for the help screen.
class Picture extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(76, 60)

	func _draw() -> void:
		PushWarning._draw_badge(self, Vector2(48, 30), Vector2.LEFT, 24.0)
