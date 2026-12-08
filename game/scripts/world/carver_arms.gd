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
## Units 2A and 4B are hand-furnished (hero units, 2A for Mrs. Okafor, 4B the player's
## eventual home); the rest are InteriorAssembler units, so every other apartment in the
## city can reuse the same building shell and templates.

const FLOOR_H: float = 3.0
const DEPTH: float = 12.0
const UNIT_W: float = 6.0
const CORE_W: float = 2.0
const WALL_H: float = 2.9 ## floor top to the slab above (3.0 m floors, 0.2 m slabs centred on each level)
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
	var y: float = floor_i * FLOOR_H
	_box(Vector3(UNIT_W * 2 + CORE_W, 0.2, DEPTH), Vector3(UNIT_W + CORE_W * 0.5, y, DEPTH * 0.5), Color(0.45, 0.42, 0.38), &"concrete")
	_stair_core(floor_i, y)
	_shell(floor_i, y)
	var a_id: StringName = "carver_%da" % (floor_i + 1)
	var b_id: StringName = "carver_%db" % (floor_i + 1)
	var a_origin := Vector3(0, y, 4.0 if floor_i == 0 else 0.0)
	var b_origin := Vector3(UNIT_W + CORE_W, y, 0)
	if floor_i == 0:
		_landlord_office(Vector3(0, y, 0))
		InteriorAssembler.build_unit(a_id, self, _record, Vector2(UNIT_W, DEPTH - a_origin.z)).position = a_origin
		InteriorAssembler.build_unit(b_id, self, _record, Vector2(UNIT_W, DEPTH)).position = b_origin
	elif floor_i == 1: # 2A is Mrs. Okafor's: hand-furnished
		_hero_unit(a_origin, Color(0.55, 0.35, 0.3), Color(0.35, 0.45, 0.4))
		InteriorAssembler.build_unit(b_id, self, _record, Vector2(UNIT_W, DEPTH)).position = b_origin
	elif floor_i == 3: # 4B is the player's eventual home: hand-furnished
		InteriorAssembler.build_unit(a_id, self, _record, Vector2(UNIT_W, DEPTH - a_origin.z)).position = a_origin
		_hero_unit(b_origin, Color(0.4, 0.35, 0.55), Color(0.5, 0.45, 0.3))
	else:
		InteriorAssembler.build_unit(a_id, self, _record, Vector2(UNIT_W, DEPTH - a_origin.z)).position = a_origin
		InteriorAssembler.build_unit(b_id, self, _record, Vector2(UNIT_W, DEPTH)).position = b_origin


## Outer walls for one floor. Procedural units size their own perimeters to their templates,
## so without this the facade is a ragged cutaway. The ground floor's street wall is _front_door's.
func _shell(floor_i: int, y: float) -> void:
	var w: float = UNIT_W * 2 + CORE_W
	var yc: float = y + WALL_H * 0.5
	_box(Vector3(0.25, WALL_H, DEPTH), Vector3(-0.125, yc, DEPTH * 0.5), WALL_COLOR)
	_box(Vector3(0.25, WALL_H, DEPTH), Vector3(w + 0.125, yc, DEPTH * 0.5), WALL_COLOR)
	_box(Vector3(w + 0.5, WALL_H, 0.25), Vector3(w * 0.5, yc, DEPTH + 0.125), WALL_COLOR)
	if floor_i > 0:
		_box(Vector3(w + 0.5, WALL_H, 0.25), Vector3(w * 0.5, yc, -0.125), WALL_COLOR)


## A furnished unit for 2A and 4B: bed, sofa, table, same footprint as a procedural unit.
func _hero_unit(o: Vector3, bed_color: Color, sofa_color: Color) -> void:
	var depth: float = DEPTH if o.z == 0.0 else DEPTH - 4.0
	_box(Vector3(UNIT_W - 0.2, WALL_H, 0.2), o + Vector3(UNIT_W * 0.5, WALL_H * 0.5, depth), WALL_COLOR)
	_box(Vector3(1.8, 0.5, 2.0), o + Vector3(1.5, 0.25, depth - 1.5), bed_color)
	_box(Vector3(2.0, 0.8, 0.8), o + Vector3(UNIT_W - 1.8, 0.4, 1.2), sofa_color)
	_box(Vector3(1.2, 0.75, 0.8), o + Vector3(UNIT_W - 1.6, 0.375, depth - 1.0), Color(0.4, 0.3, 0.2)) # table
	var hinge := Node3D.new()
	hinge.position = o + Vector3(UNIT_W * 0.5 - 0.5, 0, depth)
	add_child(hinge)
	var slab := AnimatableBody3D.new()
	slab.position = Vector3(0.45, 1.05, 0)
	hinge.add_child(slab)
	_attach_box(slab, Vector3(0.9, 2.1, 0.05), Color(0.4, 0.26, 0.15))
	var d := Door.new()
	d.state = &"closed"
	d.material = &"hollow"
	d.position = Vector3(0.78, 1.0, 0.06)
	hinge.add_child(d)


func _landlord_office(o: Vector3) -> void:
	_box(Vector3(UNIT_W - 0.2, WALL_H, 0.2), o + Vector3(UNIT_W * 0.5, WALL_H * 0.5, 4.0), WALL_COLOR)
	_box(Vector3(2.0, 0.9, 0.5), o + Vector3(2.0, 0.45, 2.0), Color(0.5, 0.4, 0.3)) # counter
	var l := Label3D.new()
	l.text = "Landlord"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.01
	l.position = o + Vector3(2.0, 1.6, 1.8)
	add_child(l)


## Two thin dividing walls (not a solid fill: the shaft between them must stay walkable for the stair).
func _stair_core(floor_i: int, y: float) -> void:
	var x: float = UNIT_W
	_box(Vector3(0.2, WALL_H, DEPTH), Vector3(x, y + WALL_H * 0.5, DEPTH * 0.5), Color(0.5, 0.48, 0.46))
	_box(Vector3(0.2, WALL_H, DEPTH), Vector3(x + CORE_W, y + WALL_H * 0.5, DEPTH * 0.5), Color(0.5, 0.48, 0.46))
	if floor_i == 3:
		return
	var run: float = DEPTH * 0.6
	var rise: float = FLOOR_H
	var length: float = sqrt(run * run + rise * rise)
	var stair := StaticBody3D.new()
	stair.position = Vector3(x + CORE_W * 0.5, y + rise * 0.5, run * 0.5 + 1.0)
	stair.rotation.x = -atan2(rise, run)
	add_child(stair)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(CORE_W - 0.3, 0.15, length)
	m.mesh = bm
	m.material_override = _mat(Color(0.4, 0.4, 0.42))
	stair.add_child(m)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = bm.size
	col.shape = shape
	stair.add_child(col)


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
	_box(Vector3(UNIT_W * 2 + CORE_W + 0.4, 0.2, DEPTH + 0.4), Vector3(UNIT_W + CORE_W * 0.5, 4 * FLOOR_H, DEPTH * 0.5), Color(0.3, 0.3, 0.3))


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
