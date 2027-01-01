extends Node

## TimeManager
##
## Drives the day/night cycle. Owns the current phase, a per-phase
## countdown, and the transition signals. Other systems subscribe
## rather than poll.

signal day_started(day_number: int)
signal sunset_warning(seconds_until_night: float)
signal night_started(day_number: int)
signal dawn_started(day_number: int)
## Right after dawn_started, once every one of its handlers has run
## (the run session's dawn autosave listens here, so it saves the camp
## as the dawn left it).
signal dawn_settled(day_number: int)
signal phase_changed(new_phase: int)

enum Phase { DAY, SUNSET, NIGHT, DAWN }

## What the player is told about something that is off at night and dawn.
const BY_DAY_ONLY: String = "By day only"

@export var day_seconds: float = 200.0
@export var sunset_seconds: float = 12.0
@export var night_seconds: float = 120.0
@export var dawn_seconds: float = 6.0

var current_phase: int = Phase.DAY
var remaining_seconds: float = 0.0
var day_number: int = 1
## The clock only ticks during a run; the title screen and end screens
## leave it stopped. GameManager drives start_run / stop.
var is_running: bool = false
## While true the night never runs out (the Moon-Eater holds it);
## skip_phase still ends it.
var hold_night: bool = false


func _ready() -> void:
	reset()


## Resets to the start of day 1 without emitting anything (also the
## saving system's reset).
func reset() -> void:
	is_running = false
	hold_night = false
	current_phase = Phase.DAY
	remaining_seconds = day_seconds
	day_number = 1


## Saving system (RunSession): the day the save was made on (its dawn).
func save_state() -> Dictionary:
	return {"day": day_number}


## Saving system: takes the saved day back, without starting the clock;
## RunSession starts it at the morning after once the camp is rebuilt.
func load_state(data: Dictionary) -> void:
	if data.has("day"):
		day_number = maxi(1, int(data["day"]))


## Starts ticking from the morning of `first_day` (1, or later when a
## save is continued). Called once the gameplay scene is ready so
## scene-side listeners hear the initial day_started.
func start_run(first_day: int = 1) -> void:
	reset()
	day_number = maxi(1, first_day)
	is_running = true
	phase_changed.emit(current_phase)
	day_started.emit(day_number)


func stop() -> void:
	is_running = false


## Jumps to the end of the current phase. Used by the smoke test and
## the debug skip key so testers do not have to wait out a full day.
func skip_phase() -> void:
	if is_running:
		_advance_phase()


func _process(delta: float) -> void:
	if not is_running:
		return
	remaining_seconds -= delta
	if remaining_seconds <= 0.0:
		if hold_night and current_phase == Phase.NIGHT:
			remaining_seconds = 0.0
			return
		_advance_phase()


func get_phase_name() -> String:
	match current_phase:
		Phase.DAY: return "Day"
		Phase.SUNSET: return "Sunset"
		Phase.NIGHT: return "Night"
		Phase.DAWN: return "Dawn"
	return "?"


func is_night() -> bool:
	return current_phase == Phase.NIGHT


## The day and sunset phases, when the camp can be rearranged.
func is_daytime() -> bool:
	return current_phase == Phase.DAY or current_phase == Phase.SUNSET


func _advance_phase() -> void:
	match current_phase:
		Phase.DAY:
			current_phase = Phase.SUNSET
			remaining_seconds = sunset_seconds
			sunset_warning.emit(sunset_seconds)
		Phase.SUNSET:
			current_phase = Phase.NIGHT
			remaining_seconds = night_seconds
			night_started.emit(day_number)
		Phase.NIGHT:
			current_phase = Phase.DAWN
			remaining_seconds = dawn_seconds
			dawn_started.emit(day_number)
			dawn_settled.emit(day_number)
		Phase.DAWN:
			day_number += 1
			current_phase = Phase.DAY
			remaining_seconds = day_seconds
			day_started.emit(day_number)
	phase_changed.emit(current_phase)
