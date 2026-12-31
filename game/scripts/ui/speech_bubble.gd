class_name SpeechBubble
extends Node3D

## SpeechBubble
##
## A sibling's bark over their head. The node itself is an
## anchor over the hero's head, above their health bar while it shows; the
## bubble is drawn on screen
## (a parchment card with an ink rim and a tail), following the anchor
## every frame, so it stays crisp and readable through the tilt-shift
## and at any zoom. It pops in, holds, then fades and frees itself.
## One bubble per hero: a new line replaces the one showing. It never
## lies over another bubble, the banner or the HUD's plates, and starts
## off the fighters where there is room, its tail toward the speaker.

const NODE_NAME: String = "SpeechBubble"
const FONT_SIZE: int = 19
const MAX_TEXT_WIDTH: float = 230.0
const TAIL: Vector2 = Vector2(18, 12)
## Gap between the health bar and the tail tip, in metres.
const ABOVE_BAR: float = 0.15
## The tail tip against the health bar's place while no bar shows.
const WITHOUT_BAR: float = -0.25
const FALLBACK_HEIGHT: float = 2.6
## How fast it makes room for a bar that appears, in metres a second.
const MAKE_ROOM_SPEED: float = 1.5
const FADE_SECONDS: float = 0.25
## Under the HUD and menus, over the world's post effects.
const LAYER: int = 0
## Space kept beyond the tail between a bubble and another, a plate or the
## screen's edge, in pixels.
const GAP: float = 4.0
## Covering a fighter by this many square pixels is as bad as standing a
## pixel further from the speaker; covering a plate or another bubble is
## worse than any distance.
const _FIGHTER_AREA_PER_PIXEL: float = 20.0
const _BLOCKED_COST: float = 1000.0
## No place chosen yet.
const _UNPLACED: Vector2 = Vector2.INF

## Bubbles on screen, oldest first: a newer one makes way.
static var _showing: Array[SpeechBubble] = []
## The frame the bubbles were last placed in.
static var _placed_frame: int = -1
## The plates and the bubbles placed so far, and what the bubble being
## placed keeps off. Kept from frame to frame: they are filled in each.
static var _blocked: Array[Rect2] = []
static var _kept_off: Array[Rect2] = []

var text: String = ""
var _layer: CanvasLayer = null
var _card: Control = null
var _panel: PanelContainer = null
var _tail: Tail = null
## The card's top left corner from the anchor's place on the screen, kept
## until something is in the way, so the card does not jump about.
var _offset: Vector2 = _UNPLACED
var _tween: Tween = null


## Shows `line_text` over `speaker` for `seconds`, replacing their last
## bubble, and returns the new bubble.
static func say(speaker: Node3D, line_text: String, seconds: float = 2.5) -> SpeechBubble:
	var old: Node = speaker.get_node_or_null(NODE_NAME)
	if old != null:
		old.name = NODE_NAME + "Old"
		old.queue_free()
	var bubble: SpeechBubble = SpeechBubble.new()
	bubble.name = NODE_NAME
	bubble.text = line_text
	bubble.position = Vector3(0, _height_over(speaker), 0)
	speaker.add_child(bubble)
	bubble.show_for(seconds)
	return bubble


## The bubble over `speaker`, or null.
static func on(speaker: Node) -> SpeechBubble:
	return speaker.get_node_or_null(NODE_NAME) as SpeechBubble if speaker != null else null


static func _height_over(speaker: Node3D) -> float:
	for child in speaker.get_children():
		if child is HealthBar3D:
			return (child as HealthBar3D).position.y + (ABOVE_BAR if (child as HealthBar3D).visible else WITHOUT_BAR)
	return FALLBACK_HEIGHT


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = LAYER
	add_child(_layer)
	_card = Control.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = UiKit.flat_style(UiKit.COLOR_CANVAS, UiKit.COLOR_INK, 3, 12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 7
	style.shadow_color = Color(0, 0, 0, 0.3)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 2)
	_panel.add_theme_stylebox_override("panel", style)
	var label: Label = UiKit.label(text, FONT_SIZE, UiKit.COLOR_INK)
	label.add_theme_font_override("font", Fx.bold_font())
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font: Font = Fx.bold_font()
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x > MAX_TEXT_WIDTH:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = MAX_TEXT_WIDTH
	_panel.add_child(label)
	_card.add_child(_panel)
	_tail = Tail.new()
	_tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_tail)
	_layer.add_child(_card)
	_panel.reset_size()
	_panel.size = _panel.get_combined_minimum_size()
	_card.size = _panel.size
	# After the camera and the HUD have moved for this frame.
	process_priority = 100
	_place_all(0.0)


func _enter_tree() -> void:
	_showing.append(self)


func _exit_tree() -> void:
	_showing.erase(self)


func _process(delta: float) -> void:
	if _placed_frame != Engine.get_process_frames():
		_place_all(delta)


## Places every bubble, the oldest first, so that whichever moves this
## frame the rest know of it.
static func _place_all(delta: float) -> void:
	_placed_frame = Engine.get_process_frames()
	_blocked.clear()
	for bubble in _showing:
		if bubble._card == null or bubble.is_queued_for_deletion():
			continue
		if _blocked.is_empty():
			ScreenRoom.add_plates(bubble.get_tree(), _blocked)
		bubble.position.y = move_toward(bubble.position.y, _height_over(bubble.get_parent() as Node3D), MAKE_ROOM_SPEED * delta)
		bubble._place()
		if bubble._card.visible:
			_blocked.append(Rect2(bubble._card.position, bubble._card.size))


## Puts the card by the anchor's screen position, clear of `_blocked`.
func _place() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	_card.visible = camera != null and not camera.is_position_behind(global_position)
	if not _card.visible:
		return
	var tip: Vector2 = camera.unproject_position(global_position)
	var over_head: Vector2 = Vector2(-_card.size.x * 0.5, -_card.size.y - TAIL.y)
	var screen: Rect2 = get_viewport().get_visible_rect()
	if not Rect2(tip + over_head, _card.size).intersects(screen):
		# The speaker is out of view.
		_card.visible = false
		_offset = _UNPLACED
		return
	var margin: float = TAIL.y + GAP
	var room: Rect2 = screen.grow(-margin)
	_kept_off.clear()
	for rect in _blocked:
		_kept_off.append(rect.grow(margin))
	# Never over the speaker, nor their health bar.
	_kept_off.append(ScreenRoom.body_rect(camera, get_parent() as Node3D, position.y))
	if _offset == _UNPLACED or _blocked_area(Rect2(tip + _offset, _card.size), room, _kept_off) > 0.0:
		_offset = _find_room(tip + over_head, room) - tip
	_card.position = (tip + _offset).round()
	_tail.point_at(tip - _card.position, _card.size)
	_card.pivot_offset = _tail.position


## The best top left corner for the card: near `wanted`, inside `room`,
## clear of `_kept_off` and, where that is not far, off the fighters. The
## nearest free place always touches the edges of what is in the way, so
## only those are tried.
func _find_room(wanted: Vector2, room: Rect2) -> Vector2:
	var near: Rect2 = Rect2(wanted, _card.size).grow(maxf(_card.size.x, _card.size.y))
	var fighters: Array[Rect2] = ScreenRoom.fighters(get_viewport()).filter(func(rect: Rect2) -> bool:
		return rect.intersects(near))
	var last: Vector2 = (room.end - _card.size).max(room.position)
	var xs: Array[float] = [clampf(wanted.x, room.position.x, last.x)]
	var ys: Array[float] = [clampf(wanted.y, room.position.y, last.y)]
	for rect: Rect2 in _kept_off + fighters:
		for x: float in [rect.position.x - _card.size.x, rect.end.x]:
			if x >= room.position.x and x <= last.x:
				xs.append(x)
		for y: float in [rect.position.y - _card.size.y, rect.end.y]:
			if y >= room.position.y and y <= last.y:
				ys.append(y)
	var best: Vector2 = Vector2(xs[0], ys[0])
	var best_cost: float = INF
	for x in xs:
		for y in ys:
			var at: Vector2 = Vector2(x, y)
			var cost: float = at.distance_to(wanted)
			if cost >= best_cost:
				continue
			var rect: Rect2 = Rect2(at, _card.size)
			cost += _blocked_area(rect, room, _kept_off) * _BLOCKED_COST
			cost += ScreenRoom.covered(rect, fighters) / _FIGHTER_AREA_PER_PIXEL
			if cost < best_cost:
				best_cost = cost
				best = at
	return best


## How much of `rect` is out of `room` or over `kept_off`; under a pixel
## counts as none.
static func _blocked_area(rect: Rect2, room: Rect2, kept_off: Array[Rect2]) -> float:
	var inside: Rect2 = rect.grow(-0.5)
	return inside.get_area() - inside.intersection(room).get_area() + ScreenRoom.covered(inside, kept_off)


## Where its card and tail are on the screen (no area while they are not
## drawn).
func screen_rect() -> Rect2:
	if _card == null or not _card.visible:
		return Rect2()
	return Rect2(_card.position, _card.size).expand(_card.position + _tail.tip())


func show_for(seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_card.scale = Vector2.ONE * 0.6
	_card.modulate.a = 1.0
	_tween = create_tween()
	_tween.tween_property(_card, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(maxf(0.4, seconds))
	_tween.tween_property(_card, "modulate:a", 0.0, FADE_SECONDS)
	_tween.tween_callback(queue_free)


## The tail, drawn over the card's rim so the two join. It sits on the
## side of the card nearest the speaker, and leans toward them.
class Tail extends Control:
	## How far its tip leans at most, in pixels.
	const LEAN: float = 14.0
	## Clear of the card's round corners.
	const CORNER: float = 24.0

	var _lean: float = 0.0

	## Puts the tail on the edge of a card of `card` size, toward `target`
	## (both from the card's top left corner).
	func point_at(target: Vector2, card: Vector2) -> void:
		var out_by: Vector2 = Vector2(maxf(-target.x, target.x - card.x), maxf(-target.y, target.y - card.y))
		var along: Vector2 = target.clamp(Vector2.ONE * CORNER, card - Vector2.ONE * CORNER)
		if out_by.y >= 0.0 or out_by.y >= out_by.x:
			var below: bool = target.y > card.y * 0.5
			position = Vector2(along.x, card.y if below else 0.0)
			rotation = 0.0 if below else PI
		else:
			var right: bool = target.x > card.x * 0.5
			position = Vector2(card.x if right else 0.0, card.y * 0.5)
			rotation = -PI * 0.5 if right else PI * 0.5
		var lean: float = clampf((target - position).rotated(-rotation).x, -LEAN, LEAN)
		if not is_equal_approx(lean, _lean):
			_lean = lean
			queue_redraw()

	## The tip, from the card's top left corner.
	func tip() -> Vector2:
		return position + Vector2(_lean, SpeechBubble.TAIL.y).rotated(rotation)

	func _draw() -> void:
		var half: float = SpeechBubble.TAIL.x * 0.5
		var depth: float = SpeechBubble.TAIL.y
		draw_colored_polygon(PackedVector2Array([Vector2(-half - 3, -3), Vector2(half + 3, -3), Vector2(_lean, depth + 2)]), UiKit.COLOR_INK)
		draw_colored_polygon(PackedVector2Array([Vector2(-half, -4), Vector2(half, -4), Vector2(_lean, depth - 2)]), UiKit.COLOR_CANVAS)
