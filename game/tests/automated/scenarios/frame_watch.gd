extends "res://tests/automated/smoke_scenario.gd"

## The frame watch: each phase of a run leaves its line for the playtest
## log, and F3 shows and hides the frame rate.


func run() -> void:
	print("smoke: --- frame watch scenario ---")
	await _start_fresh_run()
	await _wait(0.5)
	TimeManager.skip_phase()
	_check(FrameWatch.last_line.begins_with("frames phase=day day=1 avg_fps="), "the day's frames are written when it ends (%s)" % FrameWatch.last_line)
	await _wait(0.5)
	TimeManager.skip_phase()
	_check(FrameWatch.last_line.begins_with("frames phase=sunset day=1 "), "and the sunset's when night falls")
	_check(not FrameWatch.is_display_shown(), "the frame rate is hidden at first")
	_press_f3()
	_check(FrameWatch.is_display_shown(), "F3 shows it")
	_press_f3()
	_check(not FrameWatch.is_display_shown(), "F3 again hides it")
	await _close_main()


func _press_f3() -> void:
	for pressed in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = KEY_F3
		event.pressed = pressed
		Input.parse_input_event(event)
	Input.flush_buffered_events()
