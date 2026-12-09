class_name BlockRoutes
extends Resource
## Phase 3B pass 2d: one starter block's chase loops, roof routes, hiding spots and the hand-placed
## route-kit pieces that make them walkable, as data (game/scenes/world/blocks/*.tres).
## 10_art_direction.md "Building the city" pass 2; design/blocks/*.md "Pass 2: layout and flow".
##
## routes[i] = {"name": String, "kind": "chase_loop" | "roof_route",
##   "waypoints": Array[{"pos": Vector3, "how": "walk"|"mantle"|"ladder"|"drop"|"roof"}]}
## `how` on waypoint N describes the leg arriving at N from N-1 (the first waypoint's `how` is
## unused). A chase_loop's last waypoint must land back near its first (tests/unit/test_block_routes.gd).
##
## kit_pieces[i]: a hand-placed, guaranteed route_kit.tres piece (never an RNG offer), built by
## tools/route_placer.gd's place_fixed() via tools/block_routes_loader.gd. Common fields: "kind"
## ("fence"|"dumpster"|"trash_can"|"ac_unit"|"pallet"|"fire_escape"), "pos" (Vector3, ground point),
## "yaw_deg" (which way "along" points; "normal", the wall-facing direction, is 90 deg CCW of it).
## fence adds "length_m" and "gap" (bool); fire_escape adds "length_m" (bay width), "height_m" and
## "floors" (ground_floor_h/upper_floor_h come from WorldBuildTuning, not repeated here).
##
## hiding_spots[i] = {"pos": Vector3, "kind": String, "note": String}. Data only: there is no
## hiding system yet (docs/IDEAS.md flags it if one is needed).

@export var block_id: StringName
@export var routes: Array[Dictionary] = []
@export var kit_pieces: Array[Dictionary] = []
@export var hiding_spots: Array[Dictionary] = []
