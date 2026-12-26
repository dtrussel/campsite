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
	if seconds <= 0.0 or cooldown_seconds <= seconds:
		out.append("must take some time, and less than its cooldown_seconds")
	return out
