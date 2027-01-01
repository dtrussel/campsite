class_name BrambleWall
extends Building

## BrambleWall
##
## A wall grown over with brambles: whoever bites it is pricked. The bite
## that brings it down pricks too.

## What each bite costs the biter in HP.
@export var thorn_damage: int = 4


func take_damage(amount: int, source: Node = null) -> void:
	var is_pricking: bool = amount > 0 and is_standing() and is_built()
	super(amount, source)
	if is_pricking and source is Mob:
		# No source: a push away from the wall would also slow the biting.
		(source as Mob).take_damage(thorn_damage)
