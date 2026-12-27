extends Node

## Holds what a frame draws to a budget: draw calls and triangles for the
## camp by day, and by night with a full field of mobs, on each graphics
## quality. Counts, not
## milliseconds, so any machine gives the same answer. Also checks that
## GroundPaint has painted the ground. Needs a renderer
## but no graphics card, and a 1280x720 window (mesh detail follows it):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path game \
##     --resolution 1280x720 --fixed-fps 60 res://tests/sim/frame_budget.tscn
## Over budget on purpose? Raise the number here and say why in the commit.
## Exits 1 when a view is over or the ground is bare.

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

var _over: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.set_save_path("user://frame_budget_save.json")
	Profile.use_memory()
	# Only the measured frames are drawn. This needs --fixed-fps.
	RenderingServer.render_loop_enabled = false
	add_child((load("res://scenes/main/Main.tscn") as PackedScene).instantiate())
	await _frames(6)
	get_tree().get_first_node_in_group("controls_overlay").close()
	var spawner: MobSpawner = get_tree().get_first_node_in_group("mob_spawner") as MobSpawner
	spawner.set_process(false)
	# The day banner has gone by then.
	await _frames(300)
	await _measure("day")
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
	print("frame_budget: PASSED" if _over == 0 else "frame_budget: FAILED")
	get_tree().quit(0 if _over == 0 else 1)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _measure(time: String) -> void:
	get_tree().paused = true
	RenderingServer.render_loop_enabled = true
	for level in [GraphicsQuality.Level.HIGH, GraphicsQuality.Level.MEDIUM, GraphicsQuality.Level.LOW]:
		GraphicsQuality.show_level(level)
		await _frames(3)
		_count("%s %s" % [time, GraphicsQuality.NAMES[level].to_lower()])
	RenderingServer.render_loop_enabled = false
	get_tree().paused = false


## Only a renderer can paint it, so the smoke tests cannot tell.
func _check_ground() -> void:
	var ground: MeshInstance3D = get_tree().get_first_node_in_group("ground").get_node("GroundMesh") as MeshInstance3D
	var material: ShaderMaterial = ground.get_surface_override_material(0) as ShaderMaterial
	var grass: Image = (material.get_shader_parameter("plan_grass") as Texture2D).get_image()
	var dirt: Image = (material.get_shader_parameter("plan_dirt") as Texture2D).get_image()
	var yard: Vector2 = Vector2(3.0, 0.0)
	var meadow: Vector2 = Vector2(4.0, -9.0)
	var painted: bool = _at(dirt, yard) > 0.6 and _at(grass, yard) < 0.05 and _at(grass, meadow) > 0.6 and _at(dirt, meadow) < 0.05
	print("frame_budget: %s the ground is painted: dirt in the yard %.2f, grass in the meadow %.2f" % [
		"ok  " if painted else "FAIL", _at(dirt, yard), _at(grass, meadow)])
	if not painted:
		_over += 1


func _at(plan: Image, spot: Vector2) -> float:
	var pixel: Vector2 = (spot / GroundPaint.EXTENT + Vector2(0.5, 0.5)) * plan.get_width()
	return plan.get_pixelv(Vector2i(pixel)).r


func _count(view: String) -> void:
	var calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var triangles: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var most: Array = BUDGET[view]
	var fits: bool = calls > 0 and calls <= most[0] and triangles <= most[1]
	print("frame_budget: %s %s draw calls %d of %d, triangles %d of %d" % [
		"ok  " if fits else "FAIL", view, calls, most[0], triangles, most[1]])
	if not fits:
		_over += 1
