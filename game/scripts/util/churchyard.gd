class_name Churchyard
extends RefCounted
## St. Brendan's churchyard (developer 2026-12-13: "make the surrounding dirt look like a beautiful
## graveyard that fits the scene"). Built by StBrendans when its spec has yard: true; the developer
## approved it ("All fixes plus the churchyard"). In the church's local space (StBrendans: front +z, origin the lot centre): the
## church lot and the empty yard lot behind it (L10372) become one walled yard. Mown grass, gravel
## paths from the forecourt down both sides to a cross of paths at the back with a stone calvary,
## headstones of six kinds in rows facing the paths (seeded, each leans a little, a few kerbed
## plots), one fresh grave with flowers (funerals are still held, 04_alife), a family vault, yews.
## The front wall is low rubble with iron railings either side of an open granite forecourt.

const ATLAS: String = "res://assets/textures/churchyard_atlas.png"
const C: Dictionary = {"grass": 0, "grass_worn": 1, "gravel": 2, "granite": 3, "marble": 4, "slate": 5,
	"mossy": 7, "yew_dark": 8, "yew": 9, "bark": 10, "flowers": 11, "iron": 12, "soil": 13, "coping": 14, "rubble": 15}
const UP := Vector3.UP
const STONES_RANGE_M: float = 150.0
## The yard in local x, z: the church lot (21.8 x 20.3) and the lot behind it.
const X0: float = -10.9
const X1: float = 10.9
const Z_FRONT: float = 10.0
const Z_BACK: float = -30.5
const FORECOURT_X: float = 7.0
const SIDE_PATH: Vector2 = Vector2(6.0, 7.4)   # |x| of the side paths' edges
const BACK_PATH_Z: float = -11.6
const CROSS_Z: float = -20.8

static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat:
		return _mat
	_mat = StBrendans.material().duplicate() as ShaderMaterial
	_mat.set_shader_parameter("atlas", load(ATLAS))
	return _mat


static func build(spec: Dictionary = {}) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1903))
	var root := Node3D.new()
	root.name = "churchyard"
	var body := StaticBody3D.new()
	body.name = "StaticBody3D"
	root.add_child(body)
	var g := MassMesh.new()
	_ground(g)
	_walls(g, body)
	var s := MassMesh.new()
	_graves(s, body, rng)
	_calvary(s, body)
	_vault(s, body, Vector3(7.2, 0, -27.0))
	for p: Vector3 in [Vector3(-8.7, 0, 8.4), Vector3(8.7, 0, 8.4), Vector3(-9.0, 0, -28.8), Vector3(-5.0, 0, -28.8),
			Vector3(-1.6, 0, -28.8), Vector3(3.2, 0, -28.8)]:
		_yew(s, p, rng)
	LandmarkKit.weather(s, 0, 0.0, 0.6)
	for pair: Array in [["yard", g, 0.0], ["yard_stones", s, STONES_RANGE_M]]:
		var mi := MeshInstance3D.new()
		mi.name = pair[0]
		mi.mesh = (pair[1] as MassMesh).commit(material())
		if pair[2] > 0.0:
			mi.visibility_range_end = pair[2]
		root.add_child(mi)
	return root


static func _flat(m: MassMesh, x0: float, x1: float, z0: float, z1: float, y: float, cell: int, shade: float = 1.0) -> void:
	m.rect(Vector3(0, y, 0), Vector3.RIGHT, Vector3.FORWARD, UP, x0, x1, -z1, -z0, cell, shade)


static func _ground(m: MassMesh) -> void:
	_flat(m, X0, X1, Z_BACK, Z_FRONT, 0.05, C.grass)
	_flat(m, -FORECOURT_X, FORECOURT_X, StBrendans.TZ1, Z_FRONT + 0.15, 0.09, C.coping, 0.92)   # granite forecourt
	for s: float in [-1.0, 1.0]:
		var a: float = s * SIDE_PATH.x
		var b: float = s * SIDE_PATH.y
		_flat(m, minf(a, b), maxf(a, b), BACK_PATH_Z - 0.7, StBrendans.TZ1, 0.08, C.gravel)
		_flat(m, minf(a, b) - 0.3, maxf(a, b) + 0.3, BACK_PATH_Z - 0.7, StBrendans.TZ1, 0.07, C.grass_worn)
	_flat(m, -SIDE_PATH.y, SIDE_PATH.y, BACK_PATH_Z - 0.7, BACK_PATH_Z + 0.7, 0.08, C.gravel)
	_flat(m, -0.7, 0.7, Z_BACK + 0.6, BACK_PATH_Z, 0.08, C.gravel)
	_flat(m, X0 + 0.6, X1 - 0.6, CROSS_Z - 0.7, CROSS_Z + 0.7, 0.08, C.gravel)
	_flat(m, StBrendans.NAVE_X, SIDE_PATH.x, -5.95, -4.7, 0.08, C.gravel)   # to the basement door


## Rubble walls round the yard: low with iron railings along the street, head-high elsewhere,
## ashlar coping, gate piers at the forecourt.
static func _walls(m: MassMesh, body: StaticBody3D) -> void:
	var t: float = 0.4
	for s: float in [-1.0, 1.0]:   # the street front either side of the forecourt
		var a: float = s * FORECOURT_X
		var b: float = s * X1
		_wall(m, body, Vector3(minf(a, b), 0, Z_FRONT - t * 0.5), Vector3(maxf(a, b), 0.55, Z_FRONT + t * 0.5))
		_railing(m, Vector3(a, 0.63, Z_FRONT), Vector3(b, 0.63, Z_FRONT))
		_pier(m, body, Vector3(a, 0, Z_FRONT))
		_pier(m, body, Vector3(b, 0, Z_FRONT))
		var x: float = s * (X1 - t * 0.5)   # the sides: railed for the first stretch, then walled
		_wall(m, body, Vector3(x - t * 0.5, 0, StBrendans.TZ1 - 6.0), Vector3(x + t * 0.5, 0.55, Z_FRONT - t * 0.5))
		_railing(m, Vector3(x, 0.63, Z_FRONT - 0.3), Vector3(x, 0.63, StBrendans.TZ1 - 6.0))
		_pier(m, body, Vector3(x, 0, StBrendans.TZ1 - 6.0))
		_wall(m, body, Vector3(x - t * 0.5, 0, Z_BACK), Vector3(x + t * 0.5, 1.7, StBrendans.TZ1 - 6.0))
	_wall(m, body, Vector3(X0, 0, Z_BACK), Vector3(X1, 1.7, Z_BACK + t))


static func _wall(m: MassMesh, body: StaticBody3D, lo: Vector3, hi: Vector3) -> void:
	m.box(lo, hi, C.rubble, ["-y"], 1.0)
	m.box(Vector3(lo.x - 0.05, hi.y, lo.z - 0.05), Vector3(hi.x + 0.05, hi.y + 0.08, hi.z + 0.05), C.coping, [], 0.95)
	HouseMass._box(body, hi - lo + Vector3(0, 0.08, 0), (lo + hi) * 0.5 + Vector3(0, 0.04, 0))


static func _pier(m: MassMesh, body: StaticBody3D, at: Vector3) -> void:
	m.box(at + Vector3(-0.3, 0, -0.3), at + Vector3(0.3, 1.5, 0.3), C.coping, ["-y"], 1.0)
	m.box(at + Vector3(-0.36, 1.5, -0.36), at + Vector3(0.36, 1.6, 0.36), C.coping, [], 0.9)
	m.tube([at + UP * 1.6, at + UP * 1.75, at + UP * 1.92], [0.12, 0.17, 0.0], C.coping, false, 1.0, 6)
	HouseMass._box(body, Vector3(0.6, 1.6, 0.6), at + UP * 0.8)


## Iron railings on the wall: two flat rails, square bars every 0.14 m with spear tips.
static func _railing(m: MassMesh, a: Vector3, b: Vector3) -> void:
	var d: Vector3 = b - a
	var n: int = maxi(int(d.length() / 0.14), 1)
	for i in n + 1:
		var p: Vector3 = a + d * (float(i) / n)
		m.tube([p, p + UP * 0.92, p + UP * 1.02], [0.012, 0.012, 0.0], C.iron, false, 1.0, 4)
	for y: float in [0.08, 0.82]:
		LandmarkKit.member(m, a + UP * y, b + UP * y, 0.035, C.iron)


## Rows of graves facing the paths: the side strips between path and wall, and the four beds
## round the cross of paths at the back. One fresh grave near the front on the right.
static func _graves(m: MassMesh, body: StaticBody3D, rng: RandomNumberGenerator) -> void:
	var fresh_done: bool = false
	for s: float in [-1.0, 1.0]:   # side strips: stones by the wall, plots toward the path
		var z: float = StBrendans.TZ1 - 2.4
		while z > BACK_PATH_Z + 1.6:
			var at := Vector3(s * 10.0, 0, z)
			if not fresh_done and s > 0.0 and z < 0.0:
				_fresh(m, at, Vector3(-s, 0, 0))
				fresh_done = true
			else:
				_grave(m, body, at, Vector3(-s, 0, 0), rng)
			z -= rng.randf_range(1.35, 1.7)
	var upper: float = BACK_PATH_Z - 0.9
	var lower: float = CROSS_Z - 0.9
	for b: Array in [[-10.3, upper, 2], [0.9, upper, 2], [-10.3, lower, 1], [0.9, lower, 1]]:
		# each bed: a row along the path above it, and (between two paths) one along the path below
		var x0: float = b[0]
		var top: float = b[1]
		for row in int(b[2]):
			var face: Vector3 = Vector3.BACK if row == 0 else Vector3.FORWARD
			var z: float = top - 2.3 if row == 0 else CROSS_Z + 0.9 + 2.3
			var x: float = x0 + 0.6
			while x < x0 + 9.4 - 0.5:
				if not (b[1] == lower and x0 > 0.0 and x > 4.6):   # the vault's corner
					_grave(m, body, Vector3(x, 0, z), face, rng)
				x += rng.randf_range(1.05, 1.45)


## One grave: its stone at `at`, the inscription toward `face`, the plot in front of it.
static func _grave(m: MassMesh, body: StaticBody3D, at: Vector3, face: Vector3, rng: RandomNumberGenerator) -> void:
	var kind: int = rng.randi_range(0, 9)
	var cell: int = [C.granite, C.granite, C.marble, C.slate, C.mossy, C.mossy][rng.randi_range(0, 5)]
	var start: int = m.verts.size()
	var rt: Vector3 = face.cross(UP)   # the viewer's right as they read it
	var f: Dictionary = ChurchKit.face(at, rt, face)
	var w: float = rng.randf_range(0.5, 0.72)
	var h: float = rng.randf_range(0.7, 1.05)
	m.box(at - rt * (w * 0.5 + 0.06) - face * 0.12, at + rt * (w * 0.5 + 0.06) + face * 0.12 + UP * 0.14, cell, ["-y"], 0.9)
	if kind <= 2:   # round top
		var top: Array = ChurchKit.circle(Vector2(0, 0.14 + h - w * 0.5), w * 0.5, 12).slice(9, 13) + ChurchKit.circle(Vector2(0, 0.14 + h - w * 0.5), w * 0.5, 12).slice(1, 4)
		_slab(m, f, [Vector2(-w * 0.5, 0.14)] + top + [Vector2(w * 0.5, 0.14)], 0.09, cell)
	elif kind <= 4:   # gothic pointed
		var o: Array = ChurchKit.arch_outline(0.0, w, 0.14, 0.14 + h - w * 0.866, 3)
		_slab(m, f, o, 0.09, cell)
	elif kind == 5:   # shouldered
		_slab(m, f, [Vector2(-w * 0.5, 0.14), Vector2(w * 0.5, 0.14), Vector2(w * 0.5, 0.14 + h - 0.12),
			Vector2(w * 0.3, 0.14 + h - 0.12), Vector2(w * 0.3, 0.14 + h), Vector2(-w * 0.3, 0.14 + h),
			Vector2(-w * 0.3, 0.14 + h - 0.12), Vector2(-w * 0.5, 0.14 + h - 0.12)], 0.09, cell)
	elif kind == 6:   # a cross on a stepped base
		m.box(at - rt * 0.22 - face * 0.12 + UP * 0.14, at + rt * 0.22 + face * 0.12 + UP * 0.32, cell, ["-y"], 0.95)
		m.box(at - rt * 0.06 - face * 0.06 + UP * 0.32, at + rt * 0.06 + face * 0.06 + UP * (0.32 + h + 0.2), cell, ["-y"], 1.0)
		m.box(at - rt * 0.3 - face * 0.06 + UP * (0.32 + h * 0.75), at + rt * 0.3 + face * 0.06 + UP * (0.44 + h * 0.75), cell, [], 1.0)
	elif kind == 7:   # an obelisk for a family that had money once
		m.box(at - rt * 0.32 - face * 0.32 + UP * 0.14, at + rt * 0.32 + face * 0.32 + UP * 0.7, cell, ["-y"], 0.95)
		m.tube([at + UP * 0.7, at + UP * (1.6 + h), at + UP * (1.8 + h)], [0.26, 0.14, 0.0], cell, false, 1.0, 4)
	elif kind == 8:   # a ledger over the grave
		var c: Vector3 = at + face * 1.05
		m.box(c - rt * 0.45 - face * 0.95, c + rt * 0.45 + face * 0.95 + UP * 0.28, cell, ["-y"], 1.0)
	else:   # a kerbed plot with marble chips and a small stone
		var c: Vector3 = at + face * 1.05
		for side: float in [-1.0, 1.0]:
			m.box(c + rt * side * 0.45 - rt * 0.06 - face * 0.95, c + rt * side * 0.45 + rt * 0.06 + face * 0.95 + UP * 0.18, cell, ["-y"], 0.95)
		m.box(c - rt * 0.45 + face * 0.89, c + rt * 0.45 + face * 0.95 + UP * 0.18, cell, ["-y"], 0.95)
		m.box(c - rt * 0.39 - face * 0.95, c + rt * 0.39 + face * 0.89 + UP * 0.12, C.gravel, ["-y"], 1.1)
		_slab(m, f, ChurchKit.arch_outline(0.0, 0.4, 0.14, 0.4, 3), 0.07, cell)
	var lean := Basis(rt, rng.randf_range(-0.06, 0.05)) * Basis(face, rng.randf_range(-0.03, 0.03))
	for i in range(start, m.verts.size()):   # old stones settle: a few degrees off true
		m.verts[i] = at + lean * (m.verts[i] - at)
		m.normals[i] = lean * m.normals[i]
	if kind != 8 and kind != 9:
		HouseMass._box(body, (rt * (w + 0.12) + face * 0.24).abs() + UP * (h + 0.3), at + UP * (h + 0.3) * 0.5)


## A slab standing on the face's plane: outline front and back, its edges round it.
static func _slab(m: MassMesh, f: Dictionary, outline: Array, t: float, cell: int) -> void:
	var back: Dictionary = ChurchKit.face((f.o as Vector3) - (f.n as Vector3) * t, -(f.r as Vector3), -(f.n as Vector3))
	ChurchKit.poly(m, f, outline, [], 0.0, cell, 1.0)
	ChurchKit.poly(m, back, outline.map(func(q: Vector2) -> Vector2: return Vector2(-q.x, q.y)), [], 0.0, cell, 0.85)
	var ring: Array = outline + [outline[0]]
	ChurchKit.soffit(m, f, ring, Vector2(0, 0.5), 0.0, -t, cell, 0.9)


static func _fresh(m: MassMesh, at: Vector3, face: Vector3) -> void:
	var rt: Vector3 = face.cross(UP)
	var c: Vector3 = at + face * 1.05
	m.box(c - rt * 0.45 - face * 0.95, c + rt * 0.45 + face * 0.95 + UP * 0.22, C.soil, ["-y"], 1.0)
	m.box(c - rt * 0.4 - face * 0.5 + UP * 0.22, c + rt * 0.4 + face * 0.2 + UP * 0.32, C.flowers, ["-y"], 1.1)
	m.box(at - rt * 0.04 - face * 0.02, at + rt * 0.04 + face * 0.02 + UP * 0.9, C.bark, ["-y"], 0.8)   # the wooden marker
	m.box(at - rt * 0.22 - face * 0.02 + UP * 0.62, at + rt * 0.22 + face * 0.02 + UP * 0.7, C.bark, [], 0.8)


## The calvary at the cross of paths: a stone cross on three steps, the yard's centrepiece.
static func _calvary(m: MassMesh, body: StaticBody3D) -> void:
	var at := Vector3(0, 0, CROSS_Z)
	for i in 3:
		var r: float = 1.4 - i * 0.4
		m.box(at + Vector3(-r, i * 0.2, -r), at + Vector3(r, (i + 1) * 0.2, r), C.coping, ["-y"], 1.0 - i * 0.04)
	m.box(at + Vector3(-0.14, 0.6, -0.14), at + Vector3(0.14, 4.2, 0.14), C.granite, ["-y"], 1.0)
	m.box(at + Vector3(-0.85, 3.1, -0.14), at + Vector3(0.85, 3.38, 0.14), C.granite, [], 1.0)
	HouseMass._box(body, Vector3(2.8, 0.6, 2.8), at + UP * 0.3)


## A small family vault: rubble walls, ashlar dressings, a pitched slate roof, an iron door.
static func _vault(m: MassMesh, body: StaticBody3D, at: Vector3) -> void:
	var hw: float = 1.3
	var d: float = 1.6
	m.box(at + Vector3(-hw, 0, -d), at + Vector3(hw, 2.4, d), C.mossy, ["-y"], 0.95)
	for z: float in [-d, d]:
		ChurchKit.poly(m, ChurchKit.face(at + Vector3(0, 0, z), Vector3.RIGHT * signf(z), Vector3.BACK * signf(z)),
			[Vector2(-hw, 2.4), Vector2(hw, 2.4), Vector2(0, 3.5)], [], 0.0, C.mossy)
	for s: float in [-1.0, 1.0]:
		var n: Vector3 = Vector3(s * 1.1, hw, 0).normalized()
		m.quad(at + Vector3(s * (hw + 0.15), 2.3, -d - 0.15), at + Vector3(s * (hw + 0.15), 2.3, d + 0.15),
			at + Vector3(0, 3.55, d + 0.15), at + Vector3(0, 3.55, -d - 0.15), n, C.slate, 1.0)
	var f := ChurchKit.face(at + Vector3(-hw, 0, 0), Vector3.BACK, Vector3.LEFT)   # the door faces the path
	m.slab(f.o, f.r, UP, f.n, -0.5, 0.5, 0.0, 1.9, 0.0, 0.04, C.iron, 0.8)
	ChurchKit.strip(m, f, ChurchKit.arc(0.0, 1.0, 1.9, 0.18, 3), 0.18, 0.0, 0.08, C.coping)
	HouseMass._box(body, Vector3(hw * 2, 2.4, d * 2), at + UP * 1.2)


## An Irish yew: a dark column of foliage on a short trunk, a little different each time.
static func _yew(m: MassMesh, at: Vector3, rng: RandomNumberGenerator) -> void:
	var h: float = rng.randf_range(3.6, 5.2)
	var r: float = rng.randf_range(0.9, 1.25)
	m.tube([at, at + UP * 0.7], [0.18, 0.16], C.bark, false, 1.0, 6)
	m.tube([at + UP * 0.5, at + UP * 0.9, at + UP * h * 0.45, at + UP * h * 0.8, at + UP * h],
		[r * 0.7, r, r * 1.05, r * 0.75, 0.0], C.yew, false, 1.0, 8)
