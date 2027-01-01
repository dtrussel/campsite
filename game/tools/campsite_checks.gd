extends RefCounted

## campsite_checks.gd
##
## Opens the world as one campsite, bakes its paths and holds its plan
## (CampsiteDefinition) to what a run needs, for validate_project.gd:
##
##   - what can be gathered, where mobs rise and where a day chest can stand
##     is on dry land, and a hero can walk to it from the campfire;
##   - a mob lane is open ground all along, with nothing to gather in it;
##   - nobody finds a way into the water.

## A hero's reach to what can be gathered (GatherInteractor's sphere in the
## player's scene).
const GATHER_REACH: float = 1.6
## As near as this a mob or a hero has got to a spot of open ground.
const THERE: float = 0.5
## Where paths start: the floor south of the fire.
const CAMP: Vector2 = CampsiteDefinition.OPEN_FLOOR
## The camp's own props end here, in metres from the fire (as in
## dressing_checks.gd); past it a lane is open ground.
const LANE_START: float = 8.0

var _campsite: CampsiteDefinition = null
var _map: RID
var _problems: PackedStringArray = []


## What is wrong with the plan of `campsite`; empty when sound. The world
## is opened under `host` for as long as it takes.
func problems(host: Node, campsite: CampsiteDefinition) -> PackedStringArray:
	_campsite = campsite
	var world: CampWorld = (load(CampWorld.SCENE) as PackedScene).instantiate() as CampWorld
	world.set_up(campsite)
	host.add_child(world)
	_bake(world)
	var things: Array[Node] = world.find_children("*", "ResourceNode", true, false)
	if things.is_empty() or campsite.lanes.is_empty():
		_fail("there is nothing to gather, or no mob lane")
	for thing: Node3D in things:
		var at: Vector2 = Vector2(thing.global_position.x, thing.global_position.z)
		_check_spot(thing.name, at, GATHER_REACH)
		if campsite.in_lane(at):
			_fail("%s at %.1v stands in a mob lane" % [thing.name, at])
	for spot in campsite.chest_spots:
		_check_spot("a day chest", spot, DayChest.OPEN_RADIUS)
	for lane in campsite.lanes:
		_check_spot("where mobs rise in the %s" % lane.side, lane.spawn, THERE)
		_check_open(lane)
	_check_water()
	NavigationServer3D.free_rid(_map)
	world.free()
	return _problems


func _fail(problem: String) -> void:
	_problems.append("%s: %s" % [_campsite.id, problem])


## The paths of `world` alone, at once, on a map of their own.
func _bake(world: CampWorld) -> void:
	var baker: NavigationRegion3D = world.get_node("Navigation") as NavigationRegion3D
	world.add_to_group(baker.SOURCE_GROUP)
	var mesh: NavigationMesh = baker.navigation_mesh
	var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, world)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_map, mesh.cell_size)
	NavigationServer3D.map_set_cell_height(_map, mesh.cell_height)
	NavigationServer3D.map_set_active(_map, true)
	var region: RID = baker.get_region_rid()
	NavigationServer3D.region_set_map(region, _map)
	NavigationServer3D.region_set_navigation_mesh(region, mesh)
	NavigationServer3D.map_force_update(_map)


func _check_spot(what: String, at: Vector2, reach: float) -> void:
	if _campsite.in_water(at):
		_fail("%s at %.1v is in the water" % [what, at])
	var short: float = _way_to(at).distance_to(at)
	if short > reach:
		_fail("%s at %.1v cannot be walked to: the way ends %.1f m off" % [what, at, short])


func _check_open(lane: CampsiteLane) -> void:
	var along: float = LANE_START
	while along <= lane.spawn.length():
		for side: float in [-1.0, 0.0, 1.0]:
			var at: Vector2 = lane.direction() * along + lane.direction().orthogonal() * side
			if _way_to(at).distance_to(at) > 0.3:
				_fail("something blocks the %s lane at %.1v" % [lane.side, at])
		along += 1.0


## Nobody can stand further out than a body's width.
func _check_water() -> void:
	var at: Vector2 = Vector2(-20.0, -20.0)
	while at.y <= 20.0:
		if _campsite.in_water(at, -0.5) and _campsite.in_water(_way_to(at), -0.3):
			_fail("there is a way into the water at %.1v" % at)
			return
		at.x += 2.0
		if at.x > 20.0:
			at = Vector2(-20.0, at.y + 2.0)


## How near to `at` one can walk from the camp: where the way there ends.
func _way_to(at: Vector2) -> Vector2:
	var way: PackedVector3Array = NavigationServer3D.map_get_path(_map, Vector3(CAMP.x, 0.0, CAMP.y), Vector3(at.x, 0.0, at.y), true)
	return Vector2.INF if way.is_empty() else Vector2(way[-1].x, way[-1].z)
