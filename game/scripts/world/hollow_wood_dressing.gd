class_name HollowWoodDressing
extends WorldDressing

## HollowWoodDressing
##
## What only Hollow Wood has, beside what WorldDressing builds for every
## campsite. The camp is a homestead: the tent, woodpile, stall and well,
## with the small things round them (HollowWoodYard). The groves:
##
##   NW  Pine Grove     pines, needle litter, ferns, an old giant pine
##   NE  Stony Pond     a pond with reeds, rocks and clay banks
##   SW  Woodlot        broadleaf trees, cut stumps, a woodpile
##   SE  Fairy Ring     berry bushes, flowers, a giant old stump in a ring of toadstools
##
## The old road runs out south along the south lane. Where all this lies is
## in resources/campsites/hollow_wood.tres; the props stand here.

const WATER_SHADER: Shader = preload("res://shaders/pond_water.gdshader")

## Where _rng goes on for what comes after the camp's decor, the pond's
## stones, the old stump and the groves: none of it moves when something
## before it is placed differently.
const GROVES_STATE: int = -607302921812080681
const POND_STATE: int = 7338045974945257088
const RING_STATE: int = -6910974567739729354
const ROAD_STATE: int = 3544953976901061476

var _yard: HollowWoodYard = null


func _nooks() -> Array[Vector2]:
	return HollowWoodYard.NOOKS


func _is_bare(p: Vector2) -> bool:
	return _yard.covers(p) or super._is_bare(p)


func _grove_plants() -> GrovePlants:
	return HollowWoodPlants.new(campsite, _blocked)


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
	_yard = HollowWoodYard.new(campsite, _blocked)
	_yard.build(self)


## NW: a stand of tall green pines round one giant old pine, a fallen
## log and toadstools in the needle litter.
func _build_pine_grove() -> void:
	_landmark("custom/pine_d.glb", Vector2(-15.0, -14.2), 1.8, 1.0)
	_spawn_model("custom/log_seat.glb", Vector3(-12.7, 0, -6.9), 2.1, 0.5)
	_scatter_grove(0, GREEN_PINES, 9, 13.5, 0.85, 1.25, 1.4, true)
	_scatter_grove(0, [TOADSTOOLS], 4, 9.0, 0.7, 1.1, 0.8)


## NE: the pond, ringed with stones (its reeds and lily pads are
## HollowWoodPlants'), clay banks (the resource nodes) and boulders and
## pines behind.
func _build_pond() -> void:
	var centre: Vector2 = campsite.pond_centre
	var water: MeshInstance3D = MeshInstance3D.new()
	water.name = "Pond"
	water.mesh = _make_pond_mesh(campsite.pond_radius + 0.25)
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
	cylinder.radius = campsite.pond_radius - 0.2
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
		var rim: Vector2 = centre + Vector2.from_angle(a) * (campsite.pond_radius + _rng.randf_range(0.0, 0.35))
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
## bushes. The ring of toadstools round it is HollowWoodPlants'; the
## mushroom patches grow in it.
## The landmark is low on purpose: the sun casts shadows north, and
## anything tall here would darken the east lane and hide the kids.
func _build_fairy_ring() -> void:
	_landmark("custom/tree_stump.glb", campsite.ring_middle, 2.6, 1.3)
	_rng.state = RING_STATE
	_scatter_grove(3, [BUSH], 6, 8.0, 0.7, 1.05, 1.0)
	_scatter_grove(3, BROADLEAF, 4, 14.5, 0.9, 1.2, 1.6, true)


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
