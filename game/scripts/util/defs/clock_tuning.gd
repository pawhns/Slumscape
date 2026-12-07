class_name ClockTuning
extends Resource
## Tuning for GameClock. 02_core_loops.md, Time: 1 in-game minute = 1 real second.

@export var real_seconds_per_minute: float = 1.0
## Minutes since Monday 00:00 of week 0 when a new game starts.
@export var start_minute: int = 480
@export var default_time_scale: float = 1.0
