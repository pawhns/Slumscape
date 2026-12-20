extends Node3D
## The Carver Arms, graybox hero interior. 13_production_plan.md Phase 3; 01_world.md,
## Mercer Flats in detail: "four floors, eight units, a buzzer that actually works... Unit
## 4B is the player's third home. Mrs. Okafor lives in 2A." Lot L12395, 30.7 x 14.6 m.
##
## Local space: origin at the southwest corner of the ground floor, X east across the two
## units per floor, Z north from the street (z 0) into the building. Floors stack on Y at
## FLOOR_H apart. When the world builder places this at lot L12395, its origin lands on the
## lot's southwest corner with the front door (z 0) facing the street.
##
## Laid out like a real walk-up: the street door opens into a lobby in the middle of the front,
## the stair climbs the back of the central core in two flights a storey (WalkupKit), and each
## floor's two flats open off the stair landing. Every flat is a floor-through railroad flat from
## ApartmentPlanner (living room at the street, kitchen and bath, bedroom at the back), the same
## plan the row houses use. On the ground floor the landlord's office takes the front of A.
## Units 2A and 4B keep hand-picked furniture (hero units, 2A for Mrs. Okafor, 4B the player's
## eventual home) in the same rooms.

const FLOOR_H: float = 3.0
const DEPTH: float = 12.0
const UNIT_W: float = 5.8
const CORE_W: float = 2.4 ## two 1.0 m flights, the divider, and a wall each side
const CORE_WALL: float = 0.1
const SLAB: float = 0.2
const WALL_H: float = FLOOR_H - SLAB ## floor top to the underside of the slab above
const STAIR_FZ: float = 5.0 ## lobby and landing in front of this, flights behind it
const OFFICE_D: float = 3.7 ## the landlord's office: front of the ground floor's A side
const WALL_COLOR: Color = Color(0.68, 0.6, 0.5)

## Off when embedded in a combined test scene that brings its own rig and player
## (scenes/test/interiors.tscn): standalone (the default) still works on its own.
@export var spawn_extras: bool = true

var _mats: Dictionary = {}
var _record: BuildingRecord = BuildingRecord.new() ## placeholder until the world wires the real one in by lot id


func _ready() -> void:
	if spawn_extras:
		var rig := LightRig.new()
		rig.preset = load("res://data/tuning/light_day.tres")
		add_child(rig)
	_slab()
	_front_door()
	for floor_i: int in 4:
		_floor(floor_i)
	_roof()
	if spawn_extras:
		var player := Player.new()
		player.position = Vector3(UNIT_W + CORE_W * 0.5, 0.1, -4)
		add_child(player)


func _floor(floor_i: int) -> void:
	var t: HouseInteriorTuning = load(InteriorAssembler.TUNING_PATH)
	var y: float = floor_i * FLOOR_H
	var top: float = y + WALL_H
	var w: float = UNIT_W * 2 + CORE_W
	var m: int = WalkupKit.flight_steps(FLOOR_H, t)
	var ce: float = STAIR_FZ + WalkupKit.core_length(m, t)
	var core := WalkupKit.Frame.new(Vector3(UNIT_W + CORE_WALL, 0, 0), Vector3.RIGHT, Vector3.BACK)
	var cw: float = CORE_W - CORE_WALL * 2.0
	var shell := ShellMesh.new()
	var floor_col := Color(0.45, 0.42, 0.38)
	if floor_i == 0:
		shell.add_span(Vector3(0, y - SLAB, 0), Vector3(w, y, DEPTH), floor_col)
	else:   # open over the flights below
		shell.add_span(Vector3(0, y - SLAB, 0), Vector3(w, y, STAIR_FZ), floor_col)
		shell.add_span(Vector3(0, y - SLAB, ce), Vector3(w, y, DEPTH), floor_col)
		shell.add_span(Vector3(0, y - SLAB, STAIR_FZ), Vector3(UNIT_W + CORE_WALL, y, ce), floor_col)
		shell.add_span(Vector3(UNIT_W + CORE_WALL + WalkupKit.core_width(t), y - SLAB, STAIR_FZ), Vector3(w, y, ce), floor_col)
	# the core: divider, flights (or the top floor's rail), the closet wall behind the stair
	core.box(shell, t.lane_m, y, STAIR_FZ, t.lane_m + t.divider_m, top, STAIR_FZ + (m - 1) * t.tread_m, t.hall_color)
	if floor_i < 3:
		WalkupKit.flights(shell, core, y, FLOOR_H, m, STAIR_FZ, t, floor_i == 0)
	else:
		core.box(shell, 0, y, STAIR_FZ, t.lane_m, y + t.rail_h_m, STAIR_FZ + 0.05, t.stair_color)
	WalkupKit.wall(shell, self, core, Vector2(0, ce + t.partition_m * 0.5), Vector2(cw, ce + t.partition_m * 0.5), y, top, [], t.hall_color, t)
	var entry_d: float = STAIR_FZ - t.floor_landing_m * 0.5
	var lobby_d: float = 0.0 if floor_i == 0 else STAIR_FZ - t.floor_landing_m
	if floor_i > 0:   # upper floors: the landing's front wall, B's foyer in front of it
		core.box(shell, 0, y, lobby_d - t.partition_m, cw, top, lobby_d, t.hall_color)
	var a_doors: Array = [{"at": entry_d, "w": t.entry_door_w_m, "leaf": true}]
	if floor_i == 0:
		a_doors.append({"at": OFFICE_D * 0.5, "w": t.door_w_m, "leaf": true})
	var b_doors: Array = [{"at": entry_d, "w": t.entry_door_w_m, "leaf": true}]
	var left_x: float = UNIT_W + CORE_WALL * 0.5
	var right_x: float = UNIT_W + CORE_W - CORE_WALL * 0.5
	var flat_side := WalkupKit.Frame.new(Vector3.ZERO, Vector3.RIGHT, Vector3.BACK)
	# A's wall runs the whole depth; on upper floors the core's front, over the lobby, is B's foyer
	WalkupKit.wall(shell, self, flat_side, Vector2(left_x, 0), Vector2(left_x, DEPTH), y, top, a_doors, t.hall_color, t, entry_d)
	WalkupKit.wall(shell, self, flat_side, Vector2(right_x, lobby_d), Vector2(right_x, DEPTH), y, top, b_doors, t.hall_color, t, entry_d)
	var a_id: StringName = "carver_%da" % (floor_i + 1)
	var b_id: StringName = "carver_%db" % (floor_i + 1)
	var a_over: Dictionary = {}
	var b_over: Dictionary = {}
	if floor_i == 1:   # 2A is Mrs. Okafor's
		a_over = _hero_furniture(Color(0.55, 0.35, 0.3), Color(0.35, 0.45, 0.4))
	elif floor_i == 3:   # 4B is the player's eventual home
		b_over = _hero_furniture(Color(0.4, 0.35, 0.55), Color(0.5, 0.45, 0.3))
	if floor_i == 0:
		_landlord_office(Vector3(0, y, 0))
		shell.add_span(Vector3(0, y, OFFICE_D - 0.05), Vector3(UNIT_W, top, OFFICE_D + 0.05), WALL_COLOR)
		_flat(shell, t, a_id, WalkupKit.Frame.new(Vector3(UNIT_W, 0, OFFICE_D + 0.05), Vector3.LEFT, Vector3.BACK), y, top, DEPTH - OFFICE_D - 0.05, entry_d - OFFICE_D - 0.05, a_over)
	else:
		_flat(shell, t, a_id, WalkupKit.Frame.new(Vector3(UNIT_W, 0, 0), Vector3.LEFT, Vector3.BACK), y, top, DEPTH, entry_d, a_over)
	_flat(shell, t, b_id, WalkupKit.Frame.new(Vector3(UNIT_W + CORE_W, 0, 0), Vector3.RIGHT, Vector3.BACK), y, top, DEPTH, entry_d, b_over)
	# hall life: mailboxes and the buzzer on the lobby's B wall, a mat and plate at each flat door,
	# a bulb over every landing. mirror runs u from the B wall's face back across the core.
	var mirror := WalkupKit.Frame.new(Vector3(UNIT_W + CORE_W - CORE_WALL, 0, 0), Vector3.LEFT, Vector3.BACK)
	if floor_i == 0:
		HallDressing.entry(shell, mirror, y, 8, STAIR_FZ - t.floor_landing_m, t, self)
	HallDressing.flat_door(shell, mirror, cw + CORE_WALL * 0.5, y, entry_d, t.entry_door_w_m, floor_i * 2 + 1, t)
	HallDressing.flat_door(shell, core, cw + CORE_WALL * 0.5, y, entry_d, t.entry_door_w_m, floor_i * 2 + 2, t)
	HallDressing.bulb(shell, self, core, cw * 0.5, (lobby_d + STAIR_FZ) * 0.5 if floor_i > 0 else STAIR_FZ * 0.5, top, t)
	add_child(shell.commit("floor_%d" % floor_i))
	_shell(floor_i, y)


## One flat: planner rooms and walls in frame f (u from the core wall outward), furniture restored
## from the building record.
func _flat(shell: ShellMesh, t: HouseInteriorTuning, unit_id: StringName, f: WalkupKit.Frame, y: float, top: float, depth: float,
		entry_d: float, overrides: Dictionary) -> void:
	var off: float = CORE_WALL * 0.5
	var plan: Dictionary = WalkupKit.shift_plan(ApartmentPlanner.railroad(UNIT_W - off, depth, entry_d, t), off)
	for wl: Dictionary in plan.walls:
		WalkupKit.wall(shell, self, f, wl.a, wl.b, y, top, wl.doors, WALL_COLOR, t)
	var clear: Array[Rect2] = ApartmentPlanner.clearances(plan.walls + [{"a": Vector2(0, 0), "b": Vector2(0, depth),
		"doors": [{"at": entry_d, "w": t.entry_door_w_m}]}], t)
	var rooms := Node3D.new()
	rooms.name = String(unit_id)
	add_child(rooms)
	WalkupKit.furnish(shell, rooms, f, unit_id, plan.rooms, clear, y, t, overrides, plan.walls)
	InteriorAssembler.restore_state(rooms, unit_id, _record)


func _hero_furniture(bed_color: Color, sofa_color: Color) -> Dictionary:
	return {
		"living": [{"name": &"sofa", "size": Vector3(2.0, 0.8, 0.8), "rel": Vector2(0.55, 0.85), "color": sofa_color, "movable": false,
			"scene": "res://scenes/furniture/furn_sofa_a.tscn"}],
		"bedroom": [{"name": &"bed", "size": Vector3(1.48, 0.95, 1.97), "rel": Vector2(0.5, 0.6), "color": bed_color, "movable": false,
			"scene": "res://scenes/furniture/furn_bed_a.tscn", "head_to_wall": true},
			{"name": &"nightstand", "color": Color(0.4, 0.3, 0.2), "movable": false, "bedside": {"of": &"bed", "gap": 0.04,
				"pair_chance": 1.0, "variants": [{"scene": "res://scenes/furniture/furn_nightstand_a.tscn",
				"size": Vector3(0.476, 0.647, 0.371)}]}}],
		"kitchen": [{"name": &"table", "size": Vector3(1.2, 0.75, 0.8), "rel": Vector2(0.55, 0.5), "color": Color(0.4, 0.3, 0.2), "movable": true}],
	}


## Outer walls for one floor. The ground floor's street wall is _front_door's.
func _shell(floor_i: int, y: float) -> void:
	var w: float = UNIT_W * 2 + CORE_W
	var yc: float = y + WALL_H * 0.5
	_box(Vector3(0.25, WALL_H, DEPTH), Vector3(-0.125, yc, DEPTH * 0.5), WALL_COLOR)
	_box(Vector3(0.25, WALL_H, DEPTH), Vector3(w + 0.125, yc, DEPTH * 0.5), WALL_COLOR)
	_box(Vector3(w + 0.5, WALL_H, 0.25), Vector3(w * 0.5, yc, DEPTH + 0.125), WALL_COLOR)
	if floor_i > 0:
		_box(Vector3(w + 0.5, WALL_H, 0.25), Vector3(w * 0.5, yc, -0.125), WALL_COLOR)


func _landlord_office(o: Vector3) -> void:
	_box(Vector3(2.0, 0.9, 0.5), o + Vector3(2.0, 0.45, 2.0), Color(0.5, 0.4, 0.3)) # counter
	var l := Label3D.new()
	l.text = "Landlord"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.01
	l.position = o + Vector3(2.0, 1.6, 1.8)
	add_child(l)


func _front_door() -> void:
	_box(Vector3(UNIT_W * 2 + CORE_W, WALL_H, 0.2), Vector3(UNIT_W + CORE_W * 0.5, WALL_H * 0.5, 0), WALL_COLOR)
	var hinge := Node3D.new()
	hinge.position = Vector3(UNIT_W + CORE_W * 0.5 - 0.5, 0, 0)
	add_child(hinge)
	var slab := AnimatableBody3D.new()
	slab.position = Vector3(0.45, 1.05, 0)
	hinge.add_child(slab)
	_attach_box(slab, Vector3(0.9, 2.1, 0.05), Color(0.3, 0.3, 0.32))
	var d := Door.new()
	d.state = &"closed"
	d.material = &"solid"
	d.position = Vector3(0.78, 1.0, 0.06)
	hinge.add_child(d)
	var panel: StaticBody3D = _box(Vector3(0.6, 0.8, 0.05), Vector3(UNIT_W + CORE_W * 0.5 + 1.3, 1.4, 0.04), Color(0.35, 0.35, 0.38))
	var l := Label3D.new()
	l.text = "Buzzer\n1A 1B 2A 2B\n3A 3B 4A 4B"
	l.font_size = 24
	l.pixel_size = 0.004
	l.position = Vector3(0, 0.1, 0.03)
	panel.add_child(l)


func _roof() -> void:
	_box(Vector3(UNIT_W * 2 + CORE_W + 0.4, SLAB, DEPTH + 0.4), Vector3(UNIT_W + CORE_W * 0.5, 3 * FLOOR_H + WALL_H + SLAB * 0.5, DEPTH * 0.5), Color(0.3, 0.3, 0.3))


func _slab() -> void:
	_box(Vector3(UNIT_W * 2 + CORE_W + 2.0, 0.3, DEPTH + 2.0), Vector3(UNIT_W + CORE_W * 0.5, -0.15, DEPTH * 0.5), Color(0.4, 0.4, 0.4), &"concrete")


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
	_mats[c] = mat
	return mat
