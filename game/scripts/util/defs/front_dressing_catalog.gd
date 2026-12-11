class_name FrontDressingCatalog
extends Resource
## What FrontDresser hangs on a building front (bible 10_art_direction.md, pass 5 "Lived in": "two
## buildings of the same model never look alike"). Two kinds of dressing:
##  - window coverings, drawn on the glass by facade_window.gdshader, so they fit any window;
##  - pieces from the front dressing kit (assets/blender/dressing/front_dressing.py), each with the
##    opening or wall space it fits, where it mounts, and how likely it is in each district.
## A house is split into households, one per floor (most rowhouses in Mercer Flats and the Old
## Harbor were cut into floor-through apartments by 2003). A household picks one way of covering its
## windows and its own pieces, so a floor reads as one family's and the next floor as another's.

## Kinds of household, by district. A district without an entry uses "default".
@export var household_weights: Dictionary = {
	"MERCER FLATS": {"tidy": 2.0, "plain": 4.0, "poor": 3.0, "old_timer": 2.0, "vacant": 1.0, "grow": 0.25},
	"THE DOCKS: OLD HARBOR": {"tidy": 1.5, "plain": 4.0, "poor": 3.0, "old_timer": 3.0, "vacant": 1.5, "grow": 0.2},
	"IRONSIDE": {"plain": 3.0, "poor": 4.0, "vacant": 3.0, "grow": 0.5},
	"GILMAN HEIGHTS": {"tidy": 6.0, "plain": 3.0, "old_timer": 2.0},
	"DOWNTOWN": {"tidy": 3.0, "plain": 4.0, "poor": 1.0, "vacant": 1.0},
	"BAYVIEW": {"tidy": 8.0, "plain": 1.0},
	"default": {"tidy": 2.0, "plain": 4.0, "poor": 2.0, "old_timer": 2.0, "vacant": 1.0},
}

## Coverings (window_coverings.png cells: 0 shade, 1 blind, 2 curtain, 3 lace, 4 sheet, 5 foil,
## 6 newspaper, 7 cardboard; -1 bare glass) each kind of household uses. A household picks one for
## most of its windows and now and then another for a single window (miss_chance).
@export var household_covers: Dictionary = {
	"tidy": {2: 4.0, 1: 2.0, 0: 2.0, 3: 1.0},
	"plain": {1: 4.0, 0: 3.0, 2: 1.5, -1: 1.0},
	"poor": {4: 3.0, 1: 2.0, 0: 1.5, -1: 2.0, 7: 0.6},
	"old_timer": {3: 4.0, 0: 2.0, 2: 1.5},
	"vacant": {6: 3.0, -1: 2.0},
	"grow": {5: 1.0},
}
@export var miss_chance: float = 0.2

## Front door leaves (assets/blender/dressing/doors.py), picked by the street-level household. A
## leaf is a real Door: its build sets the kick rule (03_player_and_controls.md: hollow 1 kick,
## solid 3, steel never). Altered fronts (a shallow aluminium frame, door anchor leaf_d under
## altered_below_m) rarely keep the original wood doors.
@export var door_leaves: Dictionary = {
	"tidy": {"door_panel4": 3.0, "door_brownstone": 3.0, "door_flush": 1.0},
	"plain": {"door_panel4": 2.0, "door_flush": 3.0, "door_alu": 1.0, "door_steel": 1.0},
	"poor": {"door_flush": 3.0, "door_steel": 2.0, "door_alu": 1.0},
	"old_timer": {"door_panel4": 4.0, "door_brownstone": 2.0},
	"vacant": {"door_boarded": 4.0, "door_steel": 1.0},
	"grow": {"door_steel": 4.0, "door_flush": 1.0},
}
@export var door_builds: Dictionary = {"door_panel4": &"solid", "door_brownstone": &"solid", "door_flush": &"hollow",
	"door_alu": &"hollow", "door_steel": &"steel", "door_boarded": &"hollow"}
## On an altered front the original wood leaves are this much less likely and the aluminium one more.
@export var altered_below_m: float = 0.15
@export var altered_wood: float = 0.25
@export var altered_alu: float = 3.0
## Leaves that keep their own finish (aluminium, plywood over steel) instead of the house's door paint.
@export var unpainted_leaves: Array[String] = ["door_alu"]
## How far each covering is drawn, as a range of 0..7 steps (shade and blind: how far down; curtain:
## how wide the gap; lace and cardboard: how high from the sill).
@export var cover_drawn: Dictionary = {0: Vector2i(1, 7), 1: Vector2i(2, 7), 2: Vector2i(0, 6), 3: Vector2i(3, 7),
	4: Vector2i(7, 7), 5: Vector2i(7, 7), 6: Vector2i(7, 7), 7: Vector2i(1, 5)}
## The shade, curtain and sheet colours, as the shader's palette (8 entries, uniform cover_colors).
@export var cover_colors: Array[Color] = [Color8(226, 214, 180), Color8(176, 110, 110), Color8(84, 96, 140),
	Color8(126, 130, 84), Color8(140, 58, 62), Color8(204, 170, 92), Color8(140, 170, 196), Color8(232, 230, 222)]

## Paint for the kit's paintable parts, by palette name.
@export var paints: Dictionary = {
	"awning": [Color8(70, 112, 84), Color8(116, 84, 62), Color8(222, 212, 184), Color8(154, 54, 52),
		Color8(64, 74, 116), Color8(232, 232, 228)],
	"planter": [Color8(232, 230, 222), Color8(56, 82, 60), Color8(112, 80, 58), Color8(46, 46, 48)],
	"steel": [Color8(42, 42, 44), Color8(220, 220, 214), Color8(76, 58, 44), Color8(48, 74, 56)],
	"mailbox": [Color8(40, 40, 42), Color8(150, 122, 64), Color8(214, 212, 204)],
}

## The pieces. Keys:
##   id, scene; mount: window_head | window_sill | window_face | in_window | wall | door_side;
##   fit_w, fit_h (Vector2, m): opening sizes it fits (window mounts); size (Vector2, m): the wall
##     space it takes (wall and door_side mounts), checked against every other opening and piece;
##   stretch: "" (real size), "x" (across the opening), "xy" (over the opening);
##   pad (Vector2, m): extra width and height over the opening when stretched;
##   floors: which floors ("ground", "upper", "basement"); households: kinds it goes with;
##   districts: chance per household (window and per-household pieces) or per house (house: true);
##   per: "window" (each window of the household, all or none), "one" (one window of the household),
##     "house" (once per house); paint: palette name or ""; excludes: piece ids it can't share a
##     window with; clear_above (m): room it needs above the opening's head; cover: covering it
##     forces on its window (-1 bare) or absent.
@export var pieces: Array[Dictionary] = [
	{"id": "board_up", "scene": "res://scenes/dressing/dress_board_up.tscn", "mount": "window_face",
		"fit_w": Vector2(0.5, 1.5), "fit_h": Vector2(0.4, 2.2), "stretch": "xy", "pad": Vector2(0.12, 0.12),
		"floors": ["ground", "upper", "basement"], "households": ["vacant"], "per": "window", "paint": "",
		"districts": {"MERCER FLATS": 0.5, "THE DOCKS: OLD HARBOR": 0.5, "IRONSIDE": 0.7, "default": 0.3}},
	{"id": "grille", "scene": "res://scenes/dressing/dress_grille.tscn", "mount": "window_face",
		"fit_w": Vector2(0.6, 1.4), "fit_h": Vector2(1.0, 2.2), "stretch": "xy", "pad": Vector2(0.1, 0.08),
		"floors": ["ground"], "households": ["tidy", "plain", "poor", "old_timer", "grow"], "per": "window",
		"paint": "steel", "districts": {"MERCER FLATS": 0.3, "THE DOCKS: OLD HARBOR": 0.25, "IRONSIDE": 0.5,
		"DOWNTOWN": 0.2, "GILMAN HEIGHTS": 0.02, "default": 0.1}},
	{"id": "awning_alu", "scene": "res://scenes/dressing/dress_awning_alu.tscn", "mount": "window_head",
		"fit_w": Vector2(0.6, 1.4), "fit_h": Vector2(0.8, 2.2), "stretch": "x", "pad": Vector2(0.2, 0.0),
		"clear_above": 0.62, "floors": ["ground", "upper"], "households": ["tidy", "plain", "old_timer"],
		"per": "window", "paint": "awning", "districts": {"MERCER FLATS": 0.16, "THE DOCKS: OLD HARBOR": 0.12,
		"GILMAN HEIGHTS": 0.2, "IRONSIDE": 0.05, "default": 0.08}},
	{"id": "awning_canvas", "scene": "res://scenes/dressing/dress_awning_canvas.tscn", "mount": "window_head",
		"fit_w": Vector2(0.6, 1.4), "fit_h": Vector2(0.8, 2.2), "stretch": "x", "pad": Vector2(0.24, 0.0),
		"clear_above": 0.55, "floors": ["ground"], "households": ["tidy", "old_timer"], "per": "window",
		"paint": "awning", "districts": {"MERCER FLATS": 0.06, "THE DOCKS: OLD HARBOR": 0.04, "GILMAN HEIGHTS": 0.15,
		"BAYVIEW": 0.2, "default": 0.03}},
	{"id": "planter", "scene": "res://scenes/dressing/dress_planter.tscn", "mount": "window_sill",
		"fit_w": Vector2(0.6, 1.4), "fit_h": Vector2(0.5, 2.2), "stretch": "x", "pad": Vector2(0.0, 0.0),
		"floors": ["ground", "upper"], "households": ["tidy", "old_timer"], "per": "window", "paint": "planter",
		"excludes": ["grille", "ac_unit", "box_fan"], "districts": {"MERCER FLATS": 0.2, "THE DOCKS: OLD HARBOR": 0.25,
		"GILMAN HEIGHTS": 0.3, "BAYVIEW": 0.3, "default": 0.1}},
	{"id": "ac_unit", "scene": "res://scenes/props/prop_ac_unit_a.tscn", "mount": "window_sill",
		"fit_w": Vector2(0.8, 1.6), "fit_h": Vector2(1.0, 2.2), "stretch": "", "pad": Vector2.ZERO,
		"floors": ["upper"], "households": ["tidy", "plain", "poor", "old_timer"], "per": "one", "paint": "",
		"collide": true, "excludes": ["planter", "box_fan", "awning_alu"],
		"districts": {"MERCER FLATS": 0.35, "THE DOCKS: OLD HARBOR": 0.3, "IRONSIDE": 0.25, "default": 0.3}},
	{"id": "box_fan", "scene": "res://scenes/dressing/dress_box_fan.tscn", "mount": "in_window",
		"fit_w": Vector2(0.6, 1.6), "fit_h": Vector2(1.0, 2.2), "stretch": "", "pad": Vector2.ZERO,
		"floors": ["upper"], "households": ["plain", "poor"], "per": "one", "paint": "",
		"excludes": ["planter", "ac_unit"], "districts": {"MERCER FLATS": 0.15, "THE DOCKS: OLD HARBOR": 0.12,
		"default": 0.1}},
	{"id": "sign_for_rent", "scene": "res://scenes/dressing/dress_sign_0.tscn", "mount": "in_window",
		"fit_w": Vector2(0.6, 1.6), "fit_h": Vector2(0.8, 2.2), "stretch": "", "pad": Vector2.ZERO,
		"floors": ["ground", "upper"], "households": ["vacant"], "per": "one", "paint": "",
		"districts": {"MERCER FLATS": 0.6, "THE DOCKS: OLD HARBOR": 0.6, "default": 0.4}},
	{"id": "sign_dog", "scene": "res://scenes/dressing/dress_sign_1.tscn", "mount": "in_window",
		"fit_w": Vector2(0.6, 1.6), "fit_h": Vector2(0.8, 2.2), "stretch": "", "pad": Vector2.ZERO,
		"floors": ["ground"], "households": ["plain", "poor", "old_timer", "grow"], "per": "one", "paint": "",
		"districts": {"MERCER FLATS": 0.08, "IRONSIDE": 0.15, "default": 0.05}},
	{"id": "sign_no_menus", "scene": "res://scenes/dressing/dress_sign_2.tscn", "mount": "in_window",
		"fit_w": Vector2(0.6, 1.6), "fit_h": Vector2(0.8, 2.2), "stretch": "", "pad": Vector2.ZERO,
		"floors": ["ground"], "households": ["tidy", "plain", "old_timer"], "per": "one", "paint": "",
		"districts": {"MERCER FLATS": 0.08, "THE DOCKS: OLD HARBOR": 0.06, "default": 0.04}},
	{"id": "sign_no_soliciting", "scene": "res://scenes/dressing/dress_sign_3.tscn", "mount": "in_window",
		"fit_w": Vector2(0.6, 1.6), "fit_h": Vector2(0.8, 2.2), "stretch": "", "pad": Vector2.ZERO,
		"floors": ["ground"], "households": ["tidy", "old_timer"], "per": "one", "paint": "",
		"districts": {"MERCER FLATS": 0.05, "GILMAN HEIGHTS": 0.1, "default": 0.04}},
	{"id": "sat_dish", "scene": "res://scenes/dressing/dress_sat_dish.tscn", "mount": "wall",
		"size": Vector2(0.5, 0.7), "floors": ["upper"], "households": ["plain", "poor", "tidy"], "per": "one",
		"paint": "", "districts": {"MERCER FLATS": 0.3, "THE DOCKS: OLD HARBOR": 0.25, "IRONSIDE": 0.3, "default": 0.15}},
	{"id": "flag", "scene": "res://scenes/dressing/dress_flag.tscn", "mount": "wall", "size": Vector2(0.3, 0.3),
		"floors": ["ground", "upper"], "households": ["old_timer", "tidy"], "per": "one", "paint": "",
		"districts": {"MERCER FLATS": 0.15, "THE DOCKS: OLD HARBOR": 0.2, "GILMAN HEIGHTS": 0.25, "default": 0.1}},
	{"id": "mailbox", "scene": "res://scenes/dressing/dress_mailbox_%d.tscn", "per_household": true, "mount": "door_side",
		"size": Vector2(0.34, 0.4), "at": Vector2(0.0, 1.0), "per": "house", "paint": "mailbox",
		"districts": {"default": 0.85}},
	{"id": "buzzer", "scene": "res://scenes/dressing/dress_buzzer.tscn", "mount": "door_side", "needs_split": true,
		"size": Vector2(0.2, 0.28), "at": Vector2(0.0, 1.35), "per": "house", "paint": "",
		"districts": {"default": 0.7}},
	{"id": "numbers", "scene": "res://scenes/dressing/dress_numbers_%d.tscn", "variants": 4, "mount": "door_side",
		"size": Vector2(0.3, 0.3), "at": Vector2(0.0, 1.75), "per": "house", "paint": "",
		"districts": {"default": 0.6}},
]
