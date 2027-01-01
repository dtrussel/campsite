extends "res://tests/unit/unit_test.gd"

## The campsite definitions: what Hollow Wood has, and that whatever
## builds or plays a campsite goes by its definition. `_bay()` is a
## made-up one with no north lane, no pond and a single grove.

const WORLD: PackedScene = preload("res://scenes/world/TestWorld.tscn")

var _made: Array[Node] = []


func after_each() -> void:
	for node in _made:
		node.free()
	RunSession.forget_last_run()


func test_hollow_wood_is_known_by_its_id() -> void:
	var wood: CampsiteDefinition = Campsites.get_campsite(&"hollow_wood")
	check(wood != null and wood.display_name == "Hollow Wood", "Hollow Wood is there")
	check(Campsites.all().has(wood), "and among all campsites")
	check(Campsites.get_campsite(&"nowhere") == null, "an unknown campsite is none")
	check(RunConfig.for_chapter(2).campsite() == wood, "the chapters are played on it")


func test_hollow_woods_resources_stand_in_its_world() -> void:
	# The amounts are the design doc's.
	var expected: Dictionary = {"TreeNode": 4, "PineTree": 3, "RockNode": 3, "ClayPit": 2, "BerryBush": 3, "MushroomPatch": 2, "JunkPile": 2}
	check_eq(_gathered(_open(Campsites.hollow_wood())), expected, "Hollow Wood's trees, rocks, berries and the rest")


func test_another_campsite_has_its_own_resources() -> void:
	check_eq(_gathered(_open(_bay())), {"RockNode": 2}, "its two rocks and nothing of Hollow Wood's")


func test_mobs_come_down_the_campsites_lanes() -> void:
	var spawner: MobSpawner = _open(_bay()).get_node("MobSpawner") as MobSpawner
	var sides: Dictionary = {}
	for wave_seed in 20:
		var run: RunConfig = RunConfig.for_endless()
		run.wave_seed = wave_seed
		RunSession.reset(run)
		for push in spawner.plan_night(7):
			for side in push.sides:
				sides[side] = true
	var seen: Array = sides.keys()
	seen.sort()
	check_eq(seen, ["east", "south", "west"], "pushes come from its three sides, never from the north")


func test_where_there_is_no_lane_plants_may_be_tall() -> void:
	var wood: CampsiteDefinition = Campsites.hollow_wood()
	for out in [Vector2(0.5, -12.0), Vector2(12.0, 0.5), Vector2(0.5, 12.0), Vector2(-12.0, 0.5)]:
		check(wood.in_lane(out) and wood.is_fought_on(out) and wood.on_trail(out), "Hollow Wood has a lane at %s" % out)
	check(not wood.in_lane(Vector2(9.0, -9.0)) and not wood.is_fought_on(Vector2(9.0, -9.0)), "but none to its corners")
	var bay: CampsiteDefinition = _bay()
	check(not bay.in_lane(Vector2(0.5, -12.0)) and not bay.on_trail(Vector2(0.5, -12.0)), "the bay has none to the north")
	check(bay.in_lane(Vector2(12.0, 0.5)) and bay.in_lane(Vector2(0.5, 12.0)), "but east and south")
	check(bay.is_fought_on(Vector2(0.0, -3.0)), "its yard is fought on all round")


func test_water_and_ground() -> void:
	var wood: CampsiteDefinition = Campsites.hollow_wood()
	check(wood.in_water(Vector2(12.0, -12.0)) and not wood.in_water(Vector2(12.0, -8.0)), "Hollow Wood's pond")
	check(not wood.in_water(Vector2(-12.0, 12.0)), "and no other water")
	check(wood.on_needles(Vector2(-11.0, -10.5)) and not wood.on_needles(Vector2(11.0, 10.5)), "needles lie in the Pine Grove only")
	check(wood.dirt_edge(Vector2(0.0, 2.0)) < 0.0 and wood.dirt_edge(Vector2(1.0, 9.0)) < 0.0 and wood.dirt_edge(Vector2(4.0, -9.0)) > 1.0,
		"the yard and the road are dirt, the meadow is not")
	var bay: CampsiteDefinition = _bay()
	check(not bay.in_water(Vector2.ZERO) and not bay.in_water(Vector2(12.0, -12.0)), "a campsite without water has none")
	check(not bay.on_path(Vector2(1.0, 9.0)), "nor a road it does not name")


func test_the_ground_is_painted_for_the_campsite() -> void:
	var ground: ShaderMaterial = ShaderMaterial.new()
	GroundPaint.apply_to(ground, Campsites.hollow_wood())
	var wood: Texture2D = ground.get_shader_parameter("plan_dirt")
	GroundPaint.apply_to(ground, Campsites.hollow_wood())
	check(ground.get_shader_parameter("plan_dirt") == wood, "the same campsite is painted once")
	GroundPaint.apply_to(ground, _bay())
	check(ground.get_shader_parameter("plan_dirt") != wood, "another is painted anew")


func _open(campsite: CampsiteDefinition) -> CampWorld:
	var world: CampWorld = WORLD.instantiate() as CampWorld
	_made.append(world)
	world.set_up(campsite)
	return world


## What can be gathered in `world`: scene -> how many.
func _gathered(world: CampWorld) -> Dictionary:
	var amounts: Dictionary = {}
	for node in world.get_node("Resources").get_children():
		var kind: String = node.scene_file_path.get_file().get_basename()
		amounts[kind] = int(amounts.get(kind, 0)) + 1
	return amounts


func _bay() -> CampsiteDefinition:
	var bay: CampsiteDefinition = CampsiteDefinition.new()
	bay.id = &"bay"
	bay.dressing_path = Campsites.hollow_wood().dressing_path
	var grove: CampsiteGrove = CampsiteGrove.new()
	grove.centre = Vector2(10.0, 10.0)
	grove.radius = 7.0
	bay.groves = [grove]
	for side: Array in [[&"east", Vector2(16.0, 0.0)], [&"south", Vector2(0.0, 16.0)], [&"west", Vector2(-16.0, 0.0)]]:
		var lane: CampsiteLane = CampsiteLane.new()
		lane.side = side[0]
		lane.spawn = side[1]
		bay.lanes.append(lane)
	bay.resources = {"res://scenes/resources/RockNode.tscn": PackedVector3Array([Vector3(8, 8, 0), Vector3(-8, 8, 0)])}
	return bay
