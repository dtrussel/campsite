class_name HollowWoodPlants
extends GrovePlants

## HollowWoodPlants
##
## What grows only in Hollow Wood's groves, beside the ferns: beds of reeds
## and lily pads at the pond; toadstools, most of them in the ring round
## the old stump; and the bushes and flowers out there.

## Beds on the pond's shore, in degrees from east to south, and how many
## clumps stand in each. The shore where the path arrives stays open.
const REED_BEDS: Array = [[-108.0, 5], [-62.0, 7], [-18.0, 5], [22.0, 6], [178.0, 3]]
const PADS: Array[Vector2] = [Vector2(1.5, -1.2), Vector2(0.4, -1.9), Vector2(2.1, 0.1), Vector2(1.0, 1.7), Vector2(-1.7, -1.1), Vector2(-0.9, 1.0)]
## How many toadstools the ring round the old stump would have if nothing
## stood in the way.
const IN_RING: int = 15
## The brown mushrooms (scenery) that stand in the ring instead of one.
const MUSHROOMS: Vector2 = Vector2(12.2, 9.6)
## [where, size, whether it flowers]
const BUSHES: Array = [
	[Vector2(6.3, -9.6), 0.95, true], [Vector2(15.8, -10.2), 1.1, false],
	[Vector2(-13.6, 5.2), 1.05, false], [Vector2(-12.4, 10.6), 0.9, true],
	[Vector2(15.9, 10.4), 1.15, true], [Vector2(9.9, 15.4), 1.0, true], [Vector2(15.3, 15.2), 1.1, false],
]


## The flowers' spots are a white ring outside the toadstools', and the
## pond's near shore.
func build(world: Node3D, toadstools: Array[Transform3D]) -> void:
	super.build(world, toadstools)
	var middle: Vector2 = _campsite.ring_middle
	for i in 24:
		beds.append([middle + Vector2.from_angle(TAU * i / 24) * (_campsite.ring_radius + 0.55 + 0.3 * (i % 2)), true])
	for i in 9:
		beds.append([_campsite.pond_centre + Vector2.from_angle(deg_to_rad(148.0 + 5.0 * i)) * (_campsite.pond_radius + 1.6 + 0.35 * (i % 3)), i % 3 > 0])


func bushes(flowering: bool) -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	for bush: Array in BUSHES:
		if bush[2] == flowering:
			spots.append(PlantField.standing(bush[0], bush[1], bush[0].x))
	return spots


func _reed_spots() -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	for bed: Array in REED_BEDS:
		for i in int(bed[1]):
			var angle: float = deg_to_rad(bed[0] + (i - (bed[1] - 1) * 0.5) * 5.5)
			var p: Vector2 = _campsite.pond_centre + Vector2.from_angle(angle) * (_campsite.pond_radius + (0.32 if i % 2 == 0 else -0.05))
			if not _taken.call(p, 0.2):
				spots.append(PlantField.standing(p, _rng.randf_range(0.8, 1.15), _rng.randf() * TAU))
	return spots


func _pad_spots() -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	for pad in PADS:
		var spot: Transform3D = PlantField.standing(_campsite.pond_centre + pad, _rng.randf_range(0.85, 1.15), _rng.randf() * TAU)
		spot.origin.y = 0.04
		spots.append(spot)
	return spots


func _toadstool_spots() -> Array[Transform3D]:
	# Two families lean on the fallen trunk under the pines.
	var spots: Array[Transform3D] = [PlantField.standing(Vector2(-11.7, -6.55), 1.15, 0.6), PlantField.standing(Vector2(-13.7, -5.75), 0.85, 3.0)]
	for i in IN_RING:
		var p: Vector2 = _campsite.ring_middle + Vector2.from_angle(TAU * i / IN_RING) * _campsite.ring_radius
		if not _taken.call(p, -0.1) and p.distance_to(MUSHROOMS) > 0.75:
			spots.append(PlantField.standing(p, _rng.randf_range(0.8, 1.15), _rng.randf() * TAU))
	return spots
