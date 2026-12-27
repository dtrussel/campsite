class_name SlowSpell
extends RefCounted

## SlowSpell
##
## Tells when a game has run slowly for a good while: give it every
## frame's length. It goes by whole seconds, so one quick frame does not
## hide a slow stretch, and one long freeze does not make one.

const SLOW_FPS: float = 30.0
const SECONDS: int = 20

var _second: FrameTally = FrameTally.new()
var _second_ms: float = 0.0
var _slow_seconds: int = 0


## True once SECONDS in a row have each run under SLOW_FPS; then it
## starts again.
func add(ms: float) -> bool:
	_second.add(ms)
	_second_ms += ms
	if _second_ms < 1000.0:
		return false
	_slow_seconds = _slow_seconds + 1 if _second.average_fps() < SLOW_FPS else 0
	_second.clear()
	_second_ms = 0.0
	if _slow_seconds < SECONDS:
		return false
	_slow_seconds = 0
	return true
