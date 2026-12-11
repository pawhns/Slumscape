class_name RowhouseVariety
extends Resource
## How the world picks a facade-kit house for each row-house front (RowhousePicker), so a street
## never reads as one house copied: weights per type, which wall recipes each type can wear, how often
## a cornice was replaced or a ground floor altered, and the paint people chose. Values live in
## data/tuning/rowhouse_variety.tres.

## Relative weight of each kit type: a brick Italianate, b brownstone, c bay-front, d altered 2003
## front, e frame house.
@export var type_weights: Dictionary = {"a": 3.0, "b": 2.0, "c": 2.0, "d": 2.0, "e": 1.0}
## Which types can wear a district recipe's body texture, by texture-name prefix. A body that matches
## none (corrugated metal, plywood) falls back to "other".
@export var body_types: Dictionary = {"brick_": ["a", "c", "d"], "clapboard": ["e"], "siding": ["e"],
	"stucco": ["d"], "block_painted": ["d"], "other": ["d"]}
## Brownstones bring their own stone and can stand on any brick street.
@export var brownstone_on: Array[String] = ["brick_"]
## Recipe base textures the stone slot (base, sills, lintels, stoop) may take; any other base keeps
## the type's own stone, since brick or plywood sills would read wrong.
@export var stone_bases: Array[String] = ["cast_stone", "stucco_rough", "concrete_block"]
## Each type's own wall and stone (rowhouse_kit.py TEX), written out for every house so a mixed house
## (an altered ground floor, a swapped cornice) never inherits the wrong module's finish.
@export var type_textures: Dictionary = {"a": ["brick_red", "cast_stone"], "b": ["sandstone_dark", "sandstone_dark"],
	"c": ["brick_buff", "cast_stone"], "d": ["brick_painted", "stucco_rough"], "e": ["siding_weathered", "concrete_block"]}
## Types that have a walk-down areaway module, and the chance a house of that type has one.
@export var areaway_types: Array[String] = ["a", "d", "e"]
@export var areaway_chance: float = 0.35
@export var mirror_chance: float = 0.5
## Chance a flat front (no bay) wears another flat type's cornice: replaced after a fire or a leak.
@export var cornice_swap_chance: float = 0.25
@export var flat_types: Array[String] = ["a", "b", "d", "e"]
## Chance a stoop house had its ground floor altered (the 2003 front under the old upper floors).
@export var altered_ground_chance: float = 0.15
@export var alterable_types: Array[String] = ["a", "b"]
## A type may not repeat within this many houses along a row (relaxed only when a recipe forces it).
@export var min_type_gap: int = 2
## Floors when the lot gives none: each house one floor up or down from its neighbour
## (10_art_direction.md, Building the city).
@export var min_floors: int = 2
@export var max_floors: int = 4
## Front widths the kit is built at (7 m three-bay, 8.5 m wide three-bay, 10 m four-bay) and how often
## each is used; a run of fronts is split into these, then stretched by at most max_stretch to fill its lot.
## Every house gets an interior, and InteriorAssembler's 2x2 room grid needs about 6.7 m inside the
## party walls, so no front is ever narrower than min_front_m (only a lot shorter than that is).
@export var width_weights: Dictionary = {7.0: 3.0, 8.5: 1.5, 10.0: 0.8}
@export var max_stretch: float = 0.08
@export var min_front_m: float = 7.0
## Types built at each width, and widths too narrow for an areaway (none since the 5.5 m front went).
@export var width_types: Dictionary = {7.0: ["a", "b", "c", "d", "e"], 8.5: ["a", "b", "c", "d", "e"], 10.0: ["a", "b", "c", "d", "e"]}
@export var no_areaway_widths: Array[float] = []
## Each house's own upper-floor height (the kit is drawn at 3.2 m and scaled; never under 3.1 m, since
## interiors use 3.0 m floor-to-floor and a 2.9 m wall), sometimes a band of
## plain wall under the cornice (the bible's parapet jitter), and a taller or squatter cornice.
@export var upper_h_range: Vector2 = Vector2(3.1, 3.5)
@export var attic_chance: float = 0.4
@export var attic_range: Vector2 = Vector2(0.25, 0.7)
@export var cornice_scale_range: Vector2 = Vector2(0.85, 1.3)
## A Second Empire mansard top (cornice type "m") instead of the type's cornice, on flat fronts.
@export var mansard_chance: float = 0.15
## What stands on the roof: 1 chimneys and a vent, 2 a stair bulkhead, 3 vents and a TV antenna.
## Frame houses only get 3 (no brick to build a stack from).
@export var roof_chance: float = 0.8
@export var roof_weights: Dictionary = {1: 2.0, 2: 1.0, 3: 1.0}
@export var masonry_free_types: Array[String] = ["e"]
## Paint the owners chose. Door, window trim and cornice are picked apart, so neighbours never match.
@export var door_paints: Array[Color] = [Color(0.45, 0.75, 0.5), Color(0.38, 0.38, 0.4), Color(1.25, 0.62, 0.52),
	Color(0.55, 0.7, 1.1), Color(1.0, 1.0, 1.0), Color(0.9, 0.8, 0.55), Color(0.6, 0.45, 0.4), Color(0.3, 0.45, 0.6)]
@export var trim_paints: Array[Color] = [Color(1, 1, 1), Color(0.78, 0.88, 0.76), Color(0.85, 0.74, 0.62),
	Color(0.62, 0.62, 0.62), Color(0.95, 0.9, 0.78), Color(0.7, 0.55, 0.5)]
@export var cornice_paints: Array[Color] = [Color(1, 1, 1), Color(0.72, 0.62, 0.55), Color(0.55, 0.55, 0.6),
	Color(1.15, 1.1, 1.0), Color(0.6, 0.7, 0.62), Color(0.85, 0.6, 0.5)]
## Each front's wall a little lighter or darker than the next: decades of different soot and washing.
@export var body_value_jitter: float = 0.08
