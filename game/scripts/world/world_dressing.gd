class_name WorldDressing
extends Node3D

## WorldDressing
##
## Builds a campsite's non-interactive art around the play area at load
## time, deterministically (fixed seed), following its CampsiteDefinition.
## Every campsite gets:
##   - the painted ground (GroundPaint), with its paths and grove grounds,
##   - the grass (GrassField), the bushes that frame the camp
##     (BushField), wildflowers (FlowerField) and ferns (GrovePlants),
##   - a forest wall that matches the grove before it, with gaps where
##     the mob lanes come in (dead trees and jack-o'-lanterns there).
## What only one campsite has is built by a script that extends this one,
## on the root of its scene (HollowWoodDressing, LakeshoreDressing): the camp's props in
## _build_camp(), the groves' own things in _build_groves(), and plants of
## its own in _grove_plants().
## Nothing here affects gameplay except the colliders of the few solid
## things (_add_blocker). Solid decor stays off the mob lanes.

## The camp's wood is deeper and redder than the dirt it stands on, so
## each keeps its own colour by day. The wooden buildings have the same
## tint in their scenes, and the tent's canvas has its own in Cosmetics.
const WOOD_TINT: Color = Color(0.82, 0.71, 0.66)
## Stones that are only there to look at are darker and cooler than the
## warm, pale rocks that one can gather.
const STONE_TINT: Color = Color(0.7, 0.75, 0.78)
const WOODEN: PackedStringArray = ["crate", "barrel", "camp_sign", "log_seat", "stump_seat", "lantern_post", "woodpile",
	"cook_tripod", "market_stall"]

## What one can build on: it makes way (MakesWay). Trees, posts and what
## blocks the way stay. tools/dressing_checks.gd names whatever is missing.
const BUILT_ON: PackedStringArray = ["crate", "barrel", "water_bucket", "log_seat", "stump_seat", "cook_tripod", "camp_lantern",
	"tree_stump", "pumpkin_small", "jack_o_lantern", "rock_a", "rock_b", "rock_c"]

## Where _rng goes on for the forest: none of it moves when something
## before it is placed differently.
const BORDER_STATE: int = 7264902402324706588

## Among the models to scatter: a bush, which BushField grows there.
const BUSH: String = "bush"
## And toadstools, which GrovePlants grows.
const TOADSTOOLS: String = "toadstools"

@export var dressing_seed: int = 1337
@export var border_inner: float = 21.5
@export var border_outer: float = 36.0

## The campsite it dresses; `of` sets it, before this enters the tree.
var campsite: CampsiteDefinition = null

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _keep_out: Array = []  # [Vector2 center, float radius]
var _scene_cache: Dictionary = {}
var _wild_bushes: Array[Transform3D] = []
var _wild_toadstools: Array[Transform3D] = []


## The dressing of `site`, to add to the tree.
static func of(site: CampsiteDefinition) -> WorldDressing:
	var dressing: WorldDressing = (load(site.dressing_path) as PackedScene).instantiate() as WorldDressing
	dressing.campsite = site
	return dressing


func _ready() -> void:
	_rng.seed = dressing_seed
	_collect_keep_out()
	_apply_ground()
	_build_camp()
	_build_groves()
	GrassField.new(campsite, _blocked, _is_bare).build(self, _nooks())
	var plants: GrovePlants = _grove_plants()
	plants.build(self, _wild_toadstools)
	_rng.state = BORDER_STATE
	_build_border()
	_build_haunted_edges()
	var bushes: BushField = BushField.new(campsite, _blocked)
	bushes.build(self, _wild_bushes + plants.bushes(true), plants.bushes(false))
	bushes.build_wall(self)
	FlowerField.new(campsite, _blocked, _is_bare).build(self, bushes.beds, plants.beds)


# --- What a campsite has of its own ------------------------------------------

## The camp's props.
func _build_camp() -> void:
	pass


## What stands in the groves, and whatever else lies about.
func _build_groves() -> void:
	pass


## Spots in the yard, on bare dirt, where a tuft of grass grows.
func _nooks() -> Array[Vector2]:
	return []


## Where nothing grows, though nothing stands there.
func _is_bare(p: Vector2) -> bool:
	return campsite.on_shore(p)


func _grove_plants() -> GrovePlants:
	return GrovePlants.new(campsite, _blocked)


# --- The ground ---------------------------------------------------------------

func _apply_ground() -> void:
	var ground: MeshInstance3D = get_parent().get_node_or_null("Ground/GroundMesh") as MeshInstance3D
	if ground == null:
		return
	var material: ShaderMaterial = ground.get_surface_override_material(0) as ShaderMaterial
	if material != null:
		GroundPaint.apply_to(material, campsite)
		GroundGlow.light(ground, material)


# --- Forest border ---------------------------------------------------------

const BROADLEAF: Array = ["custom/tree_a.glb", "custom/tree_b.glb", "custom/tree_c.glb"]
const GREEN_PINES: Array = ["custom/pine_c.glb", "custom/pine_d.glb"]
const BOULDERS: Array = ["custom/rock_a.glb", "custom/rock_b.glb", "custom/rock_c.glb"]
const TALL_SOUTH_LIMIT: float = 16.5
## The same for the forest wall, whose trees are taller: its edge is
## bushes there (BushField). South of every lane's mouth no tree stands,
## this far from the lane's middle.
const TALL_SOUTH_WALL: float = 21.5
const LANE_VIEW: float = 8.5

## The same trees again behind the wall, for close_horizon().
const HORIZON_TREES: int = 56


func _build_border() -> void:
	var backdrop: Array = [
		["custom/mountain_a.glb", 7.0, 9.0],
		["custom/mountain_b.glb", 7.0, 9.0],
		["custom/hill_c.glb", 6.0, 8.0],
	]
	# Inner wall: individual trees just past the play boundary, with a
	# gap where each mob lane comes in.
	for i in range(90):
		var angle: float = _rng.randf() * TAU
		var p: Vector2 = _square_ring(angle, _rng.randf_range(border_inner - 1.5, border_inner + 3.0))
		if campsite.near_lane(p, 3.6):
			continue
		_place_far(campsite.corner_grove(p).wall_near, p)
	# Middle ring: denser woods behind.
	for i in range(70):
		var angle: float = _rng.randf() * TAU
		var p: Vector2 = _square_ring(angle, _rng.randf_range(border_inner + 3.0, border_outer - 6.0))
		if campsite.near_lane(p, 2.4):
			continue
		_place_far(campsite.corner_grove(p).wall_far, p)
	# Backdrop: hills and mountains to close the horizon.
	for i in range(26):
		var angle: float = TAU * float(i) / 26.0 + _rng.randf_range(-0.08, 0.08)
		_place_far(backdrop, _square_ring(angle, _rng.randf_range(border_outer, border_outer + 8.0)))


## A point on a rounded square ring, so the border follows the square
## play area.
func _square_ring(angle: float, radius: float) -> Vector2:
	var dir: Vector2 = Vector2(cos(angle), sin(angle))
	var squareness: float = maxf(absf(dir.x), absf(dir.y))
	return dir / squareness * radius * 0.92


## True where a tree of the wall would stand before who comes in: the
## camera looks north.
func _hides_play(p: Vector2) -> bool:
	return (p.y > absf(p.x) and (p.y < TALL_SOUTH_WALL or absf(p.x) < LANE_VIEW)) or (p.y > 0.0 and p.y < LANE_VIEW)


## One of `models` past the play area, where shadows may be left out.
func _place_far(models: Array, p: Vector2) -> void:
	var pick: Array = models[_rng.randi() % models.size()]
	var size: float = _rng.randf_range(pick[1], pick[2])
	var yaw: float = _rng.randf() * TAU
	if _hides_play(p) or campsite.in_water(p, size):
		return
	_add_far(pick[0], p, size, yaw)


func _add_far(path: String, p: Vector2, size: float, yaw: float) -> void:
	var model: Node3D = _spawn_model(path, Vector3(p.x, 0.0, p.y), size, yaw)
	if model != null:
		model.add_to_group(GraphicsQuality.FAR_FOREST)
		GraphicsQuality.dress(model)


## Woods all round behind the forest wall, also where a run keeps them out
## of the camera's way (`_hides_play`). For the title and hero select,
## whose low camera looks every way and out to the horizon.
func close_horizon() -> void:
	var woods: RandomNumberGenerator = RandomNumberGenerator.new()
	woods.seed = dressing_seed
	for i in range(HORIZON_TREES):
		var angle: float = TAU * (float(i) + woods.randf_range(-0.4, 0.4)) / HORIZON_TREES
		var p: Vector2 = _square_ring(angle, border_outer + woods.randf_range(-7.0, 1.0))
		var pick: PackedStringArray = campsite.corner_grove(p).horizon
		if not campsite.in_water(p, 2.0):
			_add_far(pick[woods.randi() % pick.size()], p, woods.randf_range(1.3, 1.8), woods.randf() * TAU)


# --- Haunted lane mouths near the mob spawns -------------------------------

## Where each lane leaves the forest: a ragged gate of dead trees either
## side of the trail, and a glowing jack-o'-lantern by it. All of it
## stands beside the lane, not in it, and further back where it would
## stand before the mobs. The jack-o'-lanterns grin at the camera.
func _build_haunted_edges() -> void:
	var dead: Array = ["custom/dead_tree_a.glb", "custom/dead_tree_b.glb", "custom/dead_tree_c.glb"]
	var clockwise: Array[CampsiteLane] = campsite.lanes.duplicate()
	clockwise.sort_custom(func(a: CampsiteLane, b: CampsiteLane) -> bool: return _bearing(a) < _bearing(b))
	for lane in clockwise:
		var dir: Vector3 = Vector3(lane.direction().x, 0, lane.direction().y)
		var side: Vector3 = Vector3(-dir.z, 0, dir.x)
		for i in range(6):
			var along: float = _rng.randf_range(18.4, 23.6) + lane.gate_set_back
			var offset: float = _rng.randf_range(3.3, 5.2) * (1.0 if i % 2 == 0 else -1.0)
			var pos: Vector3 = dir * along + side * offset
			_spawn_model(dead[_rng.randi() % dead.size()], pos, _rng.randf_range(0.9, 1.3), _rng.randf() * TAU)
		var lantern_pos: Vector3 = dir * 17.5 + side * _rng.randf_range(3.5, 3.8)
		var pumpkin: Node3D = _spawn_model("custom/jack_o_lantern.glb", lantern_pos, 0.85, _rng.randf_range(-0.6, 0.6))
		if pumpkin != null:
			var glow: OmniLight3D = OmniLight3D.new()
			glow.light_color = Color(1.0, 0.5, 0.15)
			glow.light_energy = 1.2
			glow.omni_range = 3.5
			glow.position = Vector3(0, 0.6, 0)
			pumpkin.add_child(glow)
		_spawn_model("custom/pumpkin_small.glb", lantern_pos + side * 0.9 + dir * 0.4, 1.0, _rng.randf() * TAU)


## From north round by east, in radians.
func _bearing(lane: CampsiteLane) -> float:
	return fposmod(atan2(lane.spawn.x, -lane.spawn.y), TAU)


# --- Helpers for a campsite's own things ---------------------------------------

## The heroes' tent, in the colour a badge unlocked (Cosmetics).
func _pitch_tent(at: Vector3, yaw: float) -> Node3D:
	var tent: Node3D = _spawn_model("custom/tent.glb", at, 1.25, yaw)
	if tent != null:
		tent.set_meta(Stylize.TINT_META, Cosmetics.tent_tint())  # styled a frame later
		tent.add_to_group(&"tent")
	_add_blocker(tent, Vector3(2.8, 2.0, 2.4))
	return tent


func _camp_lantern(at: Vector3) -> void:
	var lantern: Node3D = _spawn_model("custom/camp_lantern.glb", at, 1.0, _rng.randf() * TAU)
	if lantern != null:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color(1.0, 0.75, 0.4)
		light.light_energy = 0.9
		light.omni_range = 4.0
		light.position = Vector3(0, 0.75, 0)
		lantern.add_child(light)


## Marks where a path leaves the yard, and lights it by night.
func _lantern_post(at: Vector3) -> void:
	var lamp: Node3D = _spawn_model("custom/lantern_post.glb", at, 1.0, _rng.randf_range(-0.6, 0.6) + PI)
	if lamp != null:
		lamp.add_child(_warm_light(Vector3(0.44, 1.36, 0.0), 1.6, 5.5))


## A large landmark model; reserves its footprint so nothing else
## crowds it.
func _landmark(path: String, p: Vector2, scale: float, footprint: float) -> Node3D:
	_keep_out.append([p, footprint])
	return _spawn_model(path, Vector3(p.x, 0, p.y), scale, _rng.randf() * TAU)


## Places `count` random models from `paths` inside grove `index`, at
## least `min_r` from the camp centre, off paths, lanes and each other.
## The camera looks north, so `tall` models in the southern groves keep
## to the back (south of z = TALL_SOUTH_LIMIT) where they cannot hide
## the kids.
func _scatter_grove(index: int, paths: Array, count: int, min_r: float, min_s: float, max_s: float, spacing: float,
		tall: bool = false) -> void:
	var grove: CampsiteGrove = campsite.groves[index]
	var placed: int = 0
	var tries: int = 0
	while placed < count and tries < count * 30:
		tries += 1
		var p: Vector2 = grove.centre + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * (grove.radius + 3.0)
		if p.length() < min_r or maxf(absf(p.x), absf(p.y)) > border_inner or not _clear(p, spacing):
			continue
		if tall and p.y > 0.0 and p.y < TALL_SOUTH_LIMIT:
			continue
		_keep_out.append([p, spacing * 0.5])
		var path: String = paths[_rng.randi() % paths.size()]
		_spawn_model(path, Vector3(p.x, 0, p.y), _rng.randf_range(min_s, max_s), _rng.randf() * TAU)
		placed += 1


func _warm_light(at: Vector3, energy: float, reach: float) -> OmniLight3D:
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.38)
	light.light_energy = energy
	light.omni_range = reach
	light.position = at
	return light


# --- Helpers -----------------------------------------------------------------

func _collect_keep_out() -> void:
	var root: Node = get_parent()
	for node in root.find_children("*", "ResourceNode", true, false):
		var n3d: Node3D = node as Node3D
		_keep_out.append([Vector2(n3d.position.x, n3d.position.z), 1.1])


func _blocked(p: Vector2, margin: float) -> bool:
	for zone in _keep_out:
		if p.distance_to(zone[0]) < float(zone[1]) + margin:
			return true
	return false


## True when solid decor may go at `p`: off resource nodes and reserved
## spots, footpaths and the water, and (with `keep_lanes_open`) out of the
## mob lanes.
func _clear(p: Vector2, margin: float, keep_lanes_open: bool = true) -> bool:
	if _blocked(p, margin) or campsite.on_path(p, margin * 0.5 + 0.2) or campsite.in_water(p, margin * 0.5 + 0.3):
		return false
	return not (keep_lanes_open and campsite.in_lane(p, margin * 0.5))


func _spawn_model(path: String, position: Vector3, uniform_scale: float, yaw: float) -> Node3D:
	if path == BUSH:
		_wild_bushes.append(PlantField.standing(Vector2(position.x, position.z), uniform_scale, yaw))
		return null
	if path == TOADSTOOLS:
		_wild_toadstools.append(PlantField.standing(Vector2(position.x, position.z), uniform_scale, yaw))
		return null
	if not _scene_cache.has(path):
		_scene_cache[path] = load("res://assets/" + path) as PackedScene
	var scene: PackedScene = _scene_cache[path]
	if scene == null:
		push_warning("WorldDressing: missing %s" % path)
		return null
	var node: Node3D = scene.instantiate() as Node3D
	node.position = position
	node.rotation.y = yaw
	node.scale = Vector3.ONE * uniform_scale
	# Hills keep their painted colours: a flat tint would wash out the
	# hand-painted texture.
	if (path.contains("tree_") or path.contains("pine_")) and not path.contains("dead"):
		node.set_meta(Stylize.FOLIAGE_META, true)
	if path.contains("rock_"):
		node.set_meta(Stylize.TINT_META, STONE_TINT)
	if WOODEN.has(path.get_file().get_basename()):
		node.set_meta(Stylize.TINT_META, WOOD_TINT)
	if BUILT_ON.has(path.get_file().get_basename()):
		MakesWay.join(node)
	add_child(node)
	return node


func _add_blocker(owner_node: Node3D, size: Vector3) -> void:
	if owner_node == null:
		return
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 4  # buildings layer: blocks characters, baked into nav
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0, size.y * 0.5, 0)
	body.add_child(shape)
	add_child(body)
	body.global_position = owner_node.global_position
	body.rotation.y = owner_node.rotation.y
	_keep_out.append([Vector2(owner_node.position.x, owner_node.position.z), maxf(size.x, size.z) * 0.5])
