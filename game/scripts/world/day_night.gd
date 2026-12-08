class_name DayNight
extends Node
## Drives a LightRig from the game clock, once per in-game minute (smooth enough at any time scale,
## and far cheaper than every frame).

@export var cycle: DayNightCycle = preload("res://data/tuning/day_night.tres")
@export var rig: LightRig


func _ready() -> void:
	GameClock.minute_passed.connect(_on_minute)
	_on_minute(GameClock.total_minutes)


func _on_minute(total_minutes: int) -> void:
	if rig:
		rig.apply(cycle.preset_at(total_minutes % (24 * 60)))
