extends "res://tests/unit/unit_test.gd"

## The frame tally: what the playtest log says about a stretch of play.


func test_average_counts_time_not_frames() -> void:
	var tally: FrameTally = FrameTally.new()
	for i in 9:
		tally.add(10.0)
	tally.add(110.0)
	check_eq(tally.average_fps(), 50.0, "10 frames in 200 ms are 50 fps")


func test_worst_frames_come_longest_first() -> void:
	var tally: FrameTally = FrameTally.new()
	for ms: float in [16.0, 90.0, 20.0, 140.0, 60.0, 17.0]:
		tally.add(ms)
	var expected: Array[float] = [140.0, 90.0, 60.0]
	check_eq(tally.worst_ms(), expected, "the three longest, longest first")
	check_eq(tally.freezes, 3, "frames over 50 ms are freezes")


func test_an_empty_or_cleared_tally_is_zero() -> void:
	var tally: FrameTally = FrameTally.new()
	check_eq(tally.average_fps(), 0.0, "no frames, no frame rate")
	tally.add(100.0)
	tally.clear()
	check_eq(tally.frames, 0, "cleared")
	check_eq(tally.summary(), "avg_fps=0.0 worst_ms= freezes=0 frames=0", "an empty summary")
