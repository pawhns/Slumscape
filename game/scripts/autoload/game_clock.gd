extends Node
## In-game time. 02_core_loops.md, Time: 1 in-game minute = 1 real second at time scale 1,
## the week starts Monday. Time is one integer of minutes since Monday 00:00 of week 0,
## so day, weekday and week are all derived and can never drift apart.

signal minute_passed(total_minutes: int)
signal hour_passed(hour: int)
signal day_started(day: int)
signal week_started(week: int)

const MINUTES_PER_HOUR: int = 60
const MINUTES_PER_DAY: int = 1440
const MINUTES_PER_WEEK: int = 10080
const DAY_NAMES: PackedStringArray = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

var tuning: ClockTuning = preload("res://data/tuning/clock_tuning.tres")
var total_minutes: int = 0
var time_scale: float = 1.0
var paused: bool = false
var _accumulated: float = 0.0


func _ready() -> void:
	total_minutes = tuning.start_minute
	time_scale = tuning.default_time_scale


func _process(delta: float) -> void:
	if not paused:
		tick_real(delta)


## Feeds real seconds in. Fractions carry over so no time is lost between frames.
func tick_real(real_seconds: float) -> void:
	_accumulated += real_seconds * time_scale / tuning.real_seconds_per_minute
	var whole: int = floori(_accumulated)
	if whole > 0:
		_accumulated -= whole
		advance_minutes(whole)


## Steps minute by minute so every listener (the sim ticks per minute) sees every boundary,
## even during sleep or a 100x debug run. Order at a boundary: minute, hour, day, week.
func advance_minutes(count: int) -> void:
	for i: int in count:
		total_minutes += 1
		minute_passed.emit(total_minutes)
		if total_minutes % MINUTES_PER_HOUR != 0:
			continue
		hour_passed.emit(get_hour())
		if total_minutes % MINUTES_PER_DAY != 0:
			continue
		day_started.emit(get_day())
		if total_minutes % MINUTES_PER_WEEK == 0:
			week_started.emit(get_week())


func get_minute() -> int:
	return total_minutes % MINUTES_PER_HOUR


@warning_ignore("integer_division")
func get_hour() -> int:
	return (total_minutes % MINUTES_PER_DAY) / MINUTES_PER_HOUR


@warning_ignore("integer_division")
func get_day() -> int:
	return total_minutes / MINUTES_PER_DAY


## 0 is Monday.
func get_weekday() -> int:
	return get_day() % 7


@warning_ignore("integer_division")
func get_week() -> int:
	return total_minutes / MINUTES_PER_WEEK


func format_time() -> String:
	return "%s %02d:%02d" % [DAY_NAMES[get_weekday()], get_hour(), get_minute()]


func save_state() -> Dictionary:
	return {"total_minutes": total_minutes, "time_scale": time_scale}


func load_state(data: Dictionary) -> void:
	total_minutes = int(data.get("total_minutes", tuning.start_minute))
	time_scale = float(data.get("time_scale", tuning.default_time_scale))
	_accumulated = 0.0
