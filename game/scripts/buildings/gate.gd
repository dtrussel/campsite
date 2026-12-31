class_name Gate
extends Building

## Gate
##
## A piece of the fence family that heroes walk through and mobs do not.
## It stands on a physics layer of its own ("gates"), which mobs bump into
## and heroes do not, and which the navigation mesh does not see. Two
## pieces beside it can leave the mesh too narrow a gap, so a link leads
## the heroes' paths through its middle all the same.
##
## The leaf swings away from a hero who comes near, for looks only: open or
## shut, the Gate stops the same. A tougher Gate is another scene with
## this script: its own definition, models and Collision size, on the
## "gates" layer, with the leaf's hinge at Visual/Leaf.

## How far to each side of the Gate the path link reaches (m): past the
## ground the navigation mesh leaves out beside a fence.
const LINK_REACH: float = 1.0
const SWING_SECONDS: float = 0.25

## A hero this near to the footprint (m) opens it.
@export var open_distance: float = 0.9
## It closes once every hero is this far from it (m).
@export var close_distance: float = 1.3
@export var open_degrees: float = 100.0

## Whether the leaf stands open, or swings there.
var is_open: bool = false
var _swing: Tween = null

@onready var _leaf: Node3D = $Visual/Leaf as Node3D


func _ready() -> void:
	set_process(false)
	super()
	if has_meta(&"build_ghost"):
		return
	var link: NavigationLink3D = NavigationLink3D.new()
	link.start_position = Vector3(0.0, 0.25, -LINK_REACH)
	link.end_position = Vector3(0.0, 0.25, LINK_REACH)
	add_child(link)


func _on_built() -> void:
	super()
	set_process(true)


func _process(_delta: float) -> void:
	var near: float = close_distance if is_open else open_distance
	for hero: Hero in Party.heroes():
		if distance_to_footprint(hero.global_position) <= near:
			if not is_open:
				_open_away_from(hero.global_position)
			return
	if is_open:
		is_open = false
		_swing_to(0.0)


func _open_away_from(point: Vector3) -> void:
	is_open = true
	_swing_to(deg_to_rad(open_degrees) * (1.0 if to_local(point).z >= 0.0 else -1.0))


func _swing_to(angle: float) -> void:
	if _swing != null:
		_swing.kill()
	_swing = create_tween()
	_swing.tween_property(_leaf, "rotation:y", angle, SWING_SECONDS).set_trans(Tween.TRANS_SINE)
