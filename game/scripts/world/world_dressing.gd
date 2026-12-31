extends Node3D

## WorldDressing
##
## Builds the non-interactive art around the play area at load time,
## deterministically (fixed seed), following the map plan in WorldLayout:
## a camp yard in a forest clearing, four themed groves
## in the corners between the mob lanes, footpaths out to them and the
## old road south. It builds:
##   - the painted ground's paths and grove grounds (via WorldLayout),
##   - the grass (GrassField), the bushes that frame the camp
##     (BushField), wildflowers (FlowerField), thickest round the Fairy
##     Ring, and what grows only in the groves (GrovePlants),
##   - each grove's dressing and landmark: the giant pine, the pond,
##     the woodcutters' stumps and woodpile, the old stump's fairy ring,
##   - a forest wall that matches the grove behind it, with gaps where
##     the mob lanes come in (dead trees and jack-o'-lanterns there),
##   - the camp props, the homestead decor and the small things that lie
##     round them in the yard (YardField).
## Nothing here affects gameplay except the colliders of the tent,
## woodpile, stall, well and pond. Solid decor stays off the mob lanes.

const WATER_SHADER: Shader = preload("res://shaders/pond_water.gdshader")
## The camp's wood is deeper and redder than the dirt it stands on, so
## each keeps its own colour by day. The wooden buildings have the same
## tint in their scenes, and the tent's canvas has its own in Cosmetics.
const WOOD_TINT: Color = Color(0.82, 0.71, 0.66)
## Stones that are only there to look at are darker and cooler than the
## warm, pale rocks that one can gather.
const STONE_TINT: Color = Color(0.7, 0.75, 0.78)
const WOODEN: PackedStringArray = ["crate", "barrel", "camp_sign", "log_seat", "stump_seat", "lantern_post", "woodpile",
	"cook_tripod", "market_stall"]

## Low things that one can build on: they make way (MakesWay). Trees,
## posts and what blocks the way stay. Up to LARGEST_SMALL in scale, or
## LARGEST_STONE.
const SMALL: PackedStringArray = ["crate", "barrel", "water_bucket", "log_seat", "stump_seat", "cook_tripod", "camp_lantern",
	"tree_stump", "pumpkin_small", "rock_a", "rock_b", "rock_c"]
const LARGEST_SMALL: float = 1.5
const LARGEST_STONE: float = 0.6

## Where _rng goes on for what comes after the camp's decor, the pond's
## stones, the old stump and the groves, and for the forest: none of it
## moves when something before it is placed differently.
const GROVES_STATE: int = -607302921812080681
const POND_STATE: int = 7338045974945257088
const RING_STATE: int = -6910974567739729354
const ROAD_STATE: int = 3544953976901061476
const BORDER_STATE: int = 7264902402324706588

## Among the models to scatter: a bush, which BushField grows there.
const BUSH: String = "bush"
## And toadstools, which GrovePlants grows.
const TOADSTOOLS: String = "toadstools"

@export var dressing_seed: int = 1337
@export var border_inner: float = 21.5
@export var border_outer: float = 36.0
## Mob spawn directions (degrees) get the haunted props.
@export var spawn_angles: PackedFloat32Array = PackedFloat32Array([0.0, 90.0, 180.0, 270.0])

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _keep_out: Array = []  # [Vector2 center, float radius]
var _scene_cache: Dictionary = {}
var _wild_bushes: Array[Transform3D] = []
var _wild_toadstools: Array[Transform3D] = []


func _ready() -> void:
	_rng.seed = dressing_seed
	_collect_keep_out()
	_apply_ground()
	_build_camp()
	_build_groves()
	var yard: YardField = YardField.new(_blocked)
	yard.build(self)
	var bare: Callable = func(p: Vector2) -> bool: return yard.covers(p) or WorldLayout.on_shore(p)
	GrassField.new(_blocked, bare).build(self, YardField.NOOKS)
	var groves: GrovePlants = GrovePlants.new(_blocked)
	groves.build(self, _wild_toadstools)
	_rng.state = BORDER_STATE
	_build_border()
	_build_haunted_edges()
	var bushes: BushField = BushField.new(_blocked)
	bushes.build(self, _wild_bushes + groves.bushes(true), groves.bushes(false))
	bushes.build_wall(self)
	FlowerField.new(_blocked, bare).build(self, bushes.beds, groves.beds)


func _apply_ground() -> void:
	var ground: MeshInstance3D = get_parent().get_node_or_null("Ground/GroundMesh") as MeshInstance3D
	if ground == null:
		return
	var material: ShaderMaterial = ground.get_surface_override_material(0) as ShaderMaterial
	if material != null:
		GroundPaint.apply_to(material)
		GroundGlow.light(ground, material)


## True when `p` (x, z) lies on a footpath or the road (plus `margin`).
func on_path(p: Vector2, margin: float = 0.0) -> bool:
	return WorldLayout.on_path(p, margin)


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

## The wall behind each grove matches it: pines behind the Pine Grove,
## pines and boulders behind the pond, broadleaf woods behind the
## Woodlot and the Fairy Ring. [path, min scale, max scale]
const WALL_NEAR: Dictionary = {
	WorldLayout.Zone.PINE_GROVE: [["custom/pine_c.glb", 0.85, 1.15], ["custom/pine_d.glb", 0.85, 1.15],
		["custom/pine_c.glb", 0.9, 1.2], ["custom/tree_c.glb", 0.85, 1.05]],
	WorldLayout.Zone.STONY_POND: [["custom/pine_c.glb", 0.85, 1.15], ["custom/pine_d.glb", 0.85, 1.15],
		["custom/rock_a.glb", 1.3, 2.0], ["custom/rock_b.glb", 1.3, 2.0], ["custom/tree_a.glb", 0.85, 1.05]],
	WorldLayout.Zone.WOODLOT: [["custom/tree_a.glb", 0.85, 1.15], ["custom/tree_b.glb", 0.85, 1.15],
		["custom/tree_c.glb", 0.85, 1.15], ["custom/pine_d.glb", 0.85, 1.0]],
	WorldLayout.Zone.BERRY_HOLLOW: [["custom/tree_a.glb", 0.85, 1.15], ["custom/tree_b.glb", 0.85, 1.15],
		["custom/tree_c.glb", 0.85, 1.15], [BUSH, 1.4, 2.0]],
}
const WALL_FAR: Dictionary = {
	WorldLayout.Zone.PINE_GROVE: [["custom/pine_c.glb", 1.1, 1.5], ["custom/pine_d.glb", 1.1, 1.5],
		["custom/pine_d.glb", 1.2, 1.6]],
	WorldLayout.Zone.STONY_POND: [["custom/pine_c.glb", 1.1, 1.5], ["custom/pine_d.glb", 1.1, 1.5],
		["custom/rock_b.glb", 2.2, 3.2], ["custom/pine_c.glb", 1.2, 1.6]],
	WorldLayout.Zone.WOODLOT: [["custom/tree_a.glb", 1.1, 1.5], ["custom/tree_b.glb", 1.1, 1.5],
		["custom/tree_c.glb", 1.1, 1.5], ["custom/tree_b.glb", 1.2, 1.5]],
	WorldLayout.Zone.BERRY_HOLLOW: [["custom/tree_a.glb", 1.1, 1.5], ["custom/tree_b.glb", 1.1, 1.5],
		["custom/tree_c.glb", 1.1, 1.5], ["custom/tree_a.glb", 1.2, 1.5]],
}
## The same trees again behind the wall, for close_horizon().
const HORIZON_TREES: int = 56
const HORIZON: Dictionary = {
	WorldLayout.Zone.PINE_GROVE: GREEN_PINES,
	WorldLayout.Zone.STONY_POND: GREEN_PINES,
	WorldLayout.Zone.WOODLOT: BROADLEAF,
	WorldLayout.Zone.BERRY_HOLLOW: BROADLEAF,
}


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
		if _lane_gap(p, 3.6):
			continue
		_place_far(WALL_NEAR[WorldLayout.corner_zone(p)], p)
	# Middle ring: denser woods behind.
	for i in range(70):
		var angle: float = _rng.randf() * TAU
		var p: Vector2 = _square_ring(angle, _rng.randf_range(border_inner + 3.0, border_outer - 6.0))
		if _lane_gap(p, 2.4):
			continue
		_place_far(WALL_FAR[WorldLayout.corner_zone(p)], p)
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


## True near a lane axis: the forest opens there for the mob trails.
func _lane_gap(p: Vector2, half_width: float) -> bool:
	return absf(p.x) < half_width or absf(p.y) < half_width


## True where a tree of the wall would stand before who comes in: the
## camera looks north.
func _hides_play(p: Vector2) -> bool:
	return (p.y > absf(p.x) and (p.y < TALL_SOUTH_WALL or absf(p.x) < LANE_VIEW)) or (p.y > 0.0 and p.y < LANE_VIEW)


## One of `models` past the play area, where shadows may be left out.
func _place_far(models: Array, p: Vector2) -> void:
	var pick: Array = models[_rng.randi() % models.size()]
	var size: float = _rng.randf_range(pick[1], pick[2])
	var yaw: float = _rng.randf() * TAU
	if _hides_play(p):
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
		var pick: Array = HORIZON[WorldLayout.corner_zone(p)]
		_add_far(pick[woods.randi() % pick.size()], p, woods.randf_range(1.3, 1.8), woods.randf() * TAU)


# --- Haunted lane mouths near the mob spawns -------------------------------

## Where each lane leaves the forest: a ragged gate of dead trees either
## side of the trail, and a glowing jack-o'-lantern by it. All of it
## stands beside the lane, not in it, and further back where it would
## stand before the mobs. The jack-o'-lanterns grin at the camera.
func _build_haunted_edges() -> void:
	var dead: Array = ["custom/dead_tree_a.glb", "custom/dead_tree_b.glb", "custom/dead_tree_c.glb"]
	for spawn_angle in spawn_angles:
		var base: float = deg_to_rad(spawn_angle)
		var dir: Vector3 = Vector3(sin(base), 0, -cos(base))
		var side: Vector3 = Vector3(-dir.z, 0, dir.x)
		for i in range(6):
			var along: float = _rng.randf_range(18.4, 23.6) + (1.5 if dir.z > 0.0 else 0.0)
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


# --- Camp ------------------------------------------------------------------

func _build_camp() -> void:
	var tent: Node3D = _spawn_model("custom/tent.glb", Vector3(-3.4, 0, -2.7), 1.25, deg_to_rad(125.0))
	if tent != null:
		# The badge-unlocked tent colour (Cosmetics), styled a frame later.
		tent.set_meta(Stylize.TINT_META, Cosmetics.tent_tint())
		tent.add_to_group(&"tent")
	_add_blocker(tent, Vector3(2.8, 2.0, 2.4))
	var logs: Node3D = _spawn_model("custom/woodpile.glb", Vector3(3.0, 0, -2.5), 1.0, deg_to_rad(-25.0))
	_add_blocker(logs, Vector3(1.3, 0.8, 0.8))
	_spawn_model("custom/crate.glb", Vector3(-5.3, 0, -0.8), 0.9, 0.4)
	_spawn_model("custom/crate.glb", Vector3(-4.7, 0, 0.1), 0.65, 1.1)
	_spawn_model("custom/barrel.glb", Vector3(-5.8, 0, 0.5), 0.9, 0.0)
	_spawn_model("custom/water_bucket.glb", Vector3(5.75, 0, 4.55), 1.0, 0.0)
	_build_homestead(tent)
	_rng.state = GROVES_STATE
	for pos in [Vector3(-2.1, 0, 2.9), Vector3(3.1, 0, 1.2)]:
		var lantern: Node3D = _spawn_model("custom/camp_lantern.glb", pos, 1.0, _rng.randf() * TAU)
		if lantern != null:
			var light: OmniLight3D = OmniLight3D.new()
			light.light_color = Color(1.0, 0.75, 0.4)
			light.light_energy = 0.9
			light.omni_range = 4.0
			light.position = Vector3(0, 0.75, 0)
			lantern.add_child(light)


## The cozy decor of concept 01/02. Lantern
## posts mark where the footpaths and the road leave the yard. Warm lights in
## the lantern posts and inside the tent make the night pools of light of
## concept 03.
func _build_homestead(tent: Node3D) -> void:
	_spawn_model("custom/log_seat.glb", Vector3(-1.95, 0, 0.7), 1.0, deg_to_rad(75.0))
	_spawn_model("custom/stump_seat.glb", Vector3(1.75, 0, 1.25), 0.95, 0.4)
	_spawn_model("custom/stump_seat.glb", Vector3(0.35, 0, 2.15), 0.8, 1.9)
	_spawn_model("custom/cook_tripod.glb", Vector3(1.7, 0, -1.7), 1.0, 0.3)
	# The signpost stands where the road and the woodlot path part.
	_spawn_model("custom/camp_sign.glb", Vector3(-2.5, 0, 5.4), 1.0, deg_to_rad(20.0))
	for spot in [Vector3(3.2, 0, 5.7), Vector3(-3.0, 0, -7.0), Vector3(-0.9, 0, 6.6), Vector3(7.0, 0, -2.6)]:
		var lamp: Node3D = _spawn_model("custom/lantern_post.glb", spot, 1.0, _rng.randf_range(-0.6, 0.6) + PI)
		if lamp != null:
			lamp.add_child(_warm_light(Vector3(0.44, 1.36, 0.0), 1.6, 5.5))
	var stall: Node3D = _spawn_model("custom/market_stall.glb", Vector3(3.9, 0, -5.7), 1.0, deg_to_rad(-15.0))
	_add_blocker(stall, Vector3(2.0, 1.0, 1.1))
	var well: Node3D = _spawn_model("custom/stone_well.glb", Vector3(6.8, 0, 3.7), 1.0, deg_to_rad(10.0))
	_add_blocker(well, Vector3(1.6, 1.0, 1.6))
	if tent != null:
		tent.add_child(_warm_light(Vector3(-0.55, 0.5, 0.0), 0.8, 2.6))


# --- Groves ----------------------------------------------------

func _build_groves() -> void:
	_build_pine_grove()
	_build_pond()
	_build_woodlot()
	_build_fairy_ring()
	# Small stones along the road's verges.
	_rng.state = ROAD_STATE
	for i in range(10):
		var z: float = _rng.randf_range(7.0, 19.0)
		var x: float = _rng.randf_range(1.4, 2.4) * (1.0 if i % 2 == 0 else -1.0)
		var p: Vector2 = Vector2(x, z)
		if _clear(p, 0.3, false):
			_spawn_model(BOULDERS[_rng.randi() % 3], Vector3(p.x, 0, p.y), _rng.randf_range(0.22, 0.35), _rng.randf() * TAU)


## NW: a stand of tall green pines round one giant old pine, a fallen
## log and toadstools in the needle litter.
func _build_pine_grove() -> void:
	_landmark("custom/pine_d.glb", Vector2(-15.0, -14.2), 1.8, 1.0)
	MakesWay.join(_spawn_model("custom/log_seat.glb", Vector3(-12.7, 0, -6.9), 2.1, 0.5))
	_scatter_grove(0, GREEN_PINES, 9, 13.5, 0.85, 1.25, 1.4, true)
	_scatter_grove(0, [TOADSTOOLS], 4, 9.0, 0.7, 1.1, 0.8)


## NE: the pond, ringed with stones (its reeds and lily pads are
## GrovePlants'), clay banks (the resource nodes) and boulders and pines behind.
func _build_pond() -> void:
	var centre: Vector2 = WorldLayout.POND_CENTRE
	var water: MeshInstance3D = MeshInstance3D.new()
	water.name = "Pond"
	water.mesh = _make_pond_mesh(WorldLayout.POND_RADIUS + 0.25)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = WATER_SHADER
	water.material_override = material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = Vector3(centre.x, 0.03, centre.y)
	add_child(water)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var cylinder: CylinderShape3D = CylinderShape3D.new()
	cylinder.radius = WorldLayout.POND_RADIUS - 0.2
	cylinder.height = 1.0
	shape.shape = cylinder
	shape.position = Vector3(0, 0.5, 0)
	body.add_child(shape)
	add_child(body)
	body.position = Vector3(centre.x, 0, centre.y)
	# Stones round the rim, leaving the shore open where the path arrives.
	var approach: float = (Vector2(9.0, -9.0) - centre).angle()
	for i in range(0, 26, 2):
		var a: float = TAU * float(i) / 26.0 + _rng.randf_range(-0.08, 0.08)
		if absf(angle_difference(a, approach)) < 0.6:
			continue
		var rim: Vector2 = centre + Vector2.from_angle(a) * (WorldLayout.POND_RADIUS + _rng.randf_range(0.0, 0.35))
		_spawn_model(BOULDERS[_rng.randi() % 3], Vector3(rim.x, 0, rim.y), _rng.randf_range(0.3, 0.55), _rng.randf() * TAU)
	_rng.state = POND_STATE
	_scatter_grove(1, BOULDERS, 6, 14.5, 0.9, 1.6, 1.4)
	_scatter_grove(1, GREEN_PINES, 4, 15.5, 0.85, 1.15, 1.4, true)


## SW: the woodcutters' glade: cut stumps among the standing trees, a
## stacked woodpile, a chopping stump and a felled trunk, with taller
## woods behind.
func _build_woodlot() -> void:
	var pile: Node3D = _spawn_model("custom/woodpile.glb", Vector3(-12.4, 0, 6.4), 1.1, deg_to_rad(70.0))
	_add_blocker(pile, Vector3(1.4, 0.8, 0.9))
	_spawn_model("custom/stump_seat.glb", Vector3(-10.4, 0, 5.2), 1.0, 0.8)
	_spawn_model("custom/log_seat.glb", Vector3(-9.0, 0, 13.4), 1.5, deg_to_rad(-30.0))
	_scatter_grove(2, ["custom/tree_stump.glb"], 6, 7.5, 0.85, 1.15, 0.9)
	_scatter_grove(2, BROADLEAF, 5, 14.5, 0.9, 1.2, 1.6, true)


## SE, the Fairy Ring: a lush dell round a giant old stump, with flowering
## bushes. The ring of toadstools round it is GrovePlants'; the mushroom
## patches grow in it.
## The landmark is low on purpose: the sun casts shadows north, and
## anything tall here would darken the east lane and hide the kids.
func _build_fairy_ring() -> void:
	_landmark("custom/tree_stump.glb", WorldLayout.OLD_STUMP, 2.6, 1.3)
	_rng.state = RING_STATE
	_scatter_grove(3, [BUSH], 6, 8.0, 0.7, 1.05, 1.0)
	_scatter_grove(3, BROADLEAF, 4, 14.5, 0.9, 1.2, 1.6, true)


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
	var grove: Array = WorldLayout.GROVES[index]
	var placed: int = 0
	var tries: int = 0
	while placed < count and tries < count * 30:
		tries += 1
		var p: Vector2 = grove[1] + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * (float(grove[2]) + 3.0)
		if p.length() < min_r or maxf(absf(p.x), absf(p.y)) > border_inner or not _clear(p, spacing):
			continue
		if tall and p.y > 0.0 and p.y < TALL_SOUTH_LIMIT:
			continue
		_keep_out.append([p, spacing * 0.5])
		var path: String = paths[_rng.randi() % paths.size()]
		_spawn_model(path, Vector3(p.x, 0, p.y), _rng.randf_range(min_s, max_s), _rng.randf() * TAU)
		placed += 1


# --- Water ------------------------------------------------------------------

## A flat disc with a softly wobbling shoreline. UV.x carries the
## distance from the centre (0) to the shore (1) for the water shader.
func _make_pond_mesh(radius: float) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments: int = 40
	var rim: Array = []
	for k in range(segments):
		var a: float = TAU * float(k) / segments
		var wobble: float = 1.0 + 0.07 * sin(a * 3.0 + 0.6) + 0.04 * sin(a * 7.0 + 1.3)
		rim.append(Vector3(cos(a), 0, sin(a)) * radius * wobble)
	for k in range(segments):
		var r0: Vector3 = rim[k]
		var r1: Vector3 = rim[(k + 1) % segments]
		for ring in range(2):
			# Two rings: an inner disc and an outer band, so the shore
			# gradient interpolates smoothly.
			var f0: float = 0.6 if ring == 1 else 0.0
			var f1: float = 1.0 if ring == 1 else 0.6
			var quad: Array = [[r0 * f0, f0], [r1 * f0, f0], [r1 * f1, f1], [r0 * f1, f1]]
			var tris: Array = [quad[0], quad[2], quad[1], quad[0], quad[3], quad[2]] if ring == 1 else [quad[0], quad[3], quad[2]]
			for v in tris:
				st.set_uv(Vector2(v[1], 0.0))
				st.set_normal(Vector3.UP)
				st.add_vertex(v[0])
	return st.commit()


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
## spots, footpaths and the pond, and (with `keep_lanes_open`) out of the
## mob lanes.
func _clear(p: Vector2, margin: float, keep_lanes_open: bool = true) -> bool:
	if _blocked(p, margin) or on_path(p, margin * 0.5 + 0.2) or WorldLayout.in_pond(p, margin * 0.5 + 0.3):
		return false
	return not (keep_lanes_open and WorldLayout.in_lane(p, margin * 0.5))


func _spawn_model(path: String, position: Vector3, uniform_scale: float, yaw: float) -> Node3D:
	if path == BUSH:
		_wild_bushes.append(BushField.standing(Vector2(position.x, position.z), uniform_scale, yaw))
		return null
	if path == TOADSTOOLS:
		_wild_toadstools.append(BushField.standing(Vector2(position.x, position.z), uniform_scale, yaw))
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
	if (path.contains("tree_") or path.contains("pine_") or path.contains("bush")) and not path.contains("dead"):
		node.set_meta(Stylize.FOLIAGE_META, true)
	if path.contains("rock_"):
		node.set_meta(Stylize.TINT_META, STONE_TINT)
	if WOODEN.has(path.get_file().get_basename()):
		node.set_meta(Stylize.TINT_META, WOOD_TINT)
	if SMALL.has(path.get_file().get_basename()) and uniform_scale <= (LARGEST_STONE if path.contains("rock_") else LARGEST_SMALL):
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
