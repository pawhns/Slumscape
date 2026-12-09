class_name StreetKitTuning
extends Resource
## Street furniture along the sidewalks (10_art_direction.md, pass 4 set dressing): where hydrants,
## news boxes, mailboxes, trash cans and benches stand. Read by scripts/util/street_kit.gd.

@export var seed: int = 5113
## Per corner of a street (each end, each side): the chance of each piece. Corners are where people
## wait, so that's where cities put boxes and cans.
@export var corner_chance: Dictionary = {"hydrant": 0.3, "trashcan": 0.35, "newsbox": 0.3, "mailbox": 0.12}
@export var corner_back_m: float = 2.5 ## how far along the street from where the sidewalk starts
@export var hydrant_step_m: Vector2 = Vector2(70.0, 110.0) ## mid-block hydrants: the mean of these is the spacing
@export var bench_step_m: Vector2 = Vector2(90.0, 160.0) ## bus benches on main streets: the mean is the spacing
@export var bench_min_half_m: float = 3.2 ## main streets only: a road half-width at least this
@export var newsbox_min_half_m: float = 3.5 ## news boxes on through streets, not side lanes
@export var curb_in_m: Dictionary = {"hydrant": 0.5, "trashcan": 0.55, "newsbox": 0.7, "mailbox": 0.7, "bench": 1.3}
@export var min_walk_m: float = 2.5 ## a sidewalk narrower than this gets nothing
@export var clear_m: float = 1.6 ## between pieces, and from lamp posts
## Which way each model's front faces in its own space (yaw, degrees), so it can be turned to face
## the road or the walk: hydrant nozzles to the road, boxes and benches to where people are.
@export var model_yaw_deg: float = 0.0
@export var faces_walk: Array[String] = ["newsbox", "mailbox"]
@export var scenes: Dictionary = {
	"hydrant": "res://scenes/props/prop_hydrant_a.tscn",
	"trashcan": "res://scenes/props/prop_trashcan_a.tscn",
	"newsbox": "res://scenes/props/prop_newsbox_a.tscn",
	"mailbox": "res://scenes/props/prop_mailbox_a.tscn",
	"bench": "res://scenes/props/prop_bench_a.tscn",
}
