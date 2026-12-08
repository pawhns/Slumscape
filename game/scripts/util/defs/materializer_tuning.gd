class_name MaterializerTuning
extends Resource
## 11_technical_architecture.md, Materialization bridge. Instance: data/tuning/materializer.tres.

@export var spawn_radius_m: float = 120.0 ## online radius: 04_alife.md, Two levels of simulation
@export var despawn_radius_m: float = 140.0 ## hysteresis so a citizen walking the edge doesn't flicker
@export var no_spawn_radius_m: float = 40.0 ## never spawn or despawn this close to the player
@export var spawn_scatter_m: float = 3.0 ## citizens at one place spawn up to this far apart
@export var max_snap_m: float = 40.0 ## farthest a spawn is moved to reach walkable ground
@export var walk_speed_mps: float = 1.4
@export var update_interval_s: float = 0.25
