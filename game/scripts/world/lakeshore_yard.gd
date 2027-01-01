class_name LakeshoreYard
extends CampYard

## LakeshoreYard
##
## The small things of the Lakeshore's yard, and what the lake washed up
## along its shore.

const PLAN: Dictionary = {
	"Blanket": [[2.25, -1.4, 30.0, 0.0]],
	"Boots": [[2.6, -1.9, 200.0, 0.0]],
	"Supper": [[-1.3, 1.0, -20.0, 0.0], [2.3, 0.7, 30.0, 0.0]],
	"Kindling": [[-2.3, -2.2, 15.0, 0.0]],
	"Basket": [[-3.9, -2.2, 70.0, 0.0]],
	"Rope": [[5.0, -1.6, 40.0, 0.0]],
}
const PEBBLES: int = 12
## Pebbles along the shore, and how far from the water they lie.
const WASHED_UP: int = 30
const SHORE_BAND: Vector2 = Vector2(0.35, 1.3)


func _lay_out(models: Node) -> void:
	_lay_all(models, PLAN)
	_strew_pebbles(models, PEBBLES)
	_shade()
	for i in WASHED_UP:
		var x: float = _rng.randf_range(-18.0, 18.0)
		var p: Vector2 = Vector2(x, _campsite.lake_edge(x) + _rng.randf_range(SHORE_BAND.x, SHORE_BAND.y))
		var turn: float = _rng.randf() * TAU
		var size: float = _rng.randf_range(0.7, 1.15)
		if not _taken.call(p, 0.9) and not _is_laid(p, 0.3, _room):
			_lay(models, "Pebbles", p, turn, size)
