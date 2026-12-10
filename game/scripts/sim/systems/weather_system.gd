class_name WeatherSystem
extends SimSystem
## 10_art_direction.md, Weather. The day's weather and the haze rain leaves behind. Plain sim data:
## the look (DayNight, Rain) reads sample(), nothing here touches a scene.

const RAIN: int = 0
const DOWNPOUR: int = 1
const DRIZZLE: int = 2
const CLEAR: int = 3
const NAMES: Array[StringName] = [&"rain", &"downpour", &"drizzle", &"clear"]
const TUNING_PATH: String = "res://data/tuning/weather.tres"

var t: WeatherTuning
var state: int = RAIN ## today's weather, from change_minute on
var prev_state: int = RAIN ## the weather before change_minute today (yesterday's)
var change_minute: int = 0 ## minute of the day the weather turned
var haze: float ## 0 to 1: what the rain left in the air; the look of a clear day
var clear_days: int = 0 ## clear days in a row, today included


func _init(world: SimWorld, seed_offset: int, tuning: WeatherTuning = null) -> void:
	super(world, seed_offset)
	t = tuning if tuning else (load(TUNING_PATH) as WeatherTuning)
	haze = t.start_haze


## Midnight: roll tomorrow from today, and let the haze build up or burn off.
func on_day() -> void:
	var weights: Array[float] = []
	for x: float in t.row(state):
		weights.append(x)
	var next: int = pick_weighted(weights)
	prev_state = state
	state = next
	change_minute = 0 if next == prev_state else rng.randi_range(t.change_hour_min, t.change_hour_max) * 60
	if next == CLEAR:
		# The first clear day after rain keeps all the haze (the smoggy day); later ones burn it off.
		if clear_days > 0:
			haze *= t.haze_keep_per_clear_day
		clear_days += 1
	else:
		haze = minf(1.0, haze + t.haze_per_wet_day)
		clear_days = 0


## Debug and shot tools: weather and haze now, for the whole day.
func force(s: int, h: float) -> void:
	state = s
	prev_state = s
	change_minute = 0
	haze = clampf(h, 0.0, 1.0)
	clear_days = 1 if s == CLEAR else 0


## The weather at a minute of today: {state, wet_state (the rain look while it fades), rain (0 to 1),
## wet (0 to 1, streets drying after rain), haze, golden (0 to 1)}.
func sample(minute_of_day: int) -> Dictionary:
	var after: bool = minute_of_day >= change_minute
	var cur: int = state if after else prev_state
	var x: float = clampf(float(minute_of_day - change_minute) / maxf(t.fade_minutes, 1), 0.0, 1.0) if after else 0.0
	var rain: float = lerpf(t.intensity[prev_state], t.intensity[state], x) if after else t.intensity[prev_state]
	var wet: float
	if rain > 0.0:
		wet = 1.0
	elif prev_state != CLEAR and after:
		wet = clampf(1.0 - float(minute_of_day - change_minute) / maxf(t.dry_minutes, 1), 0.0, 1.0)
	else:
		wet = 0.0
	var golden: float = 1.0 - smoothstep(t.golden_below, t.golden_below + 0.25, haze)
	# The wet look to show while rain fades in or out: whichever side of the change is wet.
	var wet_state: int = cur if cur != CLEAR else (prev_state if prev_state != CLEAR else state)
	return {"state": NAMES[cur], "wet_state": NAMES[wet_state if wet_state != CLEAR else RAIN], "rain": rain,
		"wet": wet, "haze": haze, "golden": golden}
