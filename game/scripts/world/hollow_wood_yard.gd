class_name HollowWoodYard
extends CampYard

## HollowWoodYard
##
## The small things that make Hollow Wood's yard a home, each beside the prop it
## belongs to: what the kids were just busy with, and stones where feet
## have worn the ground.

const PLAN: Dictionary = {
	# A story and an apple before the tent; the boots stay outside.
	"Blanket": [[-1.95, -1.5, -38.0, 0.0]],
	"Boots": [[-2.85, -1.0, 12.0, 0.0]],
	# The soapbox cart, one wheel off, with the boards and rope for it.
	"Cart": [[-4.0, 1.55, 14.0, 0.0]],
	"Board": [[-3.45, 0.5, 8.0, 0.0], [-3.4, 0.27, 2.0, 0.0], [-3.5, 0.4, -14.0, 0.05]],
	"Rope": [[-2.95, 1.35, 40.0, 0.0], [5.2, 2.75, 200.0, 0.0]],
	# Firewood, split this morning.
	"ChoppingBlock": [[3.75, -1.1, 0.0, 0.0]],
	"Kindling": [[4.25, -2.2, 15.0, 0.0]],
	# Two places by the fire, and what is still to go into the pot.
	"Supper": [[-1.3, 1.05, -20.0, 0.0], [2.3, 0.75, 30.0, 0.0]],
	"CuttingBoard": [[0.75, -1.75, 8.0, 0.0]],
	"Basket": [[2.45, -1.0, 0.0, 0.0], [2.75, -5.0, 70.0, 0.0], [3.25, -4.75, 200.0, 0.0]],
	# Washing day at the well.
	"Washtub": [[5.35, 3.75, 10.0, 0.0]],
}
## The same out in the groves: a day's work left lying in the Woodlot, and
## stepping stones to the water. Only kinds that the yard has as well.
const GROVES: Dictionary = {
	"ChoppingBlock": [[-11.35, 5.0, 60.0, 0.0]],
	"Kindling": [[-11.1, 6.35, 100.0, 0.0]],
	"Board": [[-13.3, 7.5, 68.0, 0.0], [-13.05, 7.65, 80.0, 0.05]],
	"FlagstoneA": [[9.05, -9.3, 20.0, 0.0], [9.65, -9.95, 75.0, 0.0]],
	"FlagstoneB": [[9.3, -9.65, 120.0, 0.0]],
	"Pebbles": [[8.7, -10.6, 0.0, 0.0], [10.3, -8.6, 70.0, 0.0], [11.6, -8.45, 140.0, 0.0], [15.6, -10.6, 200.0, 0.0], [8.15, -11.6, 310.0, 0.0]],
}
## Paving round the well: metres from its middle, how many stones, and how
## many of them time has left.
const WELL: Vector2 = Vector2(6.8, 3.7)
const WELL_RINGS: Array = [[1.24, 11, 1.0], [1.8, 16, 0.85]]
## Stepping stones from the well to the yard, and the stall's threshold.
const STEPS: Array[Vector2] = [Vector2(4.55, 2.55), Vector2(3.95, 2.2), Vector2(2.95, -4.4), Vector2(3.6, -4.25), Vector2(4.25, -4.15)]
const PEBBLES: int = 16
## Tufts of grass that nobody treads on: at the feet of what stands in
## the yard (GrassField).
const NOOKS: Array[Vector2] = [Vector2(3.7, -2.95), Vector2(2.35, -2.75), Vector2(3.5, -2.2), Vector2(-5.15, -0.3), Vector2(-4.35, 0.35),
	Vector2(-4.95, 0.55), Vector2(-4.3, -1.6), Vector2(-3.6, -1.15), Vector2(-0.45, -3.85), Vector2(-1.35, -3.75), Vector2(-2.4, 3.2),
	Vector2(3.4, 1.5)]


func _lay_out(models: Node) -> void:
	_lay_all(models, PLAN)
	_pave(models)
	_strew_pebbles(models, PEBBLES)
	_shade()
	_lay_all(models, GROVES)


## Uneven rings of flagstones, their long sides along the ring.
func _pave(models: Node) -> void:
	var things: Array = _room.duplicate()
	for ring: Array in WELL_RINGS:
		for i in int(ring[1]):
			var angle: float = TAU * (i + _rng.randf_range(-0.12, 0.12)) / int(ring[1])
			var p: Vector2 = WELL + Vector2.from_angle(angle) * float(ring[0]) * _rng.randf_range(0.97, 1.05)
			var turn: float = -angle + PI * 0.5 + _rng.randf_range(-0.2, 0.2)
			var is_left: bool = _rng.randf() < float(ring[2])
			_lay_stone(models, p, turn, _rng.randf_range(0.92, 1.08), is_left and not _is_laid(p, 0.1, things))
	for p in STEPS:
		_lay_stone(models, p, _rng.randf() * TAU, _rng.randf_range(0.85, 1.0), true)


func _lay_stone(models: Node, p: Vector2, turn: float, size: float, is_left: bool) -> void:
	var kind: String = "FlagstoneA" if _rng.randf() < 0.6 else "FlagstoneB"
	if is_left and not _taken.call(p, 0.25):
		_lay(models, kind, p, turn, size)
