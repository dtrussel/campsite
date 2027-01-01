class_name BerryPatch
extends ResourceNode

## BerryPatch
##
## The berries of a Berry Planter: a resource node that fills up a few at
## a time, by day and by night. A hero picks all that the stash has room
## for in one go, and the rest stay. `respawn_seconds` is the time between
## two growths.

## There are `berries` on it now.
signal berries_changed(berries: int)

@export var most_berries: int = 6
@export var berries_per_growth: int = 2

var berries: int = 0


func _ready() -> void:
	super()
	set_berries(berries)


func set_berries(count: int) -> void:
	berries = clampi(count, 0, most_berries)
	is_gatherable = berries > 0
	if berries >= most_berries:
		_respawn_timer.stop()
	elif _respawn_timer.is_stopped():
		_respawn_timer.start(respawn_seconds)
	berries_changed.emit(berries)


## Empties it for a thief, also under the hands of a hero who is picking.
## Returns how many there were.
func take_all() -> int:
	var taken: int = berries
	stop_picking()
	set_berries(0)
	return taken


## Whoever is picking here lets go, with nothing.
func stop_picking() -> void:
	var hero: Hero = _active_gather_actor as Hero
	if hero != null:
		hero.cancel_gather()


func _on_gather_complete() -> void:
	yield_amount = mini(berries, ResourceManager.room_for(definition.id))
	super()


func _deplete() -> void:
	set_berries(berries - yield_amount)


func _on_respawn_complete() -> void:
	set_berries(berries + berries_per_growth)
