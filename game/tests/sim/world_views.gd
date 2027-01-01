extends Node

## Takes the pictures the world's look is judged by, always from the same
## spots: the camp by day, at sunset, at night, and in a night fight. Run
## it through tools/world_views.sh, whose header has the options.
##
## Everything that would differ from run to run is fixed: the run's seeds,
## where the heroes and mobs stand (they are held still), who gets hit
## when, and the clock. What drifts by itself (leaves, fireflies, embers)
## may differ. The night fight is staged through the game's own calls, so
## its bars, numbers, rings, banner and bubble are the real ones. Each
## picture comes with a line saying what is in it. Exits 1 when the night
## fight lacks something it must show, 2 on options it does not know.

const ViewBrightness: GDScript = preload("res://tests/sim/view_brightness.gd")
const VIEWS: Array[String] = ["day", "sunset", "night", "night-fight"]
## Asked for by name only: the map outside the camp, by day, at sunset and
## by night, saved as <place>-day.png and so on.
const GROVES: String = "groves"
## Where Leo stands for each, by campsite (frame_budget.gd measures the first
## four of each there).
const PLACES: Dictionary = {
	&"hollow_wood": {"pine-grove": Vector3(-9.0, 0.0, -8.6), "pond": Vector3(9.4, 0.0, -8.4),
		"woodlot": Vector3(-9.4, 0.0, 8.6), "fairy-ring": Vector3(9.8, 0.0, 9.6),
		"east-lane": Vector3(13.0, 0.0, 0.5), "road": Vector3(0.9, 0.0, 9.6)},
	&"lakeshore": {"reeds": Vector3(-10.5, 0.0, -6.0), "boulders": Vector3(10.5, 0.0, -6.0),
		"old-camp": Vector3(9.8, 0.0, 9.6), "stumps": Vector3(-9.4, 0.0, 8.6),
		"landing": Vector3(0.8, 0.0, -7.6), "east-lane": Vector3(13.0, 0.0, 0.5), "road": Vector3(-0.8, 0.0, 9.6)},
}

## Asked for by name only: as near as the camera goes, by day and by night,
## at a berry bush with bushes of the dressing beside it.
const CLOSE: String = "close"
const CLOSE_LEO: Dictionary = {&"hollow_wood": Vector3(4.4, 0.0, 6.2), &"lakeshore": Vector3(7.2, 0.0, 5.0)}

## Asked for by name only: the four mob lanes with mobs coming in, and the
## forest edge beside them, by day, at sunset and by night.
const LANES: String = "lanes"
## Where Leo stands in each, and the way to the forest. A campsite without
## such a lane is without its pictures.
const LANE_ENDS: Dictionary = {"lane-north": [Vector3(0.0, 0.0, -8.5), Vector3(0.0, 0.0, -1.0)],
	"lane-east": [Vector3(9.5, 0.0, 0.6), Vector3(1.0, 0.0, 0.0)], "lane-south": [Vector3(0.9, 0.0, 9.5), Vector3(0.0, 0.0, 1.0)],
	"lane-west": [Vector3(-9.5, 0.0, 0.6), Vector3(-1.0, 0.0, 0.0)]}
## The mobs in a lane: metres past Leo and to its side. The last is where
## mobs come in.
const COMING: Array[Vector2] = [Vector2(2.6, -1.4), Vector2(4.4, 1.6), Vector2(6.5, -0.4)]
const EDGES: Dictionary = {"edge-north": Vector3(-4.5, 0.0, -16.5), "edge-east": Vector3(16.5, 0.0, 1.0),
	"edge-south": Vector3(3.0, 0.0, 15.0), "edge-west": Vector3(-16.5, 0.0, -1.0)}

## Where the heroes stand; the camera follows the played one.
const LEO_CAMP: Vector3 = Vector3(1.6, 0.0, 1.9)
const NELA_CAMP: Vector3 = Vector3(0.1, 0.0, 2.6)
const LEO_FIGHT: Vector3 = Vector3(0.9, 0.0, 2.4)
const NELA_FIGHT: Vector3 = Vector3(-1.6, 0.0, 3.2)
const WALL: Vector3 = Vector3(4.3, 0.0, 1.6)
const FENCE: Vector3 = Vector3(-4.4, 0.0, 3.6)
const BEAST: Vector3 = Vector3(4.6, 0.0, 3.5)
## The first is Leo's to hit, the second Nela's, the third strikes Leo.
const IMPS: Array[Vector3] = [Vector3(2.2, 0.0, 3.2), Vector3(-3.4, 0.0, 2.0), Vector3(-0.3, 0.0, 1.6),
	Vector3(2.6, 0.0, 0.4), Vector3(-0.4, 0.0, 5.0)]
## Frames drawn before a picture is kept: wind, flames and particles need
## a few, and drawing is the slow part without a graphics card.
const DRAWN_FRAMES: int = 5
const SEED: int = 20

var _out: String = ""
var _views: Array[String] = []
var _campsite: StringName = &"hollow_wood"
var _missing: int = 0
var _leo: Hero = null
var _nela: Hero = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not _read_options(OS.get_cmdline_user_args()):
		get_tree().quit(2)
		return
	# Only the kept frames are drawn. This needs --fixed-fps.
	RenderingServer.render_loop_enabled = false
	await _start_run()
	await _stand(LEO_CAMP, NELA_CAMP)
	# Past the day's banner and first words.
	await _frames(480)
	await _take("day")
	await _go_round("day")
	await _go_close("day")
	await _go_down_lanes("day")
	if _wants(["sunset", "night", "night-fight", GROVES, CLOSE, LANES]):
		await _next_phase()
		await _take("sunset")
		await _go_round("sunset")
		await _go_down_lanes("sunset")
	if _wants(["night", "night-fight", GROVES, CLOSE, LANES]):
		await _next_phase()
		await _take("night")
		await _go_round("night")
	await _go_close("night")
	await _go_down_lanes("night")
	if _wants(["night-fight"]):
		await _stage_fight()
		await _take("night-fight")
		_check_fight()
	print("world_views: pictures in %s" % _out)
	get_tree().quit(0 if _missing == 0 else 1)


## <out folder> <quality> [campsite] [view ...]; no view means all of them.
func _read_options(options: PackedStringArray) -> bool:
	var level: int = GraphicsQuality.NAMES.find(options[1].capitalize()) if options.size() > 1 else -1
	if level < 0:
		printerr("world_views: give an output folder and a quality (low, medium or high)")
		return false
	for view in options.slice(2):
		if Campsites.get_campsite(view) != null:
			_campsite = view
			continue
		if not VIEWS.has(view) and not [GROVES, CLOSE, LANES].has(view):
			printerr("world_views: no view '%s'; there are %s, %s, %s, %s" % [view, ", ".join(VIEWS), GROVES, CLOSE, LANES])
			return false
		_views.append(view)
	if _views.is_empty():
		_views = VIEWS.duplicate()
	_out = options[0]
	if DirAccess.make_dir_recursive_absolute(_out) != OK:
		printerr("world_views: cannot make the folder %s" % _out)
		return false
	GraphicsQuality.show_level(level)
	return true


func _wants(views: Array) -> bool:
	return views.any(func(view: String) -> bool: return _views.has(view))


func _start_run() -> void:
	SaveManager.set_save_path("user://world_views_save.json")
	Profile.use_memory()
	seed(SEED)
	var run: RunConfig = RunConfig.for_chapter(1)
	run.campsite_id = _campsite
	run.omen_override = RunConfig.NO_OMEN
	run.day_chest_day = 0
	RunSession.reset(run)
	add_child((load("res://scenes/main/Main.tscn") as PackedScene).instantiate())
	await _frames(6)
	get_tree().get_first_node_in_group("controls_overlay").close()
	# The night brings no mobs of its own.
	get_tree().get_first_node_in_group("mob_spawner").set_process(false)
	# "Behind you!" would cut in on the line the fight is to show.
	_director().set_process(false)
	get_viewport().warp_mouse(Vector2(2, 2))  # hovers over nothing
	TimeManager.stop()
	_leo = Party.player_hero()
	_nela = Party.companion()
	for hero: Hero in [_leo, _nela]:
		hero.set_physics_process(false)
		hero.set_process(false)  # no glances
		_hold_still(hero)


## No fidgets, and the same blinks in every run.
func _hold_still(body: Node3D) -> void:
	var visual: CharacterVisual = body.get_node("Visual") as CharacterVisual
	visual.fidgets.clear()
	if visual._face != null:
		visual._face._blinks = BlinkScheduler.new(SEED)


func _stand(leo: Vector3, nela: Vector3) -> void:
	_leo.global_position = leo
	_nela.global_position = nela
	for hero: Hero in [_leo, _nela]:
		(hero.get_node("Visual") as CharacterVisual).face_instantly(Vector3(0.25, 0.0, 1.0))
	# The camera eases after the hero.
	await _frames(120)


## The places outside the camp, and back.
func _go_round(time: String) -> void:
	if not _views.has(GROVES):
		return
	var places: Dictionary = PLACES[_campsite]
	for place: String in places:
		await _stand(places[place], places[place] + Vector3(-1.5, 0.0, 0.7))
		_views.append("%s-%s" % [place, time])
		await _take(_views.back())
	await _stand(LEO_CAMP, NELA_CAMP)


func _go_close(time: String) -> void:
	if not _views.has(CLOSE):
		return
	var rig: Node3D = get_tree().get_first_node_in_group("camera_rig") as Node3D
	rig._zoom_target = rig.min_zoom
	await _stand(CLOSE_LEO[_campsite], CLOSE_LEO[_campsite] + Vector3(-1.5, 0.0, 0.5))
	_views.append("close-%s" % time)
	await _take(_views.back())
	rig._zoom_target = 1.0
	await _stand(LEO_CAMP, NELA_CAMP)


func _go_down_lanes(time: String) -> void:
	if not _views.has(LANES):
		return
	for edge: String in EDGES:
		if not _has_lane(edge):
			continue
		await _stand(EDGES[edge], EDGES[edge] + Vector3(-1.5, 0.0, 0.7))
		_views.append("%s-%s" % [edge, time])
		await _take(_views.back())
	for lane: String in LANE_ENDS:
		if not _has_lane(lane):
			continue
		var leo: Vector3 = LANE_ENDS[lane][0]
		var out: Vector3 = LANE_ENDS[lane][1]
		await _stand(leo, leo + Vector3(-1.5, 0.0, 0.7))
		var mobs: Array[Mob] = []
		for spot in COMING:
			mobs.append(_bring("res://resources/mobs/shadow_imp.tres", (leo * out.abs()) + out * spot.x + out.cross(Vector3.UP) * spot.y))
		await _frames(300)  # risen
		_wait_out_actions()
		_views.append("%s-%s" % [lane, time])
		await _take(_views.back())
		for mob in mobs:
			mob.free()
		await _frames(300)
	await _stand(LEO_CAMP, NELA_CAMP)


## Whether the campsite has a lane on the side a view ("edge-north") names.
func _has_lane(view: String) -> bool:
	return Campsites.get_campsite(_campsite).lanes.any(func(lane: CampsiteLane) -> bool: return view.ends_with(lane.side))


## The next phase with its light blended in, past its banner and its
## bark. The clock then stands still, so nothing follows by itself.
func _next_phase() -> void:
	seed(SEED)
	TimeManager.is_running = true
	TimeManager.skip_phase()
	TimeManager.stop()
	await _frames(ceili(maxf(TimeManager.sunset_seconds, 8.0) * 60.0) + 30)


## A fight in full swing: the lantern's ring up, Nela and two imps hurt,
## a Bramble Beast at a battered wall, and the banner and the shout that
## come with the first beast.
func _stage_fight() -> void:
	seed(SEED)
	var lantern: MoonLantern = MoonLantern.find(get_tree())
	if lantern != null:
		lantern.restore(6)
		lantern.set_physics_process(false)  # it would sting the imps, on its own beat
	await _stand(LEO_FIGHT, NELA_FIGHT)
	var wall: Building = _build(&"reinforced_wall", WALL, 0.0)
	_build(&"wooden_fence", FENCE, PI * 0.5)
	var imps: Array[Mob] = []
	for spot in IMPS:
		imps.append(_bring("res://resources/mobs/shadow_imp.tres", spot))
	# Risen, and past what the lantern said.
	await _frames(480)
	_wait_out_actions()
	seed(SEED)
	_director().clock += 60.0
	var beast: Mob = _bring("res://resources/mobs/bramble_beast.tres", BEAST)
	wall.take_damage(roundi(wall.get_max_hp() * 0.55), beast)
	_nela.take_damage(roundi(_nela.max_hp * 0.4), imps[1])
	await _frames(100)
	_wait_out_actions()
	seed(SEED)
	imps[1].slow(0.5, 60.0)
	_act(imps[2], &"attack", _leo)
	_act(beast, &"attack", wall)
	for pair: Array in [[_leo, imps[0]], [_nela, imps[1]]]:
		_face(pair[0], pair[1])
		(pair[0] as Hero).attack(pair[1])
	# Both blows have landed and their white flash is over, but their
	# numbers are still up.
	await _frames(34)


func _build(id: StringName, spot: Vector3, yaw: float) -> Building:
	var building: Building = BuildManager.place_blueprint(BuildManager.get_definition(id), Transform3D(Basis(Vector3.UP, yaw), spot))
	building.complete_construction(_leo)
	return building


## A mob the spawner brings in, so it is announced, held at `spot`.
func _bring(definition: String, spot: Vector3) -> Mob:
	var spawner: MobSpawner = get_tree().get_first_node_in_group("mob_spawner") as MobSpawner
	spawner.summon(load(definition) as MobDefinition, 1)
	var mob: Mob = get_tree().get_nodes_in_group("mobs").back() as Mob
	mob.global_position = spot
	mob.set_physics_process(false)
	_face(mob, _leo)
	return mob


func _act(mob: Mob, action: StringName, at: Node3D) -> void:
	_face(mob, at)
	(mob.get_node("Visual") as CharacterVisual).play_action(action)


func _face(body: Node3D, at: Node3D) -> void:
	(body.get_node("Visual") as CharacterVisual).face_instantly(at.global_position - body.global_position)


## CharacterVisual tells by the real clock whether an action still plays,
## and undrawn frames run faster than that: let it catch up.
func _wait_out_actions() -> void:
	OS.delay_msec(3000)


## A view nobody asked for is drawn too, only not kept: a night with no day
## drawn before it comes out less blue than the night a player sees.
func _take(view: String) -> void:
	seed(SEED)
	RenderingServer.render_loop_enabled = true
	await _frames(DRAWN_FRAMES)
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	if not _views.has(view):
		return
	var frame: Image = get_viewport().get_texture().get_image()
	frame.save_png(_out.path_join(view + ".png"))
	print("world_views: %s: %s" % [view, _what_shows()])
	if view == "day":
		print("world_views: day brightness %d / %d / %d, style target %d / %d / %d (darkest 5%%, median, brightest 5%%)" % (
			ViewBrightness.measure(ViewBrightness.without_hud(frame)) + ViewBrightness.STYLE_TARGET))


## The framing, the mobs and the messages of the picture, to hold two
## runs against each other.
func _what_shows() -> String:
	var parts: PackedStringArray = []
	var camera: Camera3D = get_viewport().get_camera_3d()
	parts.append("camera %.2v" % camera.global_position)
	for hero: Hero in [_leo, _nela]:
		parts.append("%s %d/%d" % [hero.hero.id, hero.current_hp, hero.max_hp])
	for node in get_tree().get_nodes_in_group("mobs"):
		var mob: Mob = node as Mob
		parts.append("%s %d/%d at %.1v" % [mob.definition.id, mob.current_hp, mob.max_hp(), mob.global_position])
	for node in get_tree().get_nodes_in_group(Building.BUILDINGS_GROUP):
		var building: Building = node as Building
		parts.append("%s %d/%d" % [building.definition.id, building.current_hp, building.get_max_hp()])
	parts.append("banner '%s'" % _banner())
	for hero: Hero in [_leo, _nela]:
		if SpeechBubble.on(hero) != null:
			parts.append("%s says '%s'" % [hero.hero.id, SpeechBubble.on(hero).text])
	return ", ".join(parts)


func _check_fight() -> void:
	var mobs: Array[Node] = get_tree().get_nodes_in_group("mobs")
	var buildings: Array[Node] = get_tree().get_nodes_in_group(Building.BUILDINGS_GROUP)
	_must(mobs.size() >= 3 and mobs.all(_in_picture), "several mobs")
	_must(_in_picture(_leo) and _in_picture(_nela), "both heroes")
	_must(buildings.any(func(node: Building) -> bool: return node.current_hp < node.get_max_hp() and _in_picture(node)), "a hurt building")
	_must(_banner() != "", "a banner")
	_must(SpeechBubble.on(_leo) != null or SpeechBubble.on(_nela) != null, "a speech bubble")


func _must(shown: bool, what: String) -> void:
	if not shown:
		printerr("world_views: FAIL the night fight does not show %s" % what)
		_missing += 1


func _in_picture(node: Node3D) -> bool:
	return get_viewport().get_camera_3d().is_position_in_frustum(node.global_position)


## The text of the HUD's banner, or "" when none is up.
func _banner() -> String:
	var hud: Node = get_tree().root.find_child("HUD", true, false)
	return hud._banner.text if hud._banner_alpha > 0.0 else ""


func _director() -> BarkDirector:
	return get_tree().get_first_node_in_group("bark_director") as BarkDirector


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
