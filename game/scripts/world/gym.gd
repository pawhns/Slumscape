extends Node3D
## "The gym": the Phase 2 test room with every interactable type, every footstep surface,
## mantle ledges, fall heights, a ladder, a pool and three lighting cases (sun, a dark room
## with a switch, a sodium streetlight). 13_production_plan.md, Phase 2.
## Graybox built in code; nothing here ships. N toggles day and night.

const SURFACES: Array = [
	[&"carpet", Color(0.45, 0.2, 0.22)], [&"wood", Color(0.5, 0.36, 0.22)], [&"concrete", Color(0.5, 0.5, 0.48)],
	[&"metal", Color(0.4, 0.44, 0.48)], [&"gravel", Color(0.42, 0.4, 0.36)], [&"glass", Color(0.6, 0.7, 0.72)],
	[&"puddle", Color(0.22, 0.26, 0.3)],
]

var rig: LightRig
var _mats: Dictionary = {}


func _ready() -> void:
	rig = LightRig.new()
	rig.preset = load("res://data/tuning/light_day.tres")
	add_child(rig)
	_box(Vector3(60, 1, 50), Vector3(10, -0.5, 0), Color(0.36, 0.36, 0.35), &"concrete")
	_surface_lanes()
	_ledges()
	_drop_towers()
	_pool()
	_room()
	_items()
	var sl: SpotLight3D = rig.add_streetlight(Vector3(30, 6, 14))
	sl.name = "Streetlight"
	_box(Vector3(0.15, 6, 0.15), Vector3(30, 3, 14.6), Color(0.2, 0.2, 0.2))
	var player := Player.new()
	player.position = Vector3(0, 0.1, 8)
	add_child(player)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_N:
		var night: bool = rig.preset.resource_path.ends_with("light_day.tres")
		rig.apply(load("res://data/tuning/light_night.tres" if night else "res://data/tuning/light_day.tres"))


## Seven 3 m lanes, one per surface, for footstep radius checks with the noise overlay (F3).
func _surface_lanes() -> void:
	for i: int in SURFACES.size():
		var s: Array = SURFACES[i]
		var b: StaticBody3D = _box(Vector3(2.8, 0.04, 12), Vector3(-12 + i * 3.0, 0.02, -2), s[1], s[0])
		var l := Label3D.new()
		l.text = String(s[0])
		l.font_size = 64
		l.pixel_size = 0.01
		l.rotation_degrees.x = -90
		l.position = Vector3(0, 0.03, 5.5)
		b.add_child(l)


func _ledges() -> void:
	for i: int in 4:
		var h: float = [0.4, 0.8, 1.2, 1.7][i]
		_box(Vector3(2, h, 2), Vector3(12 + i * 3.0, h * 0.5, 6), Color(0.55, 0.5, 0.42))
		_label("%.1f m" % h, Vector3(12 + i * 3.0, h + 0.4, 7.05))


## Platforms at 3, 5 and 9 m: safe, hurts, lethal (03: damage above 3.5 m, death above 8 m).
func _drop_towers() -> void:
	for i: int in 3:
		var h: float = [3.0, 5.0, 9.0][i]
		var x: float = 12.0 + i * 5.0
		_box(Vector3(3, 0.3, 3), Vector3(x, h - 0.15, -8), Color(0.45, 0.45, 0.5))
		_label("%.0f m drop" % h, Vector3(x, h + 0.6, -8))
		# Ladder on the south face.
		_box(Vector3(0.6, h, 0.08), Vector3(x, h * 0.5, -6.45), Color(0.3, 0.3, 0.32))
		var ladder := VolumeArea.new()
		ladder.kind = &"ladder"
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.8, h + 0.6, 0.6)
		col.shape = shape
		ladder.add_child(col)
		ladder.position = Vector3(x, h * 0.5 + 0.3, -6.2)
		add_child(ladder)


## A raised 6 x 6 m tank, water 2 m deep: climb the step, mantle the rim, swim, mantle out.
func _pool() -> void:
	var c := Vector3(-3, 0, 18)
	var rim := Color(0.6, 0.6, 0.62)
	_box(Vector3(7, 2.1, 0.5), c + Vector3(0, 1.05, -3.25), rim)
	_box(Vector3(7, 2.1, 0.5), c + Vector3(0, 1.05, 3.25), rim)
	_box(Vector3(0.5, 2.1, 6), c + Vector3(-3.25, 1.05, 0), rim)
	_box(Vector3(0.5, 2.1, 6), c + Vector3(3.25, 1.05, 0), rim)
	_box(Vector3(1.5, 0.9, 1.2), c + Vector3(0, 0.45, -4.1), rim)
	var water_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6, 6)
	water_mesh.mesh = pm
	water_mesh.material_override = _mat(Color(0.15, 0.3, 0.4))
	water_mesh.position = c + Vector3(0, 2.0, 0)
	add_child(water_mesh)
	var water := VolumeArea.new()
	water.kind = &"water"
	water.set_meta(&"surface_y", 2.0)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(6, 2.0, 6)
	col.shape = shape
	water.add_child(col)
	water.position = c + Vector3(0, 1.0, 0)
	add_child(water)
	_label("pool: step, mantle the rim, swim", c + Vector3(0, 2.8, -3.5))


## A small apartment: doors of every state, windows, a dresser and a dark back room with a switch.
func _room() -> void:
	var o := Vector3(-6, 0, -18)
	var wall := Color(0.62, 0.58, 0.5)
	var wood: StaticBody3D = _box(Vector3(12, 0.04, 8), o + Vector3(0, 0.02, 0), Color(0.45, 0.32, 0.2), &"wood")
	wood.name = "RoomFloor"
	_box(Vector3(12, 3, 0.2), o + Vector3(0, 1.5, -4), wall)
	_box(Vector3(0.2, 3, 1.5), o + Vector3(-6, 1.5, -3.25), wall) # left wall, window gap at z -2
	_box(Vector3(0.2, 3, 5.5), o + Vector3(-6, 1.5, 1.25), wall)
	_box(Vector3(0.2, 3, 8), o + Vector3(6, 1.5, 0), wall)
	_box(Vector3(12, 0.2, 8), o + Vector3(0, 3.1, 0), wall)
	_box(Vector3(0.2, 3, 1.5), o + Vector3(0, 1.5, -3.25), wall) # divider, jammed door at z -2
	_box(Vector3(0.2, 3, 1.5), o + Vector3(0, 1.5, -0.75), wall)
	_box(Vector3(0.2, 0.8, 1.0), o + Vector3(0, 2.6, -2), wall)
	# Front wall: doors at x -4.5, 0.5, 3.25 and a window at -1.75, each opening 1 m wide.
	for seg: Array in [[-5.5, 1.0], [-3.125, 1.75], [-0.625, 1.25], [1.875, 1.75], [4.875, 2.25]]:
		_box(Vector3(seg[1], 3, 0.2), o + Vector3(seg[0], 1.5, 4), wall)
	for x: float in [-4.5, 0.5, 3.25]:
		_box(Vector3(1.0, 0.8, 0.2), o + Vector3(x, 2.6, 4), wall)
	_door(o + Vector3(-4.5, 0, 4), 0.0, &"closed", &"hollow", &"", "hollow, closed (1 kick)")
	_door(o + Vector3(0.5, 0, 4), 0.0, &"ajar", &"solid", &"", "solid, ajar (3 kicks)")
	_door(o + Vector3(3.25, 0, 4), 0.0, &"locked", &"steel", &"key_gym_door", "steel, locked (key on the table)")
	_door(o + Vector3(0, 0, -2), 90.0, &"jammed", &"solid", &"", "jammed (kick it)")
	_window(o + Vector3(-1.75, 0, 4), 0.0, &"closed", Vector3.FORWARD)
	_window(o + Vector3(-6, 0, -2), 90.0, &"locked", Vector3.BACK)
	_dresser(o + Vector3(-4.5, 0, -3.3))
	# Dark room: one bulb on a switch.
	var bulb := OmniLight3D.new()
	bulb.light_color = Color(1.0, 0.85, 0.6)
	bulb.light_energy = 2.0
	bulb.omni_range = 6.0
	bulb.position = o + Vector3(3, 2.7, -2)
	add_child(bulb)
	var plate: StaticBody3D = _box(Vector3(0.03, 0.12, 0.08), o + Vector3(0.12, 1.3, -0.4), Color(0.9, 0.9, 0.85))
	var sw := LightSwitch.new()
	sw.lights = [bulb]
	sw.is_on = false
	plate.add_child(sw)
	_box(Vector3(1.2, 0.75, 0.7), o + Vector3(-2.5, 0.375, 1.5), Color(0.4, 0.3, 0.2)) # table


func _door(at: Vector3, rot_deg: float, state: StringName, material: StringName, key: StringName, caption: String) -> void:
	var hinge := Node3D.new()
	hinge.position = at + Basis(Vector3.UP, deg_to_rad(rot_deg)) * Vector3(-0.45, 0, 0)
	add_child(hinge)
	var slab := AnimatableBody3D.new()
	slab.position = Vector3(0.45, 1.05, 0)
	hinge.add_child(slab)
	var col: Color = {&"hollow": Color(0.6, 0.5, 0.35), &"solid": Color(0.4, 0.26, 0.15), &"steel": Color(0.35, 0.38, 0.42)}[material]
	_attach_box(slab, Vector3(0.9, 2.1, 0.05), col)
	var d := Door.new()
	d.open_angle_deg += rot_deg
	d.ajar_angle_deg += rot_deg
	d.closed_angle_deg = rot_deg
	d.state = state
	d.material = material
	d.key_id = key
	d.position = Vector3(0.78, 1.0, 0.06)
	hinge.add_child(d)
	_label(caption, at + Vector3(0, 2.5, 0.2))


func _window(at: Vector3, rot_deg: float, state: StringName, inside: Vector3) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation_degrees.y = rot_deg
	add_child(root)
	var sash := AnimatableBody3D.new()
	sash.position = Vector3(0, 1.35, 0)
	root.add_child(sash)
	var glass: MeshInstance3D = _attach_box(sash, Vector3(1.0, 0.7, 0.03), Color(0.6, 0.75, 0.8, 0.5))
	var wall := Color(0.62, 0.58, 0.5)
	for part: Array in [[1.0, 0.5], [1.3, 2.35]]: # wall below the sill and above the sash
		var b := StaticBody3D.new()
		b.position = Vector3(0, part[1], 0)
		root.add_child(b)
		_attach_box(b, Vector3(1.0, part[0], 0.2), wall)
	var w := SashWindow.new()
	w.state = state
	w.sash = sash
	w.glass = glass
	w.inside_dir = inside
	w.position = Vector3(0, 1.1, 0.12)
	root.add_child(w)


func _dresser(at: Vector3) -> void:
	_box(Vector3(1.0, 1.0, 0.5), at + Vector3(0, 0.5, -0.05), Color(0.35, 0.24, 0.15))
	for i: int in 3:
		var body := AnimatableBody3D.new()
		body.position = at + Vector3(0, 0.2 + i * 0.3, 0.22)
		add_child(body)
		_attach_box(body, Vector3(0.9, 0.25, 0.1), Color(0.45, 0.32, 0.2))
		var d := Drawer.new()
		d.position = Vector3(0, 0, 0.06)
		body.add_child(d)


func _items() -> void:
	var spots: Array = [
		[&"loot_tv_crt_27", Vector3(-3.5, 0.3, -16)], [&"supply_crate", Vector3(9.5, 0.25, 2)], [&"supply_soil_25", Vector3(9.5, 0.1, 0.5)],
		[&"loot_laptop", Vector3(-8.2, 0.8, -16.5)], [&"junk_bottle", Vector3(10.5, 0.2, 3)], [&"junk_bottle", Vector3(10.9, 0.2, 3)],
		[&"junk_brick", Vector3(10.5, 0.1, 1.5)], [&"junk_brick", Vector3(10.9, 0.1, 1.5)], [&"key_gym_door", Vector3(-8.3, 0.78, -16.4)],
		[&"cash_roll", Vector3(1, 0.1, 6)], [&"loot_wallet", Vector3(1.3, 0.1, 6)], [&"tool_flashlight", Vector3(1.6, 0.1, 6)],
		[&"food_canned_beans", Vector3(1.9, 0.1, 6)],
	]
	for s: Array in spots:
		Pickup.spawn(s[0], self, Transform3D(Basis(), s[1]))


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
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if c.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[c] = mat
	return mat


func _label(text: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.006
	l.position = pos
	add_child(l)
