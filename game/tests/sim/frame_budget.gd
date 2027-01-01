extends Node

## Holds what a frame draws to a budget: draw calls and triangles for the
## camp by day, and by night with a full field of mobs, on each graphics
## quality, and for the four groves by day and night. Counts, not
## milliseconds, so any machine gives the same answer. Also checks that
## GroundPaint has painted the ground, and paints it anew for another
## campsite, that grass makes way for a
## building and that buttons keep their text whole when the window changes
## size (headless, the letters do not change with it). Needs a renderer
## but no graphics card, and a 1280x720 window (mesh detail follows it):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
##     --resolution 1280x720 --fixed-fps 60 res://tests/sim/frame_budget.tscn
## `-- lakeshore` after it measures that campsite instead of Hollow Wood.
## Over budget on purpose? Raise the number here and say why in the commit.
## Exits 1 when a view is over or a check fails.

## view -> the most draw calls and triangles; about 5% over what it draws.
const BUDGET: Dictionary = {
	"day high": [570, 1150000],
	"day medium": [445, 685000],
	"day low": [312, 316000],
	"night high": [680, 1460000],
	"night medium": [565, 1075000],
	"night low": [420, 540000],
}
const MOBS: int = 14
## Lit round the campfire for one more look at the camp by night.
const BIG_LANTERNS: int = 4
## How many of the places world_views.gd takes pictures from are groves. One
## may draw as much as the camp at that time.
const GROVES: int = 4
const WorldViews: GDScript = preload("res://tests/sim/world_views.gd")

var _over: int = 0
var _campsite: StringName = &"hollow_wood"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.set_save_path("user://frame_budget_save.json")
	Profile.use_memory()
	# Only the measured frames are drawn. This needs --fixed-fps.
	RenderingServer.render_loop_enabled = false
	for option in OS.get_cmdline_user_args():
		if Campsites.get_campsite(option) != null:
			_campsite = option
	RunSession.config.campsite_id = _campsite
	add_child((load("res://scenes/main/Main.tscn") as PackedScene).instantiate())
	await _frames(6)
	get_tree().get_first_node_in_group("controls_overlay").close()
	var spawner: MobSpawner = get_tree().get_first_node_in_group("mob_spawner") as MobSpawner
	spawner.set_process(false)
	# The day banner has gone by then.
	await _frames(300)
	await _measure("day")
	await _measure_groves("day")
	_check_ground()
	TimeManager.skip_phase()
	TimeManager.skip_phase()
	spawner.summon(load("res://resources/mobs/shadow_imp.tres"), MOBS)
	var mobs: Array[Node] = get_tree().get_nodes_in_group("mobs")
	for i in mobs.size():
		var angle: float = TAU * i / mobs.size()
		(mobs[i] as Node3D).global_position = Vector3(cos(angle) * 5.0, 0.0, sin(angle) * 4.0)
		mobs[i].set_physics_process(false)
	for hero in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("companions"):
		hero.set_physics_process(false)  # nobody fights: every mob stays
	await _frames(240)
	if get_tree().get_nodes_in_group("mobs").size() != MOBS:
		printerr("frame_budget: FAIL %d mobs on the field, not %d" % [get_tree().get_nodes_in_group("mobs").size(), MOBS])
		_over += 1
	await _measure("night")
	await _measure_groves("night")
	await _measure_lanterns()
	await _check_firelight()
	await _check_makes_way()
	await _check_button_text()
	await _check_repaint()
	print("frame_budget: PASSED" if _over == 0 else "frame_budget: FAILED")
	get_tree().quit(0 if _over == 0 else 1)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## With the camera over each grove, and back to the camp.
func _measure_groves(time: String) -> void:
	var leo: Hero = Party.player_hero()
	var camp: Vector3 = leo.global_position
	var places: Dictionary = WorldViews.PLACES[_campsite]
	for grove: String in places.keys().slice(0, GROVES):
		leo.global_position = places[grove]
		await _frames(150)  # the camera eases after him
		await _measure(time, grove)
	leo.global_position = camp
	await _frames(150)


## The camp by night among Big Lanterns, each lighting most of it.
func _measure_lanterns() -> void:
	var lit: Array[Building] = []
	for i in BIG_LANTERNS:
		var lantern: Building = BuildManager.get_definition(&"big_lantern").get_scene().instantiate() as Building
		add_child(lantern)
		lantern.global_position = Vector3(5.0, 0.0, 0.0).rotated(Vector3.UP, TAU * (i + 0.5) / BIG_LANTERNS)
		lit.append(lantern)
	await _frames(10)
	await _measure("night", "%d Big Lanterns" % BIG_LANTERNS)
	for lantern in lit:
		lantern.queue_free()
	await _frames(3)


func _measure(time: String, where: String = "camp") -> void:
	get_tree().paused = true
	RenderingServer.render_loop_enabled = true
	for level in [GraphicsQuality.Level.HIGH, GraphicsQuality.Level.MEDIUM, GraphicsQuality.Level.LOW]:
		GraphicsQuality.show_level(level)
		await _frames(3)
		_count("%s %s" % [time, GraphicsQuality.NAMES[level].to_lower()], where)
	RenderingServer.render_loop_enabled = false
	get_tree().paused = false


## Only a renderer can paint it, so the smoke tests cannot tell.
func _check_ground() -> void:
	var ground: MeshInstance3D = get_tree().get_first_node_in_group("ground").get_node("GroundMesh") as MeshInstance3D
	var material: ShaderMaterial = ground.get_surface_override_material(0) as ShaderMaterial
	var dirt: Image = (material.get_shader_parameter("plan_dirt") as Texture2D).get_image()
	var yard: Vector2 = Vector2(3.0, 0.0)
	var meadow: Vector2 = Vector2(4.0, -9.0) if _campsite == &"hollow_wood" else Vector2(8.6, 2.0)
	var painted: bool = _at(dirt, yard) > 0.9 and _at(dirt, meadow) < 0.1
	print("frame_budget: %s the ground is painted: dirt in the yard %.2f, in the meadow %.2f" % [
		"ok  " if painted else "FAIL", _at(dirt, yard), _at(dirt, meadow)])
	if not painted:
		_over += 1


## Another campsite's ground takes the place of this one's, and Hollow
## Wood's comes back after.
func _check_repaint() -> void:
	var material: ShaderMaterial = ShaderMaterial.new()
	var crossing: CampsiteDefinition = CampsiteDefinition.new()
	var path: CampsitePath = CampsitePath.new()
	path.half_width = 1.0
	path.points = PackedVector2Array([Vector2(0.0, -9.0), Vector2(8.0, -9.0)])
	crossing.paths = [path]
	var dirt: Array[float] = []
	for campsite: CampsiteDefinition in [crossing, Campsites.hollow_wood()]:
		GroundPaint.apply_to(material, campsite)
		RenderingServer.render_loop_enabled = true
		await _frames(4)
		RenderingServer.render_loop_enabled = false
		dirt.append(_at((material.get_shader_parameter("plan_dirt") as Texture2D).get_image(), Vector2(4.0, -9.0)))
	var anew: bool = dirt[0] > 0.9 and dirt[1] < 0.1
	print("frame_budget: %s the ground is painted for the campsite: dirt on another's path %.2f, there in Hollow Wood %.2f" % [
		"ok  " if anew else "FAIL", dirt[0], dirt[1]])
	if not anew:
		_over += 1


## The campfire lights the ground round it however many lamps burn there
## (GroundGlow): Godot's own lights would drop it past the eighth.
func _check_firelight() -> void:
	var ground: MeshInstance3D = get_tree().get_first_node_in_group("ground").get_node("GroundMesh") as MeshInstance3D
	var glow: Texture2D = (ground.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter("ground_glow")
	for i in 20:
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.light_color = Color(0.0, 0.0, 1.0)  # red light is the fire's alone
		lamp.position = Vector3(3.0, 1.0, 0.0).rotated(Vector3.UP, TAU * i / 20)
		add_child(lamp)
	RenderingServer.render_loop_enabled = true
	await _frames(4)
	RenderingServer.render_loop_enabled = false
	var spot: Vector2 = (Vector2(1.2, 1.2) / GroundGlow.EXTENT + Vector2(0.5, 0.5)) * glow.get_width()
	var lit: Color = glow.get_image().get_pixelv(Vector2i(spot))
	var shines: bool = lit.r > 0.3 and lit.b > 0.3
	print("frame_budget: %s the campfire lights the ground among 20 lamps: %.2f, the lamps %.2f" % [
		"ok  " if shines else "FAIL", lit.r, lit.b])
	if not shines:
		_over += 1


## A plant under a blueprint is really gone from what is drawn, and back
## after (MakesWay): a headless run keeps no copy to look at.
func _check_makes_way() -> void:
	var grass: PlantField = get_tree().root.find_child("Grass", true, false) as PlantField
	var sizes: Array[float] = []
	var crate: Building = BuildManager.place_blueprint(BuildManager.get_definition(&"storage_crate"),
		Transform3D(Basis.IDENTITY, grass.spots[0].origin))
	await _frames(3)
	sizes.append(grass.multimesh.get_instance_transform(0).basis.y.length())
	crate.queue_free()
	await _frames(3)
	sizes.append(grass.multimesh.get_instance_transform(0).basis.y.length())
	var works: bool = sizes[0] == 0.0 and sizes[1] > 0.1
	print("frame_budget: %s grass makes way for a blueprint: size %.2f under it, %.2f after" % [
		"ok  " if works else "FAIL", sizes[0], sizes[1]])
	if not works:
		_over += 1


## The title's "The Dark Moon" once lost its N when the window was enlarged.
func _check_button_text() -> void:
	var made: Array[Button] = []
	for caption: String in ["The Dark Moon", "Into the Hollow"]:
		made.append(_wide_button(caption))
	get_window().size = Vector2i(960, 540)
	await _frames(4)
	for button in made:
		var fresh: Button = _wide_button(button.text.strip_edges())
		await _frames(2)
		var is_whole: bool = button.size.x >= fresh.size.x
		print("frame_budget: %s '%s' after the window changed size: %d px wide, made now %d" % [
			"ok  " if is_whole else "FAIL", fresh.text.strip_edges(), button.size.x, fresh.size.x])
		_over += 0 if is_whole else 1


func _wide_button(caption: String) -> Button:
	var button: Button = HudWidgets.icon_button("moon", caption, func() -> void: pass)
	button.custom_minimum_size.x = 0.0  # as wide as its text
	button.add_theme_font_size_override("font_size", 21)
	add_child(button)
	return button


func _at(plan: Image, spot: Vector2) -> float:
	var pixel: Vector2 = (spot / GroundPaint.EXTENT + Vector2(0.5, 0.5)) * plan.get_width()
	return plan.get_pixelv(Vector2i(pixel)).a


func _count(view: String, where: String) -> void:
	var calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var triangles: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var most: Array = BUDGET[view]
	var fits: bool = calls > 0 and calls <= most[0] and triangles <= most[1]
	print("frame_budget: %s %s%s draw calls %d of %d, triangles %d of %d" % [
		"ok  " if fits else "FAIL", view, "" if where == "camp" else " " + where, calls, most[0], triangles, most[1]])
	if not fits:
		_over += 1
