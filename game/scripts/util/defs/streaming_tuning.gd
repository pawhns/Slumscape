class_name StreamingTuning
extends Resource
## 11_technical_architecture.md, World streaming. Instance: data/tuning/streaming.tres.

@export var load_radius_m: float = 200.0
@export var unload_radius_m: float = 260.0
@export var lead_s: float = 3.0 ## load ahead along velocity so a 20 m/s taxi never outruns it
@export var update_interval_s: float = 0.25
@export var max_instantiations_per_frame: int = 1 ## spreads hitches over frames
