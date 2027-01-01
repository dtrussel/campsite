class_name MobStrength
extends RefCounted

## MobStrength
##
## What a night makes of a mob: factors on the numbers in its
## MobDefinition, 1 as they stand. MobSpawner.strength_on(night, ...) says
## which a night has, and gives them to each mob it brings in.

## Its full HP.
var hp: float = 1.0
## How fast it walks.
var speed: float = 1.0
## What its blows do to the campfire.
var campfire_damage: float = 1.0
## What its blows do to heroes.
var hero_damage: float = 1.0
