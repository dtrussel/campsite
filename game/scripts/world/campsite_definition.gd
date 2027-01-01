class_name CampsiteDefinition
extends Resource

## CampsiteDefinition
##
## One campsite's plan, in one place so that the dressing, the painted
## ground, the resources, the day chest and the mob spawner agree. Stored
## as a .tres under res://resources/campsites/ (Campsites).
##
## Every campsite is a clearing round the campfire. Mob lanes run in along
## the axes as open, trodden corridors, and the corners between them are
## groves, each with its own ground and its own stretch of forest wall.
## Footpaths lead out from the yard. What only one campsite has (a camp's
## props, a landmark) is built by its own dressing scene
## (WorldDressing). Positions are (x, z); north is -z, and the game camera
## looks north.

const CAMP_RADIUS: float = 5.8
## The yard's bare dirt, on average: see dirt_edge().
const CLEARING_RADIUS: float = 5.2
## The floor south of the fire, where most fights are: its middle and how
## far it reaches. Nothing lies or grows there.
const OPEN_FLOOR: Vector2 = Vector2(0.4, 3.6)
const OPEN_FLOOR_REACH: float = 1.6
## Lane corridors stay clear of anything solid.
const LANE_HALF_WIDTH: float = 3.0
## Just under a hero's knee: plants are no taller where mobs are fought.
const KNEE: float = 0.24

@export var id: StringName = &""
@export var display_name: String = ""
## Its WorldDressing. A path, so that a list of campsites loads no models.
@export_file("*.tscn") var dressing_path: String = ""
## At most four, one to a corner: ground_plan.gdshader has room for no more.
@export var groves: Array[CampsiteGrove] = []
## Where mobs come from, one to a side at most.
@export var lanes: Array[CampsiteLane] = []
@export var paths: Array[CampsitePath] = []
## What can be gathered, and the mushrooms that only look so: scene path ->
## a (x, z, degrees turned) for each.
@export var resources: Dictionary = {}
## Where a day chest can stand: just beside a lane, near the edge of the
## play area. Lanes are kept clear of anything solid, so every spot can be
## walked to. Empty for a campsite without one.
@export var chest_spots: PackedVector2Array = PackedVector2Array()
## Whether the Moon Lantern stands in its camp. Ask the run config.
@export var has_moon_lantern: bool = true
@export_group("Nights")
## The fewest and the most sides a push of a night comes from (index =
## night - 1; later nights reuse the last), as far as there are lanes and
## mobs for them. With 2 or more, one hero cannot meet the whole push, so
## what is built has to hold the other sides. Changing
## them changes the sides a seed gives.
@export var least_push_sides: PackedInt32Array = PackedInt32Array([1, 1, 2])
@export var most_push_sides: PackedInt32Array = PackedInt32Array([2])
## Its own MobSpawner.wave_sizes (the imps of each night); empty for the
## shared ones.
@export var wave_sizes: PackedInt32Array = PackedInt32Array()
@export_group("Lake")
## A lake takes the whole side north of this z, on average (see
## lake_edge); 0 for none.
@export var lake_line: float = 0.0
@export_group("Pond")
@export var pond_centre: Vector2 = Vector2.ZERO
## 0 for no pond.
@export var pond_radius: float = 0.0
@export_group("")
## How far the bare, gravelly shore of its water reaches, on average.
@export var shore: float = 0.9
@export_group("Plants")
## The bushes that frame the yard, in groups: [where, size, in flower].
@export var bush_groups: Array = []
## More flowers round the yard: [where, white].
@export var flower_beds: Array = []
## Two in five of the meadow's flower drifts fill this grove; -1 for none.
@export var flower_grove: int = -1
## A ring of darker grass in a LUSH grove; radius 0 for none.
@export var ring_middle: Vector2 = Vector2.ZERO
@export var ring_radius: float = 0.0


## Every scene that opening the campsite needs.
func scene_paths() -> Array[String]:
	var out: Array[String] = [dressing_path]
	out.append_array(resources.keys())
	return out


func least_sides_on(night: int) -> int:
	return least_push_sides[clampi(night - 1, 0, least_push_sides.size() - 1)]


func most_sides_on(night: int) -> int:
	return most_push_sides[clampi(night - 1, 0, most_push_sides.size() - 1)]


## Distance from `p` to the nearest path centre line minus that path's
## half-width: negative on a path.
func path_distance(p: Vector2) -> float:
	var best: float = INF
	for path in paths:
		for i in path.points.size() - 1:
			best = minf(best, _segment_distance(p, path.points[i], path.points[i + 1]) - path.half_width)
	return best


## Metres to the painted edge of the dirt (the yard, the paths and the
## road): negative on it. The same line as ground_plan.gdshader draws, so
## that grass can lean over it.
func dirt_edge(p: Vector2) -> float:
	var wobble: float = 0.34 * sin(p.x * 1.3 + 1.7 * sin(p.y * 0.9)) + 0.24 * sin(p.y * 1.9 + p.x * 0.7 + 2.0) \
		+ 0.12 * sin(p.x * 3.1 - p.y * 2.3)
	return minf(p.length() - CLEARING_RADIUS + wobble, path_distance(p) + wobble * 0.35)


func on_path(p: Vector2, margin: float = 0.0) -> bool:
	return path_distance(p) < margin


## Whether `p` is nearer than `reach` to the middle line of a mob lane.
func near_lane(p: Vector2, reach: float) -> bool:
	for lane in lanes:
		if lane.is_near(p, reach):
			return true
	return false


## True inside a lane corridor (beyond the camp yard).
func in_lane(p: Vector2, margin: float = 0.0) -> bool:
	return p.length() >= CAMP_RADIUS and near_lane(p, LANE_HALF_WIDTH + margin)


## True on the trodden middle of a mob lane, out toward the forest, where
## ground_plan.gdshader paints the trail. No flowers grow there.
func on_trail(p: Vector2) -> bool:
	return near_lane(p, 1.5) and maxf(absf(p.x), absf(p.y)) > 10.5


## The yard and the mob lanes, where nothing may hide a mob.
func is_fought_on(p: Vector2) -> bool:
	return p.length() < CAMP_RADIUS or in_lane(p)


## The z of the lake's waterline at `x`; the lake is north of it. The same
## line as ground_plan.gdshader draws. It bends so gently that north and
## south of it are as good as straight out and in.
func lake_edge(x: float) -> float:
	return lake_line + 0.55 * sin(x * 0.26 + 0.8) + 0.3 * sin(x * 0.71 + 2.1)


func in_water(p: Vector2, margin: float = 0.0) -> bool:
	if lake_line != 0.0 and p.y < lake_edge(p.x) + margin:
		return true
	return pond_radius > 0.0 and p.distance_to(pond_centre) < pond_radius + margin


## The gravel round the water, where no meadow grows; tufts at its edge do.
func on_shore(p: Vector2) -> bool:
	return in_water(p, shore - 0.25)


## Whether pine needles cover the ground: little grows on them.
func on_needles(p: Vector2) -> bool:
	for grove in groves:
		if p.distance_to(grove.centre) < grove.radius:
			return grove.ground == CampsiteGrove.Ground.NEEDLES
	return false


## The grove in the corner `p` lies in, however far out.
func corner_grove(p: Vector2) -> CampsiteGrove:
	for grove in groves:
		if (grove.centre.x < 0.0) == (p.x < 0.0) and (grove.centre.y < 0.0) == (p.y < 0.0):
			return grove
	return null


## Hands the plan to the ground plan shader (see GroundPaint).
func apply_to_ground(material: ShaderMaterial) -> void:
	var segments: Array[Vector4] = []
	var widths: PackedFloat32Array = PackedFloat32Array()
	for path in paths:
		for i in path.points.size() - 1:
			segments.append(Vector4(path.points[i].x, path.points[i].y, path.points[i + 1].x, path.points[i + 1].y))
			widths.append(path.half_width)
	var circles: Array[Vector4] = []
	for grove in groves:
		circles.append(Vector4(grove.centre.x, grove.centre.y, grove.radius, float(grove.ground)))
	var sides: Vector4 = Vector4.ZERO
	for lane in lanes:
		var out: Vector2 = lane.direction()
		sides += Vector4(maxf(-out.y, 0.0), maxf(out.x, 0.0), maxf(out.y, 0.0), maxf(-out.x, 0.0))
	material.set_shader_parameter("path_segments", segments)
	material.set_shader_parameter("path_widths", widths)
	material.set_shader_parameter("path_count", segments.size())
	material.set_shader_parameter("groves", circles)
	material.set_shader_parameter("lane_sides", sides)
	material.set_shader_parameter("pond", Vector3(pond_centre.x, pond_centre.y, pond_radius))
	material.set_shader_parameter("lake_line", lake_line)
	material.set_shader_parameter("shore", shore)
	material.set_shader_parameter("ring_middle", ring_middle)
	material.set_shader_parameter("ring_radius", ring_radius)
	material.set_shader_parameter("clearing_radius", CLEARING_RADIUS)


static func _segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)
