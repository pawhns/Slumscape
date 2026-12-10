class_name WeatherTuning
extends Resource
## 10_art_direction.md, Weather: Port Carver is a rain city. Each day's weather follows from the
## day before (a Markov chain, so rain comes in spells and a clear day is an event), and rain
## leaves a haze that clear days burn off, ending in golden light. data/tuning/weather.tres.

## Tomorrow's weather from today's: weights for [rain, downpour, drizzle, clear], one row per state.
@export var from_rain: PackedFloat32Array = [0.55, 0.12, 0.15, 0.18]
@export var from_downpour: PackedFloat32Array = [0.55, 0.15, 0.15, 0.15]
@export var from_drizzle: PackedFloat32Array = [0.40, 0.05, 0.25, 0.30]
@export var from_clear: PackedFloat32Array = [0.30, 0.06, 0.12, 0.52]
## How hard it rains in each state, 0 to 1 (streak density, ripples, how wet the look gets).
@export var intensity: PackedFloat32Array = [0.6, 1.0, 0.25, 0.0]

@export_group("Haze")
@export var start_haze: float = 0.6
@export var haze_per_wet_day: float = 0.35 ## humidity and smog a wet day adds, up to 1
@export var haze_keep_per_clear_day: float = 0.4 ## each clear day after the first keeps this much
@export var golden_below: float = 0.2 ## haze under this is a golden day

@export_group("Within a day")
@export var change_hour_min: int = 5 ## a change of weather happens between these hours
@export var change_hour_max: int = 20
@export var fade_minutes: int = 10 ## rain starting or stopping fades over this many game minutes
@export var dry_minutes: int = 150 ## streets dry this long after the rain stops


func row(state: int) -> PackedFloat32Array:
	return [from_rain, from_downpour, from_drizzle, from_clear][state]
