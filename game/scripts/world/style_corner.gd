class_name StyleCorner
extends Node3D
## Phase 2 style test: graybox Mercer Flats corner built from primitives at runtime.
## N toggles night/day. Geometry numbers here are scene composition, not game tuning.

const SIDEWALK_TOP: float = 0.15
const FLOOR_H: float = 3.2
const GROUND_H: float = 3.5
const SKIN: Color = Color("c58c6a")
const BRICKS: Array[Color] = [Color("8a4b3a"), Color("b9a58a"), Color("6d5b57"), Color("a07555"), Color("7d4437")]
## [z_near, z_far, floors] per side; the cross street gap is z -12..-24.
const EAST: Array = [[6, -4, 2], [-4, -12, 3], [-24, -36, 2], [-36, -50, 3], [-50, -66, 2], [-66, -82, 3]]
const WEST: Array = [[6, -8, 2], [-8, -12, 3], [-24, -34, 4], [-34, -48, 3], [-48, -62, 2], [-62, -82, 4]]

@export var day: LightPreset
@export var night: LightPreset

var _rig: LightRig
var _is_night: bool = false
var _mats: Dictionary = {}
var _skin_mat: ShaderMaterial
## Night-only glow: some apartment windows and the shop front. By day they are dark glass,
## as in the reference (a lit shop at noon read as a white billboard).
var _night_lit: Array[MeshInstance3D] = []
var _window_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _shop_front: MeshInstance3D


func _ready() -> void:
	_window_rng.seed = 7 # same lit windows every run, so shots compare
	_rig = LightRig.new()
	_rig.preset = day
	add_child(_rig)
	_build_ground()
	for i in EAST.size():
		_building(1, EAST[i], BRICKS[i % BRICKS.size()], false)
	for i in WEST.size():
		_building(-1, WEST[i], BRICKS[(i + 2) % BRICKS.size()], i == 0)
	_box(Vector3(60, 14, 10), Vector3(0, 7, -87), Color("6d5b57"))  # caps the vista
	_box(Vector3(10, 12, 12), Vector3(-45, 6, -18), Color("7d4437"))  # closes the cross street
	_box(Vector3(10, 12, 12), Vector3(45, 6, -18), Color("a07555"))
	for z in range(6, -90, -16):
		for x in [-7.6, 7.6]:
			_streetlight(Vector3(x, SIDEWALK_TOP, z))
	_rig.add_shop_light(Vector3(-8.0, 2.4, -1.0))
	_props()
	for p in [Vector3(-2.0, 0, 2), Vector3(1.2, 0, -4), Vector3(-7.2, SIDEWALK_TOP, -2)]:
		_person(p)
	_rig.apply(day)
	($Camera3D as Camera3D).look_at(Vector3(-1.0, 2.6, -30.0))  # same framing as the reference street shot


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_N:
		set_night(not _is_night)


func set_night(on: bool) -> void:
	_is_night = on
	_rig.apply(night if on else day)
	var lit: StandardMaterial3D = _lit_mat()
	for m: MeshInstance3D in _night_lit:
		m.material_overlay = lit if on else null
	_shop_front.material_override = _mat(Color("8a5e3a")) if on else _mat(Color("3a4048"))  # lit by the shop light, not self-lit


func _mat(c: Color) -> StandardMaterial3D:
	if not _mats.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 1.0
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		_mats[c] = m
	return _mats[c]


func _box(size: Vector3, pos: Vector3, c: Color, parent: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(c)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_ground() -> void:
	_box(Vector3(120, 0.2, 130), Vector3(0, -0.1, -38), Color("3a3b40"))  # road top at y=0
	_box(Vector3(0.15, 0.02, 120), Vector3(0, 0.01, -38), Color("c9b04a"))  # centre line
	for z in range(4, -84, -6):
		if z > -10 or z < -26:
			_box(Vector3(0.12, 0.02, 2.5), Vector3(0, 0.012, z), Color("d8d4c8"))
	for side in [-1, 1]:
		for seg in [[12, -12], [-24, -90]]:
			var len: float = seg[0] - seg[1]
			_box(Vector3(3.0, SIDEWALK_TOP, len), Vector3(side * 7.5, SIDEWALK_TOP / 2, (seg[0] + seg[1]) / 2.0), Color("8d8b86"))
			_box(Vector3(0.25, SIDEWALK_TOP + 0.02, len), Vector3(side * 6.1, SIDEWALK_TOP / 2, (seg[0] + seg[1]) / 2.0), Color("a6a39c"))  # curb face


func _building(side: int, seg: Array, c: Color, storefront: bool) -> void:
	var z0: float = seg[0]
	var z1: float = seg[1]
	var floors: int = seg[2]
	var h: float = GROUND_H + FLOOR_H * (floors - 1)
	var depth: float = 12.0
	var zc: float = (z0 + z1) / 2.0
	var w: float = z0 - z1
	var root := Node3D.new()
	add_child(root)
	_box(Vector3(depth, h, w - 0.1), Vector3(side * (9.0 + depth / 2), h / 2, zc), c, root)
	_box(Vector3(0.5, 0.4, w - 0.1), Vector3(side * 8.8, h + 0.1, zc), c.darkened(0.25), root)  # cornice
	var facade_x: float = side * 9.0
	var n: int = int(w / 3.2)
	for f in floors:
		if f == 0 and storefront:
			continue
		var y: float = SIDEWALK_TOP + 1.9 if f == 0 else GROUND_H + FLOOR_H * (f - 1) + 1.7
		for k in n:
			var z: float = z0 - (k + 0.5) * w / n
			var pane: MeshInstance3D = _box(Vector3(0.12, 1.6, 1.1), Vector3(facade_x - side * 0.04, y, z), Color("1c2228"), root)
			if _window_rng.randf() < 0.3:
				_night_lit.append(pane)
			_box(Vector3(0.35, 0.12, 1.4), Vector3(facade_x - side * 0.15, y - 0.9, z), c.lightened(0.2), root)  # sill: edge for the ink
	if storefront:
		_shop_front = _box(Vector3(0.1, 2.4, w - 1.5), Vector3(facade_x - side * 0.03, SIDEWALK_TOP + 1.5, zc), Color("3a4048"), root)
		_box(Vector3(1.4, 0.25, w - 0.5), Vector3(facade_x - side * 0.7, SIDEWALK_TOP + 3.0, zc), Color("5a2a2a"), root)  # awning


var _lit_cache: StandardMaterial3D


func _lit_mat() -> StandardMaterial3D:
	if _lit_cache:
		return _lit_cache
	var m := StandardMaterial3D.new()
	_lit_cache = m
	m.albedo_color = Color("f2c672")  # amber, as the concept night windows
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	return m


func _streetlight(base: Vector3) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.07
	cyl.bottom_radius = 0.09
	cyl.height = 5.6
	var pole := MeshInstance3D.new()
	pole.mesh = cyl
	pole.material_override = _mat(Color("3c4046"))
	pole.position = base + Vector3(0, 2.8, 0)
	add_child(pole)
	_box(Vector3(0.9, 0.12, 0.25), base + Vector3(-signf(base.x) * 0.35, 5.55, 0), Color("3c4046"))  # cobra head over the road
	var lamp := _rig.add_streetlight(Vector3(base.x - signf(base.x) * 0.7, 0, base.z))
	lamp.name = "Streetlight"


func _props() -> void:
	_box(Vector3(1.2, 1.3, 2.2), Vector3(8.0, SIDEWALK_TOP + 0.65, -1.0), Color("2f4a38"))  # dumpster
	_box(Vector3(1.3, 0.1, 2.3), Vector3(8.0, SIDEWALK_TOP + 1.35, -1.0), Color("20352a"))
	var h := CylinderMesh.new()
	h.top_radius = 0.1
	h.bottom_radius = 0.13
	h.height = 0.75
	var hydrant := MeshInstance3D.new()
	hydrant.mesh = h
	hydrant.material_override = _mat(Color("a8302a"))
	hydrant.position = Vector3(-6.6, SIDEWALK_TOP + 0.375, -9.0)
	add_child(hydrant)
	var cars: Array = [[4.6, -6.0, Color("2f3f5a")], [-4.6, -28.0, Color("8a8a7a")], [4.6, -30.0, Color("6a2a2a")], [-4.6, -40.0, Color("2a2a2e")]]
	for c in cars:
		_box(Vector3(1.8, 0.8, 4.3), Vector3(c[0], 0.6, c[1]), c[2])
		_box(Vector3(1.6, 0.6, 2.2), Vector3(c[0], 1.25, c[1] + 0.1), (c[2] as Color).darkened(0.3))


func _person(pos: Vector3) -> void:
	if _skin_mat == null:
		_skin_mat = ShaderMaterial.new()
		_skin_mat.shader = load("res://shaders/skin.gdshader")
		var img := Image.create(2, 2, false, Image.FORMAT_RGB8)
		img.fill(SKIN)
		_skin_mat.set_shader_parameter("albedo_tex", ImageTexture.create_from_image(img))
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.24
	cap.height = 1.45
	body.mesh = cap
	body.material_override = _mat(Color("4a4f66"))
	body.position = pos + Vector3(0, 0.76, 0)
	add_child(body)
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.11
	sph.height = 0.22
	head.mesh = sph
	head.material_override = _skin_mat
	head.position = pos + Vector3(0, 1.6, 0)
	add_child(head)
	for sx in [-1, 1]:
		var hand := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radius = 0.055
		hs.height = 0.11
		hand.mesh = hs
		hand.material_override = _skin_mat
		hand.position = pos + Vector3(sx * 0.3, 0.8, 0.05)
		add_child(hand)
