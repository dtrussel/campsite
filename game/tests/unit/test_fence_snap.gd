extends "res://tests/unit/unit_test.gd"

## Where a fence or wall goes when the cursor is near the end of another
## (FenceSnap). Lengths are in metres; a fence is 1.6 long and 0.3 deep, a
## wall 1.6 by 0.45.

const FENCE: Vector3 = Vector3(1.6, 1.2, 0.3)
const WALL: Vector3 = Vector3(1.6, 1.2, 0.45)
const TURNED: float = PI / 2.0


func _piece(x: float, z: float, yaw: float = 0.0, size: Vector3 = FENCE) -> FenceSnap.Piece:
	return FenceSnap.Piece.new(Transform3D(Basis(Vector3.UP, yaw), Vector3(x, 0, z)), size)


## Where a fence goes with the cursor at (x, z), or null for no snap.
func _snap(x: float, z: float, yaw: float, pieces: Array[FenceSnap.Piece], size: Vector3 = FENCE) -> FenceSnap.Spot:
	return FenceSnap.find(Vector3(x, 0, z), yaw, size, pieces)


func _check_at(spot: FenceSnap.Spot, x: float, z: float, yaw: float, what: String) -> void:
	check(spot != null and spot.place.origin.distance_to(Vector3(x, 0, z)) < 0.001
		and absf(angle_difference(spot.place.basis.get_euler().y, yaw)) < 0.001,
		"%s (%s)" % [what, spot.place if spot != null else "no snap"])


func test_a_fence_goes_on_from_the_end_it_is_near() -> void:
	_check_at(_snap(1.9, 0.3, 0.0, [_piece(0, 0)]), 1.6, 0.0, 0.0, "right of a fence, end to end")
	_check_at(_snap(-1.3, -0.2, 0.0, [_piece(0, 0)]), -1.6, 0.0, 0.0, "left of it, end to end")
	_check_at(_snap(0.8, 0.0, 0.0, [_piece(0, 0)]), 1.6, 0.0, 0.0, "with the cursor on the very end")


func test_turned_it_makes_a_corner_that_closes() -> void:
	_check_at(_snap(1.0, 0.9, TURNED, [_piece(0, 0)]), 0.95, 0.65, TURNED,
		"a turned fence covers the end, its outer side flush")
	_check_at(_snap(1.0, -0.9, TURNED, [_piece(0, 0)]), 0.95, -0.65, TURNED, "to the other side too")
	_check_at(_snap(1.0, 0.9, TURNED, [_piece(0, 0)], WALL), 1.025, 0.65, TURNED, "a deeper wall as well")


func test_it_takes_the_direction_of_what_it_joins() -> void:
	var end: Vector3 = Vector3(0.8, 0, 0).rotated(Vector3.UP, 0.4) * 2.0
	_check_at(_snap(end.x, end.z, 0.0, [_piece(0, 0, 0.4)]), end.x, end.z, 0.4, "next to a fence at an odd angle")


func test_away_from_an_end_it_does_not_snap() -> void:
	check(_snap(4.0, 0.0, 0.0, [_piece(0, 0)]) == null, "far along the row")
	check(_snap(0.0, 0.8, 0.0, [_piece(0, 0)]) == null, "in front of a fence, for a second row")
	check(_snap(0.0, 0.0, 0.0, [_piece(0, 0)]) == null and _snap(0.0, 0.0, TURNED, [_piece(0, 0)]) == null,
		"on the middle of a fence, where a blueprint is taken back")
	check(_snap(1.6, 0.0, 0.0, []) == null, "with nothing standing")


func test_it_never_snaps_onto_a_piece() -> void:
	check(_snap(1.6, 0.0, 0.0, [_piece(0, 0), _piece(1.6, 0)]) == null, "an end that is joined already is not on offer")
	_check_at(_snap(3.0, 0.0, 0.0, [_piece(0, 0), _piece(1.6, 0)]), 3.2, 0.0, 0.0, "the free end of the row is")


func test_a_ring_closes() -> void:
	var ring: Array[FenceSnap.Piece] = [_piece(0, 0)]
	for step in [[1.0, 0.7, TURNED], [0.3, 1.6, 0.0], [-0.7, 0.9, TURNED]]:
		var spot: FenceSnap.Spot = _snap(step[0], step[1], step[2], ring)
		check(spot != null, "piece %d of the ring snaps" % (ring.size() + 1))
		if spot != null:
			ring.append(FenceSnap.Piece.new(spot.place, FENCE))
	check(ring.size() == 4 and ring[3].place.origin.distance_to(Vector3(-0.65, 0, 0.95)) < 0.001,
		"the last of four meets the first (%s)" % ring[-1].place.origin)
