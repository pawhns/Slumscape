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

@export var hatch_m: Vector2 = Vector2(0.12, 0.75) ## roof hatch: in from the party wall, and its square size

@export var basement_storey_m: float = 2.6 ## cellar floor to the parlor floor: 2.4 m clear under the slab
@export var basement_min_parlor_m: float = 0.85 ## only a parlor this high over the street has a cellar under it

@export_group("Hall life")
## What makes a stair hall lived in: a bank of mailboxes and the buzzer by the street door, a bare
## bulb on every landing (on all night, on a timer like the real ones), a mat at each flat door.
@export var hall_bulb_energy: float = 0.9
@export var hall_bulb_range_m: float = 4.5
@export var hall_bulb_color: Color = Color(1.0, 0.86, 0.62)
@export var mailbox_color: Color = Color(0.55, 0.45, 0.25) ## old brass gone brown
@export var mat_colors: PackedColorArray = PackedColorArray([Color(0.35, 0.22, 0.16), Color(0.24, 0.27, 0.22), Color(0.4, 0.33, 0.24), Color(0.22, 0.22, 0.26)])
@export var radiator_color: Color = Color(0.7, 0.68, 0.62) ## painted over so often the fins blur
## The entry hall's radiator (furn_radiator_a, 11 sections), tinted radiator_color.
@export var hall_radiator_scene: String = "res://scenes/furniture/furn_radiator_a_s11.tscn"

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
@export var front_bath_d_m: float = 1.8 ## a split plan's front bath, deep from the split wall: toilet and basin clear of its door
@export var door_clear_m: float = 0.9 ## kept free of furniture each side of a doorway

## Upholstery colours households pick from (sofas and other FurniturePiece scenes): worn 1990s
## blue-greys, rusts, browns, mustard and olive.
@export var fabric_colors: PackedColorArray = PackedColorArray([Color(0.3, 0.4, 0.45), Color(0.55, 0.3, 0.22),
	Color(0.45, 0.36, 0.26), Color(0.62, 0.52, 0.25), Color(0.4, 0.42, 0.28), Color(0.5, 0.44, 0.4), Color(0.32, 0.3, 0.38)])

## Bath enamel households pick from (furn_tub_a, furn_toilet_a, furn_sink_a, one per flat): plain
## white most often, then cream and the pale green of 1930s coloured fixtures. Multiplies the china.
@export var china_colors: PackedColorArray = PackedColorArray([Color(1, 1, 1), Color(1, 1, 1),
	Color(1.0, 0.96, 0.87), Color(0.88, 0.97, 0.89)])

## Dinette laminate and vinyl households pick from (furn_table_a and furn_chair_a, one per flat): the
## 1950s set's red, yellow, aqua, grey and pale blue, and a cream one. Multiplies the light sheet.
@export var dinette_colors: PackedColorArray = PackedColorArray([Color(0.86, 0.36, 0.32), Color(0.95, 0.84, 0.5),
	Color(0.58, 0.82, 0.8), Color(0.74, 0.74, 0.72), Color(0.66, 0.76, 0.9), Color(1.0, 0.95, 0.84)])

## Radiator paint households pick from (furn_radiator_a_*, one per flat, RadiatorFit): aluminium paint
## most of all, then cream, landlord white, pale green and chocolate brown. Multiplies the near-white
## paint sheet.
@export var radiator_colors: PackedColorArray = PackedColorArray([Color(0.8, 0.82, 0.84), Color(0.8, 0.82, 0.84),
	Color(1.0, 0.95, 0.82), Color(1, 1, 1), Color(0.78, 0.88, 0.76), Color(0.56, 0.43, 0.33)])
## Nightstand finishes households pick from (furn_nightstand_a, _b, one per flat, BedsideFit): maple,
## walnut, dark oak, honey pine, teak, and the painted white and cream of a hand-me-down. Multiplies
## the light wood sheet.
@export var nightstand_colors: PackedColorArray = PackedColorArray([Color(0.95, 0.76, 0.52), Color(0.6, 0.42, 0.3),
	Color(0.48, 0.36, 0.27), Color(1.0, 0.84, 0.58), Color(0.8, 0.55, 0.37), Color(1.0, 0.99, 0.96),
	Color(0.99, 0.93, 0.8)])
## A front room of a radiator spec's pair_area or more, with a radiator under one window, gets a second
## under another for this share of households (FlatRadiators): parlors were often fitted one per window.
@export_range(0.0, 1.0) var radiator_pair_chance: float = 0.5

@export_group("Plan variants")
## How each storey is cut up, picked per house and floor from the building id (same every visit).
@export var split_chance: float = 0.3 ## an upper floor cut into a front studio and a rear flat
@export var parlor_chance: float = 0.5 ## a stoop house's parlor floor kept as a double parlor
@export var parlor_open_m: Vector2 = Vector2(1.8, 1.6) ## its wide openings: front to middle, middle to back
@export var corridor_m: float = 0.95 ## the rear flat's private corridor beside the stair hall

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
