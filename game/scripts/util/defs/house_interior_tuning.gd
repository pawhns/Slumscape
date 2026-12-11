class_name HouseInteriorTuning
extends Resource
## How a row house's interior is built behind its facade and when it streams in.
## 11_technical_architecture.md, World streaming, "Seeing in through windows". Instance:
## data/tuning/house_interiors.tres.

@export_group("Shell")
@export var depth_m: float = 10.0 ## front wall to back wall, inside; until lots carry a real depth
@export var slab_m: float = 0.2 ## floor to ceiling below it; a floor's ceiling sits this far under the next floor
@export var facade_back_m: float = 0.3 ## the kit's front shell runs this deep behind the street face (z 0)
@export var wall_m: float = 0.1 ## the interior's own front wall, set right behind the facade shell
@export var party_wall_m: float = 0.2 ## each side, so a 7 m front leaves 6.6 m inside
@export var front_clear_m: float = 0.5 ## kept free of rooms behind the front wall, so furniture never fills a window
@export var parlor_sill_m: float = 0.75 ## used for a floor with windows and no door: floor = sill minus this
@export var upper_sill_m: float = 0.85

@export_group("Streaming")
@export var load_radius_m: float = 30.0 ## an opening this close and in view brings its house's interior in
@export var unload_radius_m: float = 40.0 ## farther than this it goes; the gap stops it flickering at the edge
@export var max_loaded: int = 4 ## houses with interiors in at once, nearest first (each brings a lamp per floor)
@export var builds_per_tick: int = 1 ## spreads the build hitch over ticks
@export var update_interval_s: float = 0.25

@export_group("Lamps")
@export var lamp_energy: float = 1.4
@export var lamp_range_m: float = 6.5
@export var lamp_drop_m: float = 0.8 ## under the ceiling, so the ceiling doesn't burn out around it
@export var lamp_color: Color = Color(1.0, 0.8, 0.55)
@export var lamp_fade_begin_m: float = 25.0 ## distance fade keeps far lamps out of the light budget
