class_name CampsiteGrove
extends Resource

## CampsiteGrove
##
## One themed corner of a campsite (CampsiteDefinition): its ground, and
## what the forest wall behind it is made of.

## How its ground is painted: the numbers are ground_plan.gdshader's.
enum Ground { NEEDLES, GRAVEL, LEAVES, LUSH }

@export var centre: Vector2 = Vector2.ZERO
@export var radius: float = 7.5
@export_enum("Needles", "Gravel", "Leaves", "Lush") var ground: int = Ground.LEAVES
## Groups of ferns that grow in it.
@export var fern_groups: int = 0
## The wall's first trees and the denser woods behind them, each model as
## likely as the next: [path under res://assets/, min scale, max scale].
@export var wall_near: Array = []
@export var wall_far: Array = []
## The trees behind the wall on the title (WorldDressing.close_horizon).
@export var horizon: PackedStringArray = PackedStringArray()
