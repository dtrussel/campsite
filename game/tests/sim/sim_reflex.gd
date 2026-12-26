extends RefCounted

## When the balance sim's player presses Space, and where they aim: only
## for a bunch of mobs, a moment after it formed, at the place where they
## saw it. That is an ordinary player, not a frame-perfect one.

## This many mobs in the move's area are worth it.
const BUNCH: int = 3
## Seconds from seeing the bunch to the press.
const SLOWEST: float = 0.9
const QUICKEST: float = 0.4

## Where the last press was aimed.
var aim: Vector3 = Vector3.ZERO

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Seconds until the press (< 0: no bunch seen).
var _press_in: float = -1.0


func _init(seed_number: int) -> void:
	_rng.seed = seed_number


## `delta` seconds on, the best aim would hit `count` mobs around `spot`.
## True when the player presses now, at `aim`.
func step(delta: float, count: int, spot: Vector3) -> bool:
	if count < BUNCH:
		_press_in = -1.0
		return false
	if _press_in < 0.0:
		_press_in = _rng.randf_range(QUICKEST, SLOWEST)
		aim = spot
		return false
	_press_in -= delta
	if _press_in > 0.0:
		return false
	_press_in = -1.0
	return true
