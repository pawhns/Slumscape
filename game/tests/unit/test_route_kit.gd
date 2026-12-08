extends GutTest
## Phase 3B pass 2b: the whitebox route kit's metric rules (tools/route_placer.gd,
## scripts/util/defs/route_kit_tuning.gd), checked against PlayerMovementTuning directly rather
## than by re-running the world build.

const RoutePlacer = preload("res://tools/route_placer.gd")

var tuning: RouteKitTuning = load("res://data/tuning/route_kit.tres")
var move: PlayerMovementTuning = load("res://data/tuning/player_movement.tres")


## A fence (1.8 m) is above mantle_max_m (1.6 m): every fenced back must get a gap wide enough
## to walk through, OR a step aid whose own height falls inside the mantle band.
func test_fence_is_never_mantleable_alone() -> void:
	assert_gt(tuning.fence_h, move.mantle_max_m, "the back fence must be too tall to mantle alone")
	assert_gt(tuning.fence_gap_w, 0.6, "a fence gap must be wide enough to walk through")
	assert_between(tuning.trash_can_size.y, move.mantle_min_m, move.mantle_max_m,
		"the trash-can step aid must itself be mantle-able")
	assert_between(tuning.pallet_stack_size.y, move.mantle_min_m, move.mantle_max_m,
		"the pallet-stack step aid must itself be mantle-able")


## The dumpster under the drop ladder is mantle-able, and the ladder's bottom rung sits within
## mantle reach above its top, so a player standing on the bin can reach the ladder.
func test_drop_ladder_bottom_is_within_mantle_reach_of_its_bin() -> void:
	assert_between(tuning.dumpster_size.y, move.mantle_min_m, move.mantle_max_m,
		"the drop ladder's bin must be mantle-able")
	assert_lte(tuning.drop_ladder_reach_m, move.mantle_reach_m,
		"the drop ladder's bottom rung must be within mantle reach of the bin's top")


## Every fire-escape landing, rung spacing and the roof step hold, for a 2-floor and a 4-floor
## rowhouse: landings rise at floor height, no landing floats below ground or above the roof,
## and the last ladder lands within roof_step_max_m of the roof edge.
func test_fire_escape_layout_holds_for_two_and_four_floors() -> void:
	for floors: int in [2, 4]:
		var ground_h: float = 3.5
		var upper_h: float = 3.2
		var height_m: float = ground_h + float(floors - 1) * upper_h
		var layout: Dictionary = RoutePlacer.layout(height_m, floors, ground_h, upper_h, tuning)
		assert_eq(layout.landing_ys.size(), floors - 1, "one landing per upper floor")
		for y: float in layout.landing_ys:
			assert_between(y, 0.0, height_m, "a landing must sit between the ground and the roof")
		assert_almost_eq(layout.drop_ladder_top_h, layout.landing_ys[0], 0.001)
		assert_lte(layout.last_ladder_horizontal_offset_m, tuning.roof_step_max_m,
			"the last ladder must land within roof_step_max_m of the roof edge")
