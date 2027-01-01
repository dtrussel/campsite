class_name Headway
extends RefCounted

## Headway
##
## Whether a walker gets anywhere. One that stays within STEP of a spot for
## long enough is stuck, however it pushes and slides there.

## Metres it must get away from a spot to have made headway.
const STEP: float = 0.25

var _from: Vector3 = Vector3.INF
var _seconds: float = 0.0


## Tells it where the walker is now, `delta` seconds after the last time.
## Returns for how long it has made none.
func seconds_without(at: Vector3, delta: float) -> float:
	if not _from.is_finite() or Ground.distance(at, _from) > STEP:
		_from = at
		_seconds = 0.0
	else:
		_seconds += delta
	return _seconds
