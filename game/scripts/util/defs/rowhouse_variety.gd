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
## Paint the owners chose. Door, window trim and cornice are picked apart, so neighbours never match.
@export var door_paints: Array[Color] = [Color(0.45, 0.75, 0.5), Color(0.38, 0.38, 0.4), Color(1.25, 0.62, 0.52),
	Color(0.55, 0.7, 1.1), Color(1.0, 1.0, 1.0), Color(0.9, 0.8, 0.55), Color(0.6, 0.45, 0.4), Color(0.3, 0.45, 0.6)]
@export var trim_paints: Array[Color] = [Color(1, 1, 1), Color(0.78, 0.88, 0.76), Color(0.85, 0.74, 0.62),
	Color(0.62, 0.62, 0.62), Color(0.95, 0.9, 0.78), Color(0.7, 0.55, 0.5)]
@export var cornice_paints: Array[Color] = [Color(1, 1, 1), Color(0.72, 0.62, 0.55), Color(0.55, 0.55, 0.6),
	Color(1.15, 1.1, 1.0), Color(0.6, 0.7, 0.62), Color(0.85, 0.6, 0.5)]
## Each front's wall a little lighter or darker than the next: decades of different soot and washing.
@export var body_value_jitter: float = 0.08
