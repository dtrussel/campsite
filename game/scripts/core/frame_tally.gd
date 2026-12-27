class_name FrameTally
extends RefCounted

## FrameTally
##
## How smoothly a stretch of play ran: give it every frame's length, then
## ask for the average frame rate and the worst frames.

## A frame longer than this is a freeze a player notices (under 20 fps).
const FREEZE_MS: float = 50.0
const WORST_KEPT: int = 3

var frames: int = 0
var freezes: int = 0
var _total_ms: float = 0.0
## The longest frames, longest first.
var _worst: Array[float] = []


func add(ms: float) -> void:
	frames += 1
	_total_ms += ms
	if ms > FREEZE_MS:
		freezes += 1
	if _worst.size() < WORST_KEPT or ms > _worst[-1]:
		_worst.append(ms)
		_worst.sort()
		_worst.reverse()
		_worst.resize(mini(_worst.size(), WORST_KEPT))


## 0 with no frames.
func average_fps() -> float:
	return frames * 1000.0 / _total_ms if _total_ms > 0.0 else 0.0


func worst_ms() -> Array[float]:
	return _worst.duplicate()


func clear() -> void:
	frames = 0
	freezes = 0
	_total_ms = 0.0
	_worst.clear()


## For the playtest log.
func summary() -> String:
	return "avg_fps=%.1f worst_ms=%s freezes=%d frames=%d" % [
		average_fps(), ",".join(_worst.map(func(ms: float) -> String: return "%.0f" % ms)), freezes, frames]
