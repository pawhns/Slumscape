class_name RouteKitTuning
extends Resource
## Numbers for the whitebox route kit (fences, bins, fire escapes) and its city-wide seeded
## placement (tools/route_placer.gd). 01_world.md "Every district is a small world" (vertical
## routes from real things); 10_art_direction.md "Building the city" pass 2.
## Instance: data/tuning/route_kit.tres.

@export var seed: int = 3407
@export var yard_depth_m: float = 3.5 ## building back wall to the fence line
## ponytail: a flat yard depth, not a real parcel line -- lots_v2.json carries no yard-depth
## field yet. Good enough for a pass-2 whitebox; read real yard polygons if pass 3 needs them.

@export_group("Obstacle sizes (m)")
@export var fence_h: float = 1.9 ## too tall to mantle alone (mantle_max_m 1.6); the chain-link panel's height
@export var fence_thick: float = 0.1
@export var fence_gap_w: float = 1.1
@export var dumpster_size: Vector3 = Vector3(1.8, 1.3, 1.3) ## mantle-able (within 0.5 to 1.6)
@export var trash_can_size: Vector3 = Vector3(0.6, 0.9, 0.6)
@export var ac_unit_size: Vector3 = Vector3(0.7, 0.6, 0.5)
@export var pallet_stack_size: Vector3 = Vector3(1.0, 0.8, 1.2)
## Pass 4 street kit models drawn in place of the whitebox boxes (game/assets/models/README.md).
## The route collider keeps the sizes above, so route metrics never change with the art; empty
## means draw the box. ponytail: the model's own collider overlaps the route one; strip it if
## physics cost shows up.
@export var dumpster_scene: String = "res://scenes/props/prop_dumpster_a.tscn"
@export var trash_can_scene: String = "res://scenes/props/prop_trashcan_a.tscn"
## Window unit (docs/research/prop_placement_rules.md section 3): mounted in an upper-floor window
## sill, front/alley-facing, front (+Z) sticking out from the wall. Ground condensers are rare for
## 2003 East Coast rowhouses; see docs/IDEAS.md if one is wanted later.
@export var ac_unit_scene: String = "res://scenes/props/prop_ac_unit_a.tscn"
@export var pallet_scene: String = "res://scenes/props/prop_pallet_stack_a.tscn"
@export var fence_scene: String = "res://scenes/props/prop_fence_chainlink_a.tscn"
@export var fence_panel_w: float = 2.5 ## the chain-link panel's width; runs tile it at native size

@export_group("Placement density (share of eligible rowhouse backs)")
## Kept modest (brief: "a believable density, not every building"): ground pieces now carve the
## navmesh like a building (build_world.gd), and stacking too many of them along one back-yard
## run can fragment the yard navmesh into pockets with no way out, not just slow a route down.
@export var fence_share: float = 0.3
@export var fence_gap_chance: float = 0.3 ## of fenced backs: a gap instead of a step aid
@export var dumpster_share: float = 0.2
@export var trash_can_share: float = 0.25
@export var ac_unit_share: float = 0.3 ## of eligible walls, one unit at a random upper window (research doc: 20-40% of rowhouse upper windows)
@export var pallet_share: float = 0.12
@export var fire_escape_share: float = 0.3 ## of backs with 2+ floors

@export_group("Fire escape (m)")
@export var landing_depth_m: float = 1.2
@export var landing_rail_h_m: float = 1.0
@export var ladder_w_m: float = 0.7
## Ladders alternate ends of the bay, as on a real fire escape, each rising through a hatch in the
## landing above: the hatch is the ladder's width plus this much each side, and runs this deep.
@export var ladder_side_m: float = 0.55 ## from the bay centre (the drop ladder stays over the bin)
@export var hatch_margin_m: float = 0.1
@export var hatch_depth_m: float = 0.7
@export var roof_step_max_m: float = 1.6 ## last ladder must land within this, horizontally, of the roof edge
@export var drop_ladder_reach_m: float = 0.6 ## bottom rung above the bin's top, within mantle_reach_m (0.7)
