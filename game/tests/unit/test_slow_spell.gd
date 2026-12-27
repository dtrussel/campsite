extends "res://tests/unit/unit_test.gd"

## The slow spell: when the game may suggest the Low graphics quality.


## Seconds of play until it says so, at `fps`; -1 when it never does.
func _said_after(spell: SlowSpell, fps: float, seconds: int) -> int:
	for frame in int(seconds * fps):
		if spell.add(1000.0 / fps):
			return roundi((frame + 1) / fps)
	return -1


func test_twenty_slow_seconds_in_a_row() -> void:
	check_eq(_said_after(SlowSpell.new(), 25.0, 60), 20, "25 fps: after 20 s")
	check_eq(_said_after(SlowSpell.new(), 32.0, 60), -1, "32 fps: never")


func test_a_fast_stretch_starts_it_again() -> void:
	var spell: SlowSpell = SlowSpell.new()
	check_eq(_said_after(spell, 20.0, 19), -1, "19 slow seconds are not enough")
	check_eq(_said_after(spell, 50.0, 2), -1, "two fast ones")
	check_eq(_said_after(spell, 20.0, 60), 20, "it takes 20 more")


func test_one_quick_frame_does_not_hide_it() -> void:
	var spell: SlowSpell = SlowSpell.new()
	var said: bool = false
	for frame in 21 * 25:
		said = spell.add(5.0 if frame % 25 == 0 else 41.5) or said
	check(said, "a quick frame each second, still slow")


func test_one_long_freeze_is_not_a_slow_spell() -> void:
	check(not SlowSpell.new().add(60000.0), "a laptop waking up")
