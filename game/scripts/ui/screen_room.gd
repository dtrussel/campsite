class_name ScreenRoom
extends RefCounted

## ScreenRoom
##
## Where on the screen there is room for a message: what must stay clear
## (the HUD's plates, the banner among them) and what should (the
## fighters). The HUD marks its plates; the banner and the speech bubbles
## ask here before they take a place. All rects are in screen pixels.
##
##   ScreenRoom.keep_clear(plate)
##   ScreenRoom.covered(rect, ScreenRoom.fighters(get_viewport()))

const PLATES: StringName = &"screen_plates"
## A fighter's height where its health bar does not tell, in metres.
const _FIGHTER_HEIGHT: float = 2.2
## The room above the health bar's middle that belongs to the bar, in metres.
const _BAR_ROOM: float = 0.1
## A fighter's width as a share of its height.
const _FIGHTER_WIDTH: float = 0.6


## Speech bubbles stay off `plate` while it is visible.
static func keep_clear(plate: Control) -> void:
	plate.add_to_group(PLATES)


## The places of the plates that show now.
static func plates(tree: SceneTree) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for node in tree.get_nodes_in_group(PLATES):
		var plate: Control = node as Control
		if plate != null and plate.is_visible_in_tree() and plate.get_global_rect().has_area():
			out.append(plate.get_global_rect())
	return out


## The places of the heroes and mobs in view, each from its feet to its
## health bar.
static func fighters(viewport: Viewport) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var camera: Camera3D = viewport.get_camera_3d()
	if camera == null:
		return out
	var screen: Rect2 = viewport.get_visible_rect()
	var bodies: Array[Node] = viewport.get_tree().get_nodes_in_group("mobs")
	bodies.append_array(Party.heroes())
	for node in bodies:
		var body: Node3D = node as Node3D
		if body == null or camera.is_position_behind(body.global_position):
			continue
		var feet: Vector2 = camera.unproject_position(body.global_position)
		var top: Vector2 = camera.unproject_position(body.global_position + Vector3.UP * _height_of(body))
		var half: float = absf(feet.y - top.y) * _FIGHTER_WIDTH * 0.5
		var rect: Rect2 = Rect2(top.x - half, top.y, half * 2.0, feet.y - top.y).abs()
		if rect.intersects(screen):
			out.append(rect)
	return out


## How much of `rect` lies over `others`, in square pixels.
static func covered(rect: Rect2, others: Array[Rect2]) -> float:
	var area: float = 0.0
	for other in others:
		area += rect.intersection(other).get_area()
	return area


static func _height_of(body: Node3D) -> float:
	for child in body.get_children():
		if child is HealthBar3D:
			return (child as HealthBar3D).position.y + _BAR_ROOM
	return _FIGHTER_HEIGHT
