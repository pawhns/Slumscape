class_name HouseInteriorTuning
extends Resource
## How a row house's interior is built behind its facade and when it streams in.
## 11_technical_architecture.md, World streaming, "Seeing in through windows". Instance:
## data/tuning/house_interiors.tres.

@export_group("Shell")
@export var depth_m: float = 11.0 ## front wall to back wall, inside, for a house with no body (HouseMass) behind it
@export var slab_m: float = 0.2 ## floor to ceiling below it; a floor's ceiling sits this far under the next floor
@export var facade_back_m: float = 0.3 ## the kit's front shell runs this deep behind the street face (z 0)
@export var wall_m: float = 0.1 ## the interior's own front wall, set right behind the facade shell
@export var party_wall_m: float = 0.2 ## each side, so a 7 m front leaves 6.6 m inside
@export var front_clear_m: float = 0.5 ## kept free of rooms behind the front wall, so furniture never fills a window
@export var parlor_sill_m: float = 0.75 ## used for a floor with windows and no door: floor = sill minus this
@export var upper_sill_m: float = 0.85

@export_group("Stairs and halls")
## Walk-up stairs, after New York tenement and brownstone stairs: risers at most 0.19 m (old-law
## 7.75 in), 0.25 m treads, two flights per storey around a half landing (a switchback), each
## flight 1.0 m wide beside a 0.1 m solid divider, as tenement stairs were built.
@export var riser_max_m: float = 0.19
@export var tread_m: float = 0.25
@export var lane_m: float = 1.0
@export var divider_m: float = 0.1
@export var half_landing_m: float = 1.0
@export var floor_landing_m: float = 1.2 ## in front of the flights, where the apartment door is
@export var rail_h_m: float = 0.95
@export var stair_color: Color = Color(0.42, 0.36, 0.3)
@export var hall_color: Color = Color(0.62, 0.58, 0.5)

@export var basement_storey_m: float = 2.6 ## cellar floor to the parlor floor: 2.4 m clear under the slab
@export var basement_min_parlor_m: float = 0.85 ## only a parlor this high over the street has a cellar under it

@export_group("Apartment")
## One floor-through apartment per storey, rooms in a line from the street back (the railroad
## flat): living room at the windows, kitchen and bathroom in the middle, bedroom at the back.
@export var partition_m: float = 0.1
@export var door_w_m: float = 0.85
@export var entry_door_w_m: float = 0.9
@export var door_h_m: float = 2.1
@export var front_room_m: Vector2 = Vector2(3.2, 4.6) ## living room depth, shortest and longest
@export var back_room_min_m: float = 2.8 ## the bedroom has room for a bed and a way round it
@export var bath_m: Vector2 = Vector2(1.7, 2.4) ## across by deep
@export var door_clear_m: float = 0.9 ## kept free of furniture each side of a doorway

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
