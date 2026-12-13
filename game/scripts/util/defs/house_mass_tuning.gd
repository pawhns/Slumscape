class_name HouseMassTuning
extends Resource
## The body behind a rowhouse front (HouseMass): side walls, parapet, roof deck and rear wall.
## Developer (2026-12-11): the sides of buildings are detailed and flush with the rest of the shape.
## Values live in data/tuning/house_mass.tres.

## How deep the house runs back from its front face. Rowhouse lots in Port Carver are about 30 m;
## the houses on them 11 to 14 m, the rest is a yard.
@export var depth_m: Vector2 = Vector2(11.0, 14.0)
@export var parapet_m: float = 0.5 ## party-wall parapet above the roof deck
@export var coping_h_m: float = 0.08
@export var coping_over_m: float = 0.05 ## how far the coping overhangs the wall face
@export var wall_m: float = 0.3 ## wall thickness, for the coping and the window reveals
## Side and rear brick, by atlas cell name (author_mass.py NAMES) and weight.
@export var side_bricks: Dictionary = {"brick_red": 3.0, "brick_sooty": 3.0, "brick_buff": 1.0, "brick_painted": 1.0}
## Party walls (hidden by a neighbour, exposed above a lower one): cement parging patches.
@export var parging_patches: Vector2i = Vector2i(1, 4)
## Exposed row ends: the plaster and tar outline a demolished neighbour left behind, and lot-line
## windows punched in later.
@export var ghost_chance: float = 0.45
## The paint left on that neighbour's rooms, multiplied into the plaster: faded kitchen green,
## bedroom pink, nursery blue, hallway cream, a brown that was wallpaper.
@export var ghost_room_tints: Array[Color] = [Color(0.78, 0.92, 0.8), Color(1.0, 0.82, 0.82), Color(0.8, 0.88, 1.0),
	Color(1.05, 0.98, 0.8), Color(0.86, 0.76, 0.64), Color(0.9, 0.9, 0.9)]
@export var lot_window_chance: float = 0.5
@export var lot_window_m: Vector2 = Vector2(0.7, 1.2)
## Rear wall: one window per this much width on each floor, a steel back door at grade.
@export var rear_window_every_m: float = 2.3
@export var rear_window_m: Vector2 = Vector2(0.9, 1.5)
@export var rear_sill_m: float = 0.85
@export var reveal_m: float = 0.12
@export var back_door_m: Vector2 = Vector2(0.95, 2.1)
## Climbable pipes (downspout, soil stack, flue): each gets a climb volume this far out from the
## wall (x) and reaching this far below the pipe's foot (y), so a player standing under it is inside.
@export var pipe_volume_m: Vector2 = Vector2(0.8, 2.4)
## Walk-ups of 3+ floors get a rear fire escape this often when the spec doesn't say (spec
## "fire_escape": true or false). Its numbers are the route kit's (FireEscape).
@export var fire_escape_chance: float = 0.5
## Exposed row ends (SideDetail): what fills the big blank walls (developer, 2026-12-11: too blank,
## fill them naturally without it feeling generic). Each house rolls its own mix.
## A chimney breast stepping out of the wall and up past the coping: width range, how far proud,
## how high the stack stands above the coping.
@export var breast_chance: float = 0.4
@export var breast_w_m: Vector2 = Vector2(1.0, 1.5)
@export var breast_out_m: float = 0.3
@export var stack_m: float = 1.1
## Windows from when the end faced a street, bricked up later; their sills and lintels stay.
@export var bricked_chance: float = 0.5
@export var bricked_recess_m: float = 0.05
## Cast-iron tie-rod plates at the floor lines, where the joists were tied back to the wall.
@export var tie_rod_chance: float = 0.5
@export var tie_rod_every_m: float = 2.2
## A hand-painted ad from wall_sign_atlas.png, high on the wall (above a demolished neighbour's outline).
@export var sign_chance: float = 0.7
@export var sign_scale: Vector2 = Vector2(1.0, 1.4) ## 64 to 46 px/m: big enough to read across a lot
## Street level: rollered buff paint over old graffiti, and tags (some on the buff).
@export var buff_patches: Vector2i = Vector2i(0, 2)
@export var buff_tints: Array[Color] = [Color(0.5, 0.49, 0.46), Color(0.42, 0.41, 0.4), Color(0.54, 0.47, 0.4),
	Color(0.46, 0.3, 0.26), Color(0.4, 0.42, 0.4)]
@export var tags: Vector2i = Vector2i(0, 3)
## Iron bars over lot-line windows.
@export var bars_chance: float = 0.4
