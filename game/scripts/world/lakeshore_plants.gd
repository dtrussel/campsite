class_name LakeshorePlants
extends GrovePlants

## LakeshorePlants
##
## What grows only at the Lakeshore, beside the ferns: reeds along the
## north-west shore, with lily pads before them.

## Beds of reeds: the middle of each along the shore, and how many clumps.
const REED_BEDS: Array = [[-18.2, 6], [-16.2, 7], [-12.4, 9], [-8.0, 6], [-5.4, 3], [17.6, 4]]
## [x, metres out from the waterline]
const PADS: Array = [[-17.3, 1.6], [-14.4, 1.3], [-13.5, 2.3], [-10.9, 1.5], [-9.8, 2.6], [-7.0, 1.7]]


func _reed_spots() -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	for bed: Array in REED_BEDS:
		for i in int(bed[1]):
			var x: float = bed[0] + (i - (bed[1] - 1) * 0.5) * 0.34
			var p: Vector2 = Vector2(x, _campsite.lake_edge(x) + (0.3 if i % 2 == 0 else -0.25))
			if not _taken.call(p, 0.2):
				spots.append(PlantField.standing(p, _rng.randf_range(0.8, 1.15), _rng.randf() * TAU))
	return spots


func _pad_spots() -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	for pad: Array in PADS:
		var spot: Transform3D = PlantField.standing(Vector2(pad[0], _campsite.lake_edge(pad[0]) - pad[1]), _rng.randf_range(0.85, 1.15), _rng.randf() * TAU)
		spot.origin.y = 0.04
		spots.append(spot)
	return spots
