extends Node3D
## The Harborview Motor Inn, graybox hero interior/exterior. 13_production_plan.md Phase 3;
## design/motel/notes.md for the layout brief (ground 1,2,3 + office, upper 7,6,5,4 on a
## walkway, one diagonal stair between room 3 and the office, a pole sign reading
## "No Tell Motel"). Lot B02320 (design/map/places_v2.csv), 83.8 x 59.0 m.
##
## Local space: building origin (0,0,0) sits at the southwest corner of the ground floor,
## X runs east along the row of rooms, Z runs north (into the building) from the parking
## lot. The lot/parking apron is the +Z side (z 9 to 27: one row of stalls each side of an aisle); the back fence and the start of
## "the motel cut" (01_world.md) are at the -Z side (z -2).
##
## When the world builder places this on its lot, its origin should land on the lot's
## southwest corner with +X toward the lot's long (96.3 m) side, so the parking apron faces
## the street per the sketch.

const ROOM_W: float = 4.0
const ROOM_D: float = 7.5 ## a real motel room: about 4 by 7.5 m
const FLOOR_H: float = 3.0
const WALL_H: float = 2.8 ## floor to the underside of the slab above, so walls meet it
const WALK_D: float = 1.6 ## upper walkway depth
const STAIR_X0: float = 12.5 ## the stair climbs along the facade from here...
const STAIR_X1: float = 17.5 ## ...to the walkway landing in front of room 4
const WALL_COLOR: Color = Color(0.72, 0.65, 0.5)
const STONE_COLOR: Color = Color(0.46, 0.37, 0.29) ## the fieldstone piers (design/motel/reference_motel.jpg)
const CHAIR_COLOR: Color = Color(0.2, 0.2, 0.22)
const SIGN_COLOR: Color = Color(0.9, 0.86, 0.7)
const CUT_WALL_Z: float = -7.6 ## the yards' back wall, just inside the building line on this lot
const CUT_WALL_H: float = 3.2 ## over the 2.05 m a jump and a mantle reach
const CUT_WALL_LEN: float = 60.0 ## the length of the block's yards
const DOOR_COLOR: Color = Color(0.5, 0.2, 0.18)

## Off when embedded in a combined test scene that brings its own rig and player
## (scenes/test/interiors.tscn): standalone (the default) still works on its own.
@export var spawn_extras: bool = true

var _mats: Dictionary = {}


func _ready() -> void:
	if spawn_extras:
		var rig := LightRig.new()
		rig.preset = load("res://data/tuning/light_day.tres")
		add_child(rig)
	_ground_slab()
	_parking_lot()
	# Ground floor: rooms 1, 2, 3 then the office, left to right.
	_room(1, Vector3(0, 0, 0), false)
	_room(2, Vector3(ROOM_W, 0, 0), true) # the player's room: locked, lit by a switch
	_room(3, Vector3(ROOM_W * 2, 0, 0), false)
	_office(Vector3(ROOM_W * 4, 0, 0))
	# Upper floor, the full width as in the sketch: rooms 7, 6, 5, a linen room over the
	# breezeway, room 4 over the office (where the stair lands), a storeroom at the end.
	_room(7, Vector3(0, FLOOR_H, 0), false)
	_room(6, Vector3(ROOM_W, FLOOR_H, 0), false)
	_room(5, Vector3(ROOM_W * 2, FLOOR_H, 0), false)
	_box(Vector3(ROOM_W, WALL_H, ROOM_D), Vector3(ROOM_W * 3.5, FLOOR_H + WALL_H * 0.5, ROOM_D * 0.5), WALL_COLOR)
	_room(4, Vector3(ROOM_W * 4, FLOOR_H, 0), false)
	_box(Vector3(ROOM_W * 0.5, WALL_H, ROOM_D), Vector3(ROOM_W * 5.25, FLOOR_H + WALL_H * 0.5, ROOM_D * 0.5), WALL_COLOR)
	_walkway()
	_stair()
	_piers()
	_roof()
	_roof_sign()
	_pole_sign()
	_back_fence()
	_cut_climb()
	if spawn_extras:
		var player := Player.new()
		player.position = Vector3(ROOM_W * 2, 0.1, 16)
		add_child(player)


## A room shell with a bed, nightstand, TV stand and bathroom nook, a door and a window
## onto the lot. `locked` gives it the key_motel_room_2 lock and a light switch (room 2).
func _room(number: int, base: Vector3, locked: bool) -> void:
	var o: Vector3 = base
	_box(Vector3(ROOM_W - 0.2, 0.04, ROOM_D - 0.2), o + Vector3(ROOM_W * 0.5, 0.02, ROOM_D * 0.5), Color(0.4, 0.3, 0.2), &"wood")
	_box(Vector3(ROOM_W, WALL_H, 0.2), o + Vector3(ROOM_W * 0.5, WALL_H * 0.5, 0), WALL_COLOR) # back wall
	_box(Vector3(0.2, WALL_H, ROOM_D), o + Vector3(0, WALL_H * 0.5, ROOM_D * 0.5), WALL_COLOR) # west wall
	_box(Vector3(0.2, WALL_H, ROOM_D), o + Vector3(ROOM_W, WALL_H * 0.5, ROOM_D * 0.5), WALL_COLOR) # east wall
	_box(Vector3(ROOM_W, 0.2, ROOM_D), o + Vector3(ROOM_W * 0.5, WALL_H + 0.1, ROOM_D * 0.5), WALL_COLOR) # ceiling
	# Lot-facing wall as in the reference photo: a door, then a wide picture window, between
	# the stone piers on the party walls. Openings: door x 0.7 to 1.6, window x 2.0 to 3.6
	# (sill 0.9, head 2.1).
	_front(o, 0.0, 0.7, 0.0, WALL_H)
	_front(o, 0.7, 1.6, 2.1, WALL_H)
	_front(o, 1.6, 2.0, 0.0, WALL_H)
	_front(o, 2.0, 3.6, 0.0, 0.9)
	_front(o, 2.0, 3.6, 2.1, WALL_H)
	_front(o, 3.6, ROOM_W, 0.0, WALL_H)
	# Two chairs outside under the window, the way every room in the photo has them.
	for cx: float in [2.3, 3.2]:
		_chair(o + Vector3(cx, 0, ROOM_D + 0.45))
	var key_id: StringName = &"key_motel_room_2" if locked else &""
	var state: StringName = &"locked" if locked else &"closed"
	_door(o + Vector3(1.15, 0, ROOM_D), 0.0, state, key_id, "Room %d" % number)
	_window(o + Vector3(2.8, 0, ROOM_D), 0.0)
	_box(Vector3(1.6, 0.5, 2.0), o + Vector3(ROOM_W - 1.1, 0.25, 1.2), Color(0.55, 0.3, 0.3)) # bed
	_box(Vector3(0.5, 0.5, 0.5), o + Vector3(ROOM_W - 0.3, 0.25, 0.3), Color(0.4, 0.3, 0.2)) # nightstand
	_box(Vector3(0.4, 0.5, 0.9), o + Vector3(0.35, 0.25, 3.6), Color(0.3, 0.28, 0.26)) # TV stand, facing the bed
	_box(Vector3(0.35, 0.3, 0.5), o + Vector3(0.35, 0.65, 3.6), Color(0.15, 0.15, 0.15)) # TV, graybox
	_box(Vector3(1.4, WALL_H, 1.4), o + Vector3(0.8, WALL_H * 0.5, 0.8), Color(0.68, 0.68, 0.7)) # bathroom at the back, clear of the door
	if number == 2:
		var bulb := OmniLight3D.new()
		bulb.light_color = Color(1.0, 0.85, 0.6)
		bulb.light_energy = 1.6
		bulb.omni_range = 5.0
		bulb.position = o + Vector3(ROOM_W * 0.5, WALL_H - 0.2, ROOM_D * 0.5)
		add_child(bulb)
		var plate: StaticBody3D = _box(Vector3(0.03, 0.12, 0.08), o + Vector3(1.8, 1.3, ROOM_D - 0.12), Color(0.9, 0.9, 0.85))
		var sw := LightSwitch.new()
		sw.lights = [bulb]
		sw.is_on = false
		plate.add_child(sw)


func _front(o: Vector3, x0: float, x1: float, y0: float, y1: float) -> void:
	_box(Vector3(x1 - x0, y1 - y0, 0.2), o + Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, ROOM_D), WALL_COLOR)


## Counter, key board and a back room, with its own door onto the lot.
func _office(base: Vector3) -> void:
	var w: float = ROOM_W * 1.5
	var o: Vector3 = base
	_box(Vector3(w - 0.2, 0.04, ROOM_D - 0.2), o + Vector3(w * 0.5, 0.02, ROOM_D * 0.5), Color(0.42, 0.4, 0.38), &"concrete")
	_box(Vector3(w, WALL_H, 0.2), o + Vector3(w * 0.5, WALL_H * 0.5, 0), WALL_COLOR)
	_box(Vector3(0.2, WALL_H, ROOM_D), o + Vector3(0, WALL_H * 0.5, ROOM_D * 0.5), WALL_COLOR)
	_box(Vector3(0.2, WALL_H, ROOM_D), o + Vector3(w, WALL_H * 0.5, ROOM_D * 0.5), WALL_COLOR)
	_box(Vector3(w, 0.2, ROOM_D), o + Vector3(w * 0.5, WALL_H + 0.1, ROOM_D * 0.5), WALL_COLOR)
	# Door clear of the pier on the party wall at the office's west edge.
	_box(Vector3(0.55, WALL_H, 0.2), o + Vector3(0.275, WALL_H * 0.5, ROOM_D), WALL_COLOR)
	_box(Vector3(0.9, WALL_H - 2.1, 0.2), o + Vector3(1.0, 2.1 + (WALL_H - 2.1) * 0.5, ROOM_D), WALL_COLOR)
	_box(Vector3(w - 1.45, WALL_H, 0.2), o + Vector3(1.45 + (w - 1.45) * 0.5, WALL_H * 0.5, ROOM_D), WALL_COLOR)
	_door(o + Vector3(1.0, 0, ROOM_D), 0.0, &"closed", &"", "Office")
	_box(Vector3(2.4, 0.9, 0.5), o + Vector3(1.8, 0.45, 1.0), Color(0.5, 0.4, 0.3)) # counter
	_box(Vector3(0.8, 1.2, 0.05), o + Vector3(1.8, 1.4, 1.8), Color(0.3, 0.22, 0.15)) # key board
	for i: int in 7:
		_box(Vector3(0.04, 0.04, 0.02), o + Vector3(1.5 + i * 0.1, 1.5, 1.82), Color(0.8, 0.7, 0.3)) # key hooks
	_box(Vector3(w - 0.6, WALL_H, 2.0), o + Vector3(w * 0.5, WALL_H * 0.5, ROOM_D - 1.0), Color(0.6, 0.56, 0.5)) # back room block


## The open upper walkway: a slab with a fascia band and see-through rails (top and mid
## rail between the piers), backed by an invisible 1.1 m blocker so nobody walks off it.
## The rail breaks where the stair's landing meets it.
func _walkway() -> void:
	var w: float = ROOM_W * 5.5
	var z: float = ROOM_D + WALK_D
	_box(Vector3(w, 0.2, WALK_D), Vector3(w * 0.5, FLOOR_H - 0.1, ROOM_D + WALK_D * 0.5), Color(0.45, 0.45, 0.48), &"concrete")
	_box(Vector3(w + 0.4, 0.35, 0.08), Vector3(w * 0.5, FLOOR_H - 0.2, z + 0.04), Color(0.85, 0.83, 0.78)) # fascia
	for seg: Vector2 in [Vector2(0.0, STAIR_X1), Vector2(STAIR_X1 + 1.5, w)]:
		var seg_len: float = seg.y - seg.x
		var mid: float = (seg.x + seg.y) * 0.5
		for h: float in [0.5, 1.0]:
			_box(Vector3(seg_len, 0.05, 0.05), Vector3(mid, FLOOR_H + h, z - 0.05), Color(0.22, 0.22, 0.24))
		var blocker := StaticBody3D.new()
		blocker.position = Vector3(mid, FLOOR_H + 0.55, z - 0.05)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(seg_len, 1.1, 0.1)
		col.shape = shape
		blocker.add_child(col)
		add_child(blocker)


## Fieldstone piers on every party wall, slightly proud of the facade, running both floors
## up to the roof and carrying the walkway's outer edge.
func _piers() -> void:
	var h: float = FLOOR_H + WALL_H
	for x: float in [0.0, ROOM_W, ROOM_W * 2, ROOM_W * 3, ROOM_W * 4, ROOM_W * 5, ROOM_W * 5.5]:
		_box(Vector3(0.7, h, 0.3), Vector3(x, h * 0.5, ROOM_D + 0.1), STONE_COLOR)
		_box(Vector3(0.25, h, 0.25), Vector3(x, h * 0.5, ROOM_D + WALK_D - 0.2), Color(0.3, 0.3, 0.32)) # walkway post


## A metal patio chair: seat and back, graybox.
func _chair(at: Vector3) -> void:
	_box(Vector3(0.45, 0.45, 0.45), at + Vector3(0, 0.225, 0), CHAIR_COLOR)
	_box(Vector3(0.45, 0.5, 0.05), at + Vector3(0, 0.7, -0.2), CHAIR_COLOR)


## One exterior stair climbing along the facade, just outside the walkway, from the lot by
## the breezeway (between room 3 and the office) to a landing at the walkway by room 4.
func _stair() -> void:
	var run: float = STAIR_X1 - STAIR_X0
	var length: float = sqrt(run * run + FLOOR_H * FLOOR_H)
	var z: float = ROOM_D + WALK_D + 0.7
	var stair := StaticBody3D.new()
	stair.position = Vector3((STAIR_X0 + STAIR_X1) * 0.5, FLOOR_H * 0.5 - 0.1, z)
	stair.rotation.z = atan2(FLOOR_H, run)
	add_child(stair)
	_attach_box(stair, Vector3(length, 0.15, 1.4), Color(0.4, 0.4, 0.42))
	Surfaces.tag(stair, &"metal")
	_box(Vector3(1.5, 0.2, 1.4), Vector3(STAIR_X1 + 0.75, FLOOR_H - 0.1, z), Color(0.45, 0.45, 0.48), &"concrete") # landing
	_box(Vector3(length, 0.06, 0.06), stair.position + Vector3(0, 1.0, 0.7), Color(0.3, 0.3, 0.32)).rotation.z = stair.rotation.z


func _roof() -> void:
	var w: float = ROOM_W * 5.5
	# Sits on the upper ceilings and reaches past the walkway, as the sketch's flat roof does.
	var d: float = ROOM_D + WALK_D + 0.5
	_box(Vector3(w + 0.4, 0.25, d), Vector3(w * 0.5, FLOOR_H + WALL_H + 0.2 + 0.125, d * 0.5 - 0.2), Color(0.3, 0.3, 0.3))


## The big cream sign on two posts above the roof, as in the reference photo. Reads MOTEL;
## the pole sign by the road is the one that says No Tell.
func _roof_sign() -> void:
	var top: float = FLOOR_H + WALL_H + 0.45
	var cx: float = ROOM_W * 2.5
	for dx: float in [-3.0, 3.0]:
		_box(Vector3(0.15, 3.0, 0.15), Vector3(cx + dx, top + 1.5, 3.0), Color(0.3, 0.3, 0.32))
	_box(Vector3(9.0, 1.8, 0.2), Vector3(cx, top + 2.6, 3.0), SIGN_COLOR)
	var l := Label3D.new()
	l.text = "MOTEL"
	l.font_size = 160
	l.pixel_size = 0.01
	l.modulate = Color(0.08, 0.08, 0.08)
	l.outline_size = 0
	l.position = Vector3(cx, top + 2.6, 3.12)
	add_child(l)


func _pole_sign() -> void:
	var at: Vector3 = Vector3(ROOM_W * 5.5 + 3.0, 0, ROOM_D - 1.0)
	_box(Vector3(0.2, 6.0, 0.2), at + Vector3(0, 3.0, 0), Color(0.3, 0.3, 0.3))
	_box(Vector3(2.0, 2.4, 0.15), at + Vector3(0, 5.2, 0), Color(0.85, 0.2, 0.2))
	var l := Label3D.new()
	l.text = "No Tell Motel"
	l.font_size = 48
	l.pixel_size = 0.01
	l.position = at + Vector3(0, 5.2, 0.12)
	add_child(l)


## Chain-link fence along the back lot line, with a gap behind the ice machine: the start
## of "the motel cut" (01_world.md).
func _back_fence() -> void:
	var w: float = ROOM_W * 5.5
	var z: float = -2.0
	var ice_x: float = ROOM_W * 2.0 + 1.0
	var gap_w: float = 1.0
	var fence_mat := _mat(Color(0.55, 0.55, 0.58, 0.35))
	for seg: Array in [[0.0, ice_x - gap_w * 0.5], [ice_x + gap_w * 0.5, w]]:
		var seg_w: float = seg[1] - seg[0]
		if seg_w <= 0.0:
			continue
		var body := StaticBody3D.new()
		body.position = Vector3(seg[0] + seg_w * 0.5, 1.1, z)
		add_child(body)
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(seg_w, 2.2, 0.05)
		m.mesh = bm
		m.material_override = fence_mat
		body.add_child(m)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = bm.size
		col.shape = shape
		body.add_child(col)
	_box(Vector3(1.0, 1.4, 0.8), Vector3(ice_x, 0.7, z + 0.5), Color(0.8, 0.82, 0.85)) # ice machine
	var gap := Node3D.new()
	gap.name = "MotelCutGap"
	gap.position = Vector3(ice_x, 0.5, z)
	add_child(gap)


## The yards behind the fence end at a wall to the street, too tall to mantle even from a
## jump; a dumpster lid, an AC unit and a garage roof get you over it (01_world.md, the motel
## cut). Each step is inside the Phase 2 mantle range (0.5 to 1.6 m). The wall runs the length
## of the block's yards, so the only other way out is round through the yards to the far street.
func _cut_climb() -> void:
	var z: float = CUT_WALL_Z
	var wall := _box(Vector3(CUT_WALL_LEN, CUT_WALL_H, 0.3), Vector3(CUT_WALL_LEN * 0.5, CUT_WALL_H * 0.5, z), STONE_COLOR, &"concrete")
	wall.name = "CutWall"
	# Garage against the wall, roof level with its top; the dumpster and the AC unit on its east side.
	var garage := _box(Vector3(6.0, CUT_WALL_H, 5.0), Vector3(5.0, CUT_WALL_H * 0.5, z + 0.15 + 2.5), Color(0.5, 0.47, 0.42), &"concrete")
	garage.name = "CutGarage"
	var dumpster := _box(Vector3(1.8, 1.3, 1.2), Vector3(8.9, 0.65, z + 2.95), Color(0.2, 0.32, 0.24), &"metal")
	dumpster.name = "CutDumpster"
	var ac := _box(Vector3(0.7, 0.9, 1.0), Vector3(8.35, 1.85, z + 1.85), Color(0.75, 0.75, 0.72), &"metal")
	ac.name = "CutAC"
	var drop := Node3D.new()
	drop.name = "CutDrop" # where the player lands on the street side
	drop.position = Vector3(5.0, 0.0, z - 1.0)
	add_child(drop)


func _ground_slab() -> void:
	# Runs out under the walkway too: the covered walk in front of the ground-floor doors.
	var d: float = ROOM_D + WALK_D + 1.0
	_box(Vector3(ROOM_W * 5.5 + 2.0, 0.3, d), Vector3(ROOM_W * 2.75, -0.15, d * 0.5 - 0.5), Color(0.4, 0.4, 0.4), &"concrete")


func _parking_lot() -> void:
	# 18 m: two 5.5 m rows of stalls and a 7 m aisle, enough lot for a motel this size and it
	# leaves room for the yards behind on its block.
	_box(Vector3(ROOM_W * 5.5 + 10.0, 0.1, 18.0), Vector3(ROOM_W * 2.75, -0.05, ROOM_D + WALK_D + 9.5), Color(0.3, 0.3, 0.3), &"concrete")


func _door(at: Vector3, rot_deg: float, state: StringName, key: StringName, caption: String) -> void:
	var hinge := Node3D.new()
	hinge.position = at + Basis(Vector3.UP, deg_to_rad(rot_deg)) * Vector3(-0.45, 0, 0)
	add_child(hinge)
	var slab := AnimatableBody3D.new()
	slab.position = Vector3(0.45, 1.05, 0)
	hinge.add_child(slab)
	_attach_box(slab, Vector3(0.9, 2.1, 0.05), DOOR_COLOR)
	var d := Door.new()
	d.open_angle_deg += rot_deg
	d.ajar_angle_deg += rot_deg
	d.closed_angle_deg = rot_deg
	d.state = state
	d.material = &"steel" if key != &"" else &"hollow"
	d.key_id = key
	d.position = Vector3(0.78, 1.0, 0.06)
	hinge.add_child(d)
	var l := Label3D.new()
	l.text = caption
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.01
	l.position = at + Vector3(0, 2.4, 0.2)
	add_child(l)


func _window(at: Vector3, rot_deg: float) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation_degrees.y = rot_deg
	add_child(root)
	# A picture window: the lower half slides up past the fixed upper pane.
	var sash := AnimatableBody3D.new()
	sash.position = Vector3(0, 1.2, 0.03)
	root.add_child(sash)
	var glass: MeshInstance3D = _attach_box(sash, Vector3(1.6, 0.6, 0.03), Color(0.6, 0.75, 0.8, 0.5))
	_box(Vector3(1.6, 0.6, 0.03), at + Vector3(0, 1.8, -0.03), Color(0.6, 0.75, 0.8, 0.5))
	var w := SashWindow.new()
	w.state = &"closed"
	w.sash = sash
	w.glass = glass
	w.inside_dir = Vector3.BACK
	w.position = Vector3(0, 1.1, 0.12)
	root.add_child(w)


func _box(size: Vector3, pos: Vector3, color: Color, surface: StringName = &"") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)
	_attach_box(body, size, color)
	if surface != &"":
		Surfaces.tag(body, surface)
	return body


func _attach_box(body: Node3D, size: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = _mat(color)
	body.add_child(m)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	return m


func _mat(c: Color) -> StandardMaterial3D:
	if _mats.has(c):
		return _mats[c]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 1.0
	if c.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[c] = mat
	return mat
