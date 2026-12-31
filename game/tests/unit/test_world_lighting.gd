extends "res://tests/unit/unit_test.gd"

## The light of the four phases (WorldLighting). How it looks is judged
## from pictures (tools/world_views.sh); these are the promises behind it.

const WorldLighting: GDScript = preload("res://scripts/world/world_lighting.gd")
const PHASES: Array[int] = [TimeManager.Phase.DAY, TimeManager.Phase.SUNSET, TimeManager.Phase.NIGHT, TimeManager.Phase.DAWN]
## What the heroes' paint was approved in (hero restyle): they take the
## sun's colour out themselves and answer to its brightness alone.
const HEROES_SUN: Dictionary = {TimeManager.Phase.DAY: 0.90, TimeManager.Phase.SUNSET: 0.46,
	TimeManager.Phase.NIGHT: 0.13, TimeManager.Phase.DAWN: 0.68}


func test_heroes_get_as_much_sun_as_they_were_painted_for() -> void:
	for phase in PHASES:
		var light: Dictionary = WorldLighting.light_of(phase)
		var sun: float = (light["sun_color"] as Color).srgb_to_linear().get_luminance() * float(light["sun_energy"])
		check(absf(sun - float(HEROES_SUN[phase])) < 0.03, "phase %d: the sun's brightness is %.2f" % [phase, sun])


## Blue left in the sun: at 1 it is white.
func test_sunset_is_clearly_more_amber_than_the_day() -> void:
	var day: Color = WorldLighting.light_of(TimeManager.Phase.DAY)["sun_color"]
	var sunset: Color = WorldLighting.light_of(TimeManager.Phase.SUNSET)["sun_color"]
	check(day.b > 0.8, "the day's sun leaves the blues in the picture")
	check(day.r > day.b, "the day's sun is still golden")
	check(sunset.b < 0.4, "the sunset's sun takes them out")


func test_every_phase_can_blend_into_the_next() -> void:
	var day: Array = WorldLighting.light_of(TimeManager.Phase.DAY).keys()
	day.sort()
	for phase in PHASES:
		var keys: Array = WorldLighting.light_of(phase).keys()
		keys.sort()
		check_eq(keys, day, "phase %d sets everything the day sets" % phase)


func test_a_dark_omen_darkens_the_shadows_too() -> void:
	var night: Dictionary = WorldLighting.light_of(TimeManager.Phase.NIGHT)
	var dark: Dictionary = WorldLighting.light_of(TimeManager.Phase.NIGHT, 0.5)
	for light: String in ["sun_energy", "ambient_energy", "shadow_energy"]:
		check(is_equal_approx(dark[light], float(night[light]) * 0.5), "%s is halved" % light)
	check_eq(dark["fire"], night["fire"], "the campfire is not")
