class_name SignatureMove
extends Resource

## SignatureMove
##
## A hero's one strong move on a cooldown, as data on the
## HeroDefinition (`signature_move`). HeroSignatureMove performs it.

const ICON_DIR: String = "res://assets/icons/"

@export var id: StringName = &""
@export var label: String = ""
## One line for the HUD slot's tooltip.
@export var description: String = ""
## An icon in ICON_DIR.
@export var icon: String = ""
@export var cooldown_seconds: float = 8.0
## Times the hero's attack damage, to every mob it hits.
@export var damage_factor: float = 1.5
## How far from its centre (flat metres) it hits.
@export var radius: float = 2.6
## Times the shove of a normal hit (the mob's own knockback scale still
## applies).
@export var knockback: float = 1.0
## Thrown to the spot the hero aims at, within their attack reach, and
## it hits around where it lands; otherwise it hits around the hero.
@export var thrown: bool = false
## The mobs it hits walk at `slow_factor` of their speed for
## `slow_seconds` (0: no slow).
@export_range(0.05, 1.0) var slow_factor: float = 1.0
@export var slow_seconds: float = 0.0
## How long the hero is busy with it: no attack, gather or work.
@export var seconds: float = 0.45
## Whole turns the model spins meanwhile.
@export var spin_turns: int = 0


## What is wrong with its numbers (for the validator); empty when sound.
func problems() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if id == &"" or label == "" or description == "":
		out.append("needs an id, a label and a description")
	if icon == "" or not ResourceLoader.exists(ICON_DIR + icon + ".png"):
		out.append("has no icon '%s'" % icon)
	if damage_factor <= 0.0 or radius <= 0.0:
		out.append("must have a positive damage_factor and radius")
	if knockback < 0.0 or spin_turns < 0:
		out.append("has a negative knockback or spin_turns")
	if slow_factor <= 0.0 or slow_factor > 1.0 or slow_seconds < 0.0:
		out.append("needs a slow_factor above 0 and up to 1, and slow_seconds of 0 or more")
	if seconds <= 0.0 or cooldown_seconds <= seconds:
		out.append("must take some time, and less than its cooldown_seconds")
	return out
