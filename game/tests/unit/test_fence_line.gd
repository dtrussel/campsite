extends "res://tests/unit/unit_test.gd"

## A dragged line of fences (FenceLine): where its pieces go and which of
## them are paid for. A fence is 1.6 m long and 0.3 m deep.

const FENCE: Vector3 = Vector3(1.6, 1.2, 0.3)
const TURNED: float = PI / 2.0


## The middles of a line begun at the origin and dragged to (x, z).
func _middles(x: float, z: float) -> Array[Vector2]:
	return _flat(FenceLine.new(Vector3.ZERO, Transform3D.IDENTITY, FENCE).places(Vector3(x, 0, z), []))


func _flat(places: Array[Transform3D]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for place in places:
		out.append(Vector2(snappedf(place.origin.x, 0.001), snappedf(place.origin.z, 0.001)) + Vector2.ZERO)
	return out


func _close(actual: Array[Vector2], expected: Array[Vector2], what: String) -> void:
	var same: bool = actual.size() == expected.size()
	for i in mini(actual.size(), expected.size()):
		same = same and actual[i].distance_to(expected[i]) < 0.01
	check(same, "%s (%s)" % [what, actual])


func test_a_click_is_one_piece() -> void:
	_close(_middles(0, 0), [Vector2.ZERO], "not moved")
	_close(_middles(0.1, 0.5), [Vector2.ZERO], "a hand that slips a little")


func test_a_drag_is_a_straight_row_without_gaps() -> void:
	_close(_middles(3.3, 0.4), [Vector2(0, 0), Vector2(1.6, 0), Vector2(3.2, 0)], "to the right")
	_close(_middles(-1.7, 0.4), [Vector2(0, 0), Vector2(-1.6, 0)], "to the left")
	var across: Array[Transform3D] = FenceLine.new(Vector3.ZERO, Transform3D.IDENTITY, FENCE).places(Vector3(0.3, 0, 1.7), [])
	_close(_flat(across), [Vector2(0, 0), Vector2(0, 1.6)], "across the fence")
	check(absf(absf(across[0].basis.get_euler().y) - TURNED) < 0.001, "and its pieces turn to lie along it")


func test_a_row_is_never_endless() -> void:
	check_eq(_middles(500, 0).size(), FenceLine.MAX_PIECES, "the longest row")


func test_a_line_from_a_snapped_piece_stays_joined() -> void:
	var standing: Array[FenceSnap.Piece] = [FenceSnap.Piece.new(Transform3D.IDENTITY, FENCE)]
	var cursor: Vector3 = Vector3(1.9, 0, 0.2)
	var spot: FenceSnap.Spot = FenceSnap.find(cursor, 0.0, FENCE, standing)
	var line: FenceLine = FenceLine.new(cursor, spot.place, FENCE, spot)
	_close(_flat(line.places(Vector3(3.3, 0, 0.2), standing)), [Vector2(1.6, 0), Vector2(3.2, 0)], "straight on")
	_close(_flat(line.places(Vector3(1.9, 0, 2.4), standing)), [Vector2(0.95, 0.65), Vector2(0.95, 2.25)],
		"dragged across, it turns the corner at that end")


func test_what_the_stash_pays_is_counted_from_the_start() -> void:
	var cost: Dictionary = {&"wood": 3}
	check_eq(FenceLine.paid([true, true, true, true], cost, {&"wood": 8}), [true, true, false, false] as Array[bool],
		"8 Wood pays the first two")
	check_eq(FenceLine.paid([true, false, true, true], cost, {&"wood": 8}), [true, false, true, false] as Array[bool],
		"a piece that does not fit costs nothing")
	check_eq(FenceLine.paid([true, true], {&"stone": 3, &"clay": 2}, {&"stone": 20, &"clay": 3}), [true, false] as Array[bool],
		"the item that runs out first decides")
	check_eq(FenceLine.paid([true, true], {}, {}), [true, true] as Array[bool], "what costs nothing is always paid")
	check_eq(FenceLine.paid([true], cost, {}), [false] as Array[bool], "an empty stash pays none")
