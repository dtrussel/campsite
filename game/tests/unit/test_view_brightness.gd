extends "res://tests/unit/unit_test.gd"

## The brightness numbers the comparison views print.

const ViewBrightness: GDScript = preload("res://tests/sim/view_brightness.gd")
const STYLE_TARGET: String = "../art/reference/concept-2026-10/13_style_target_village.webp"


func test_the_style_target_measures_as_in_the_spec() -> void:
	var path: String = ProjectSettings.globalize_path("res://").path_join(STYLE_TARGET).simplify_path()
	var measured: Array[int] = ViewBrightness.measure(Image.load_from_file(path))
	for i in 3:
		check(absi(measured[i] - [52, 122, 187][i]) <= 2, "the style target's number %d is %d" % [i, measured[i]])


func test_the_hud_strips_do_not_count() -> void:
	var frame: Image = Image.create(64, 72, false, Image.FORMAT_RGB8)
	frame.fill(Color8(100, 100, 100))
	frame.fill_rect(Rect2i(0, 0, 64, 9), Color.WHITE)
	frame.fill_rect(Rect2i(0, 61, 64, 11), Color.BLACK)
	check_eq(ViewBrightness.measure(ViewBrightness.without_hud(frame)), [100, 100, 100] as Array[int], "only the world between the strips is measured")
