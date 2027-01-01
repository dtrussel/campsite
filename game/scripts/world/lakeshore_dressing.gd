class_name LakeshoreDressing
extends WorldDressing

## LakeshoreDressing
##
## What only the Lakeshore has, beside what WorldDressing builds for every
## campsite: the lake on its north side, the kids' camp, and its corners:
##
##   NW  reeds and mud
##   NE  boulders and gravel
##   SE  a washed-out old camp
##   SW  stumps under a few trees
##
## Where all this lies is in resources/campsites/lakeshore.tres; the props
## stand here, the small things in LakeshoreYard, and the reeds in
## LakeshorePlants.

## Its groves, by their place in the definition.
enum Corner { REEDS, BOULDERS, OLD_CAMP, STUMPS }

## Where _rng goes on for each part, so that none of it moves when something
## before it is placed differently.
const LANDING_STATE: int = 41
const BOULDERS_STATE: int = 42
const OLD_CAMP_STATE: int = 43
const STUMPS_STATE: int = 44

var _yard: LakeshoreYard = null


func _is_bare(p: Vector2) -> bool:
	return _yard.covers(p) or super._is_bare(p)


func _grove_plants() -> GrovePlants:
	return LakeshorePlants.new(campsite, _blocked)


func _build_camp() -> void:
	add_child(Lake.new(campsite))
	var tent: Node3D = _pitch_tent(Vector3(3.5, 0, -2.8), deg_to_rad(55.0))
	if tent != null:
		tent.add_child(_warm_light(Vector3(-0.55, 0.5, 0.0), 0.8, 2.6))
	_spawn_model("custom/log_seat.glb", Vector3(-1.95, 0, 0.6), 1.0, deg_to_rad(80.0))
	_spawn_model("custom/stump_seat.glb", Vector3(1.8, 0, 1.2), 0.95, 0.4)
	_spawn_model("custom/cook_tripod.glb", Vector3(-1.6, 0, -1.7), 1.0, 0.3)
	_spawn_model("custom/crate.glb", Vector3(5.5, 0, -0.9), 0.9, 0.4)
	_spawn_model("custom/barrel.glb", Vector3(-4.6, 0, -2.6), 0.9, 0.0)
	for spot in [Vector3(-2.2, 0, 2.8), Vector3(3.1, 0, 1.3)]:
		_camp_lantern(spot)
	for spot in [Vector3(1.9, 0, -7.0), Vector3(-7.0, 0, -4.2), Vector3(-2.2, 0, 7.0)]:
		_lantern_post(spot)


func _build_groves() -> void:
	_build_landing()
	_build_boulders()
	_build_old_camp()
	_build_stumps()
	_yard = LakeshoreYard.new(campsite, _blocked)
	_yard.build(self)


## Stones along the waterline, more of them to the east; none where the path
## from the camp comes down to it.
func _build_landing() -> void:
	_rng.state = LANDING_STATE
	for i in 34:
		var x: float = lerpf(-19.0, 19.0, sqrt(_rng.randf()))
		var p: Vector2 = Vector2(x, campsite.lake_edge(x) - _rng.randf_range(0.0, 0.5))
		var size: float = _rng.randf_range(0.3, 0.6)
		var yaw: float = _rng.randf() * TAU
		if not campsite.on_path(p, 0.9) and not _blocked(p, 0.4):
			_spawn_model(BOULDERS[_rng.randi() % 3], Vector3(p.x, 0, p.y), size, yaw)


func _build_boulders() -> void:
	_rng.state = BOULDERS_STATE
	_scatter_grove(Corner.BOULDERS, BOULDERS, 7, 9.0, 0.5, 0.9, 1.3)


func _build_old_camp() -> void:
	_rng.state = OLD_CAMP_STATE
	_spawn_model("custom/crate.glb", Vector3(10.4, 0, 11.4), 0.9, 0.5)
	_spawn_model("custom/crate.glb", Vector3(14.4, 0, 10.2), 0.7, 1.3)
	_spawn_model("custom/barrel.glb", Vector3(11.2, 0, 13.2), 0.9, 0.0)
	_spawn_model("custom/log_seat.glb", Vector3(14.2, 0, 13.4), 1.3, 0.7)
	_scatter_grove(Corner.OLD_CAMP, [BUSH], 4, 8.0, 0.7, 1.05, 1.0)


func _build_stumps() -> void:
	_rng.state = STUMPS_STATE
	_scatter_grove(Corner.STUMPS, ["custom/tree_stump.glb"], 7, 7.5, 0.85, 1.15, 0.9)
	_scatter_grove(Corner.STUMPS, BROADLEAF, 3, 14.5, 0.9, 1.2, 1.6, true)
