class_name OmenDefinition
extends Resource

## OmenDefinition
##
## One omen: the twist a night has, made known that morning. Stored as a
## .tres under res://resources/omens/. The run config says which night
## has which (RunConfig.omen_on); the mob spawner (RunConfig.omen_effects),
## the torches and the world's lighting (RunSession.omen_effects) read
## their numbers here. The defaults change nothing (Omens.plain).

@export var id: StringName = &""
@export var display_name: String = ""
## What to do about it, in a few words a 7-year-old can read.
@export var tip: String = ""
## An icon name under res://assets/icons/ (Fx.icon).
@export var icon: String = ""
## Whether it is easy enough to be the first one of Chapter 1.
@export var opens_chapter_1: bool = false
## The night's imps, times this. More imps bring no more loot: only as
## many as on a plain night can drop any.
@export var imp_count_factor: float = 1.0
## An imp's HP, times this.
@export var imp_hp_factor: float = 1.0
## Thieves and Bramble Beasts on top of the night's own.
@export var extra_thieves: int = 0
@export var extra_beasts: int = 0
## How far torches and Glow Lanterns reach through the night, times this:
## both their light and what they do to mobs.
@export var light_reach_factor: float = 1.0
## The night sky's and the moon's light, times this (WorldLighting).
@export var night_light_factor: float = 1.0


func icon_texture() -> Texture2D:
	return Fx.icon(icon)


## What is missing or wrong, for validate_project.gd. Empty when sound.
func problems() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if id == &"" or id == RunConfig.NO_OMEN:
		out.append("has no id, or the one that means no omen ('%s')" % id)
	if display_name.strip_edges() == "":
		out.append("has no name")
	if tip.strip_edges() == "":
		out.append("has no tip")
	if icon == "" or icon_texture() == null:
		out.append("has no icon ('%s')" % icon)
	if imp_count_factor < 0.25 or imp_count_factor > 3.0:
		out.append("has an odd imp count factor (%s)" % imp_count_factor)
	if imp_hp_factor < 0.25 or imp_hp_factor > 3.0:
		out.append("has an odd imp HP factor (%s)" % imp_hp_factor)
	if extra_thieves < 0 or extra_thieves > 10 or extra_beasts < 0 or extra_beasts > 10:
		out.append("has an odd number of extra thieves or beasts (%d, %d)" % [extra_thieves, extra_beasts])
	if light_reach_factor < 0.25 or light_reach_factor > 1.0:
		out.append("has an odd light reach factor (%s)" % light_reach_factor)
	if night_light_factor < 0.4 or night_light_factor > 1.0:
		out.append("has an odd night light factor (%s)" % night_light_factor)
	if imp_count_factor == 1.0 and imp_hp_factor == 1.0 and extra_thieves == 0 and extra_beasts == 0 and light_reach_factor == 1.0:
		out.append("changes nothing")
	return out
