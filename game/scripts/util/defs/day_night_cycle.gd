class_name DayNightCycle
extends Resource
## When dusk and dawn happen and what they blend between. 10_art_direction.md, Time of day.
## Instance: data/tuning/day_night.tres. Times are minutes after midnight.

@export var day: LightPreset
@export var night: LightPreset
@export var dusk: LightPreset  ## the plum middle stop for dusk and dawn; null blends day straight to night
@export var dawn_start_min: int = 5 * 60
@export var dawn_end_min: int = 7 * 60
@export var dusk_start_min: int = 18 * 60 + 30
@export var dusk_end_min: int = 20 * 60 + 30


## 0 is full day, 1 full night, linear through dusk and dawn.
func night_weight(minute_of_day: int) -> float:
	var m: int = posmod(minute_of_day, 24 * 60)
	if m < dawn_start_min or m >= dusk_end_min:
		return 1.0
	if m < dawn_end_min:
		return 1.0 - float(m - dawn_start_min) / (dawn_end_min - dawn_start_min)
	if m < dusk_start_min:
		return 0.0
	return float(m - dusk_start_min) / (dusk_end_min - dusk_start_min)


func preset_at(minute_of_day: int) -> LightPreset:
	var w: float = night_weight(minute_of_day)
	if dusk == null:
		return LightPreset.blended(day, night, w)
	if w < 0.5:
		return LightPreset.blended(day, dusk, w * 2.0)
	return LightPreset.blended(dusk, night, w * 2.0 - 1.0)
