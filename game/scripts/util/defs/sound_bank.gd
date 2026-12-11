class_name SoundBank
extends Resource
## docs/plans/sound.md, 09_ui_audio.md Audio: every sound the game plays and how loud. A key's files
## are res://assets/audio/<key>.wav or <key>_0.wav, <key>_1.wav... (variants, picked at random).

## key -> {"db": volume, "pitch": random spread (0.08 = +-8%), "ref_m": the noise radius that plays at
## "db" (louder noises play louder, quieter ones softer), "bus": World or Player}
@export var sounds: Dictionary = {}
## loop key -> volume at full strength
@export var beds: Dictionary = {}
## [key, weight by day, weight by night]: far-off sounds that keep the city from going quiet
@export var distant: Array = []
@export var distant_gap_s: Vector2 = Vector2(25.0, 75.0)
@export var distant_range_m: Vector2 = Vector2(70.0, 140.0)
@export var wet_step_from: float = 0.3 ## ground wetness from which outdoor steps splash
@export var wet_step_db: float = -10.0
@export var indoor_cutoff_hz: float = 700.0 ## the rain heard through a roof
@export var indoor_weather_scale: float = 0.35
@export var bed_fade_per_s: float = 0.4
@export var harbor_districts: Array[StringName] = [&"old_harbor", &"container_port"]
