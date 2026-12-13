class_name StBrendans
extends RefCounted
## St. Brendan's, Mercer Flats (01_world: closed for mass, its basement still used; 04_alife:
## funerals held there). Gothic Revival in rubble stone after the developer's two references
## (2026-12-13): a square tower in five stages (pointed portal with a statue, a two-light stained
## window, a stopped blue clock on every face, a louvred belfry, a crenellated parapet with corner
## pinnacles), a three-bay nave with a slate roof and a rose window in its east gable, and a short
## chancel. Cared for but shut: two nave windows boarded, the clock stopped at 3:47, lanterns and
## floods lit at night for the funerals. Local space: front +z, origin the lot centre, y up.
## Three meshes for the hero landmark budget (bible 10): near (to LOD_NEAR_M), mid, far silhouette.

const ATLAS: String = "res://assets/textures/church_atlas.png"
const SIGN: String = "res://assets/textures/church_sign.png"
## church_atlas.png cells (tools/texture_bake/author_church.py NAMES)
const C: Dictionary = {"plywood": 0, "statue": 1, "rubble": 2, "rubble_sooty": 3, "ashlar": 4, "slate": 5,
	"glass": 6, "quarry_glass": 7, "oak": 8, "lead": 9, "steps": 10, "stained_glass": 11, "iron": 12,
	"louvre": 13, "clock_blue": 14, "gilt": 15}
const UP := Vector3.UP
const TW: float = 3.0            # tower half width
const TZ0: float = 2.5           # tower back face
const TZ1: float = 8.5           # tower front face
const TOWER_TOP: float = 27.4    # top of the walls, under the corbel table
const NAVE_X: float = 5.0
const NAVE_Z0: float = -6.9
const NAVE_EAVES: float = 8.0
const CH_X: float = 3.4
const CH_Z0: float = -9.75
const CH_EAVES: float = 5.0
const SLOPE: float = 1.4281      # tan 55 degrees: the slate roofs
const THRESHOLD: float = 0.85    # five 0.17 m risers
const STOPPED: Vector2i = Vector2i(3, 47)
const HEIGHT_M: float = 35.0
## statue, rubble, sooty rubble, ashlar, slate, lead, steps, iron: what weathers (house_mass.gdshaderinc)
const WEATHER_CELLS: int = (1 << 1) | (1 << 2) | (1 << 3) | (1 << 4) | (1 << 5) | (1 << 9) | (1 << 10) | (1 << 12)
const LOD_NEAR_M: float = 120.0
const LOD_MID_M: float = 300.0

static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat:
		return _mat
	_mat = LandmarkKit.material().duplicate() as ShaderMaterial
	_mat.set_shader_parameter("atlas", load(ATLAS))
	_mat.set_shader_parameter("brick_cells", false)
	# 1847 and 150 years of harbour coal smoke: streaks, damp foot, moss on the stone and slate
	_mat.set_shader_parameter("stone_weather", true)
	_mat.set_shader_parameter("weather_cells", WEATHER_CELLS)
	return _mat


## spec: yard (true adds the walled churchyard, Churchyard, round it and over the lot behind).
static func build(spec: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	root.name = "st_brendans"
	var lamps: Array = []
	var lamp_n: Array = []
	for lod in 2:
		var m := MassMesh.new()
		var ls: Array = lamps if lod == 0 else []   # one set of lamp lenses, from the near pass
		var ln: Array = lamp_n if lod == 0 else []
		_tower(m, lod)
		_nave(m, lod, ls, ln)
		_chancel(m, lod)
		_front(m, lod, ls, ln)
		LandmarkKit.weather(m, 0, 0.0, 2.5, 12.0, 70.0)   # soot thickens up the tower
		_add(root, ["church", "church_mid"][lod], m, 0.0 if lod == 0 else LOD_NEAR_M, LOD_NEAR_M if lod == 0 else LOD_MID_M)
	var far := MassMesh.new()
	StBrendansParts.silhouette(far)
	_add(root, "church_far", far, LOD_MID_M, 0.0)
	LandmarkKit.lamps(root, lamps, lamp_n, 0.26, LandmarkKit.SODIUM, "lanterns")
	StBrendansParts.floods(root)
	StBrendansParts.sign_board(root)
	StBrendansParts.plaques(root)
	StBrendansParts.colliders(root)
	if spec.get("yard", false):
		root.add_child(Churchyard.build(spec))
	root.set_meta("height_m", HEIGHT_M)
	root.set_meta("clock", "%d:%02d" % [STOPPED.x, STOPPED.y])
	return root


static func _add(root: Node3D, name: String, m: MassMesh, begin: float, end: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = m.commit(material())
	mi.visibility_range_begin = begin
	mi.visibility_range_end = end
	root.add_child(mi)


## The tower's four faces as {o, r, n}: front, +x, back, -x; o at the middle of each face's foot.
static func tower_faces() -> Array:
	var zm: float = (TZ0 + TZ1) * 0.5
	return [ChurchKit.face(Vector3(0, 0, TZ1), Vector3.RIGHT, Vector3.BACK),
		ChurchKit.face(Vector3(TW, 0, zm), Vector3.FORWARD, Vector3.RIGHT),
		ChurchKit.face(Vector3(0, 0, TZ0), Vector3.LEFT, Vector3.FORWARD),
		ChurchKit.face(Vector3(-TW, 0, zm), Vector3.BACK, Vector3.LEFT)]


static func _tower(m: MassMesh, lod: int) -> void:
	var faces: Array = tower_faces()
	for i in 4:
		var f: Dictionary = faces[i]
		var ops: Array = []
		if i == 0:
			ops.append({"cu": 0.0, "span": 2.4, "v0": 9.2, "vs": 11.9, "kind": "stained"})
		elif i != 2:
			ops.append({"cu": 0.0, "span": 0.6, "v0": 3.4, "vs": 5.4, "kind": "quarry"})
			ops.append({"cu": 0.0, "span": 0.9, "v0": 10.2, "vs": 12.6, "kind": "quarry"})
		for s: float in [-0.65, 0.65]:
			ops.append({"cu": s, "span": 0.9, "v0": 21.2, "vs": 24.3, "kind": "louvre"})
		var holes: Array = []
		for op: Dictionary in ops:
			holes.append(ChurchKit.hole(op.cu, op.span, op.v0, op.vs))
		if i == 0:
			holes.append(_portal_hole())
		var foot: float = NAVE_EAVES if i == 2 else 0.0
		m.wall(f.o, f.r, UP, f.n, -TW, TW, foot, 15.0, C.rubble, holes, 1.0, TOWER_TOP)
		m.wall(f.o, f.r, UP, f.n, -TW, TW, 15.0, TOWER_TOP, C.rubble_sooty, holes, 1.0, TOWER_TOP)
		for op: Dictionary in ops:
			opening(m, f, op, C.rubble if op.v0 < 15.0 else C.rubble_sooty, lod)
		# the belfry pair under one hood mould
		ChurchKit.strip(m, f, ChurchKit.arc(0.0, 2.2, 24.3, 0.3, 5), 0.14, 0.0, 0.13, C.ashlar, 0.95)
		ChurchKit.clock(m, f, Vector2(0.0, 17.6), 1.05, STOPPED.x, STOPPED.y, C.clock_blue, C.ashlar, C.gilt, lod == 0)
		if i == 0:
			_portal(m, f, lod)
	var front: Dictionary = faces[0]   # buttresses clasp the front corners, on the front and each side
	for s: float in [-1.0, 1.0]:
		ChurchKit.buttress(m, front, s * (TW - 0.45), 0.9, [[3.0, 1.0], [8.2, 0.7], [15.0, 0.45]], C.ashlar)
	for i: int in [1, 3]:
		ChurchKit.buttress(m, faces[i], (TW - 0.45) * (-1.0 if i == 1 else 1.0), 0.9, [[3.0, 0.8], [8.2, 0.55], [15.0, 0.35]], C.ashlar)
	# string courses between the stages, a corbel table under the parapet
	for y: float in [8.2, 15.0, 20.2]:
		m.box(Vector3(-TW - 0.12, y, TZ0 - 0.12), Vector3(TW + 0.12, y + 0.22, TZ1 + 0.12), C.ashlar, ["+y"], 0.95)
	m.box(Vector3(-TW - 0.25, TOWER_TOP, TZ0 - 0.25), Vector3(TW + 0.25, TOWER_TOP + 0.3, TZ1 + 0.25), C.ashlar, [], 0.95)
	if lod == 0:
		for f: Dictionary in faces:
			var u: float = -2.2
			while u < 2.3:
				m.slab(f.o, f.r, UP, f.n, u - 0.1, u + 0.1, TOWER_TOP - 0.28, TOWER_TOP, 0.0, 0.2, C.ashlar, 0.85)
				u += 0.55
	_parapet(m)
	# corner piers from the buttress tops to the parapet, carrying the pinnacles
	for sx: float in [-1.0, 1.0]:
		for z: float in [TZ1, TZ0]:
			var y0: float = 15.0 if z == TZ1 else 11.8
			m.box(Vector3(sx * TW - 0.5, y0, z - 0.5), Vector3(sx * TW + 0.5, TOWER_TOP + 1.2, z + 0.5), C.ashlar, ["-y"], 1.0)
			ChurchKit.pinnacle(m, Vector3(sx * TW, TOWER_TOP + 1.2, z), 0.8, 31.2, HEIGHT_M, C.ashlar)


static func _parapet(m: MassMesh) -> void:
	var y0: float = TOWER_TOP + 0.3
	var y1: float = y0 + 0.75
	var o: float = TW + 0.2
	var t: float = 0.35
	m.box(Vector3(-o, y0, TZ1 + 0.2 - t), Vector3(o, y1, TZ1 + 0.2), C.ashlar, ["-y"], 1.0)
	m.box(Vector3(-o, y0, TZ0 - 0.2), Vector3(o, y1, TZ0 - 0.2 + t), C.ashlar, ["-y"], 1.0)
	m.box(Vector3(-o, y0, TZ0 - 0.2), Vector3(-o + t, y1, TZ1 + 0.2), C.ashlar, ["-y"], 1.0)
	m.box(Vector3(o - t, y0, TZ0 - 0.2), Vector3(o, y1, TZ1 + 0.2), C.ashlar, ["-y"], 1.0)
	m.box(Vector3(-o + t, y0, TZ0 - 0.2 + t), Vector3(o - t, y0 + 0.1, TZ1 + 0.2 - t), C.lead, ["-y"], 1.0)
	for c: float in [-1.45, 0.0, 1.45]:   # merlons, three a face between the piers
		m.box(Vector3(c - 0.35, y1, TZ1 + 0.2 - t), Vector3(c + 0.35, y1 + 0.6, TZ1 + 0.2), C.ashlar, ["-y"], 1.0)
		m.box(Vector3(c - 0.35, y1, TZ0 - 0.2), Vector3(c + 0.35, y1 + 0.6, TZ0 - 0.2 + t), C.ashlar, ["-y"], 1.0)
		var z: float = (TZ0 + TZ1) * 0.5 + c
		m.box(Vector3(-o, y1, z - 0.35), Vector3(-o + t, y1 + 0.6, z + 0.35), C.ashlar, ["-y"], 1.0)
		m.box(Vector3(o - t, y1, z - 0.35), Vector3(o, y1 + 0.6, z + 0.35), C.ashlar, ["-y"], 1.0)


## One arched opening already cut in its wall: spandrels, reveal, surround and what fills it.
static func opening(m: MassMesh, f: Dictionary, op: Dictionary, wall_cell: int, lod: int) -> void:
	var cu: float = op.cu
	var span: float = op.span
	var v0: float = op.v0
	var vs: float = op.vs
	var kind: String = op.kind
	var seg: int = 4 if lod == 0 else 2
	ChurchKit.spandrels(m, f, cu, span, vs, wall_cell, seg)
	var depth: float = {"boarded": 0.1, "louvre": 0.5}.get(kind, 0.32)
	ChurchKit.reveal(m, f, cu, span, v0, vs, 0.0, -depth, C.ashlar, seg)
	if lod == 0 or span > 1.0:   # the mid LOD keeps the big windows' dressings only
		ChurchKit.surround(m, f, cu, span, v0, vs, C.ashlar, 0.2 if span > 1.0 else 0.16, 0.05, seg, kind != "louvre")
	match kind:
		"stained":
			ChurchKit.fill(m, f, cu, span, v0, vs, -depth, C.stained_glass, 1.0, seg)
			if lod == 0:
				ChurchKit.tracery(m, f, cu, span, v0, vs, -depth, -depth + 0.16, C.ashlar, 0.1)
			if lod == 0:
				ChurchKit.strip(m, f, ChurchKit.arc(cu, span, vs, 0.38), 0.13, 0.0, 0.13, C.ashlar, 0.95)
		"quarry":
			ChurchKit.fill(m, f, cu, span, v0, vs, -depth, C.quarry_glass, 1.0, seg)
			if lod == 0 and span > 1.0:
				ChurchKit.tracery(m, f, cu, span, v0, vs, -depth, -depth + 0.14, C.ashlar, 0.09)
		"boarded":
			ChurchKit.fill(m, f, cu, span, v0, vs, -depth, C.plywood, 1.0, seg)
		"louvre":
			ChurchKit.fill(m, f, cu, span, v0, vs, -depth, C.louvre, 0.3, seg)
			if lod == 0:
				ChurchKit.louvres(m, f, cu, span, v0, vs, -0.12, -0.42, C.louvre)


static func _portal_hole() -> Rect2:
	var outer: Array = ChurchKit.arc(0.0, 2.2, _portal_vs(), 0.45, 5)
	var top: float = 0.0
	for q: Vector2 in outer:
		top = maxf(top, q.y)
	return Rect2(-1.55, THRESHOLD, 3.1, top - THRESHOLD)


static func _portal_vs() -> float:
	return THRESHOLD + 2.6


## The west portal: two receding orders round oak doors, the tympanum with St. Brendan on a corbel,
## a hood mould over it all, the floor of the porch at the top step.
static func _portal(m: MassMesh, f: Dictionary, lod: int) -> void:
	var vs: float = _portal_vs()
	var v0: float = THRESHOLD
	var inner: Array = ChurchKit.arc(0.0, 2.2, vs, 0.0, 5)
	var outer: Array = ChurchKit.arc(0.0, 2.2, vs, 0.45, 5)
	var h: Rect2 = _portal_hole()
	var top: float = h.end.y
	for k in 5:   # spandrels round the outer order
		m._tri(ChurchKit.p(f, -1.55, top), ChurchKit.p(f, outer[k].x, outer[k].y), ChurchKit.p(f, outer[k + 1].x, outer[k + 1].y), f.n, C.rubble, 1.0)
		m._tri(ChurchKit.p(f, 1.55, top), ChurchKit.p(f, outer[k + 5].x, outer[k + 5].y), ChurchKit.p(f, outer[k + 6].x, outer[k + 6].y), f.n, C.rubble, 1.0)
	var ring: Array = [Vector2(-1.55, v0)]
	ring.append_array(outer)
	ring.append(Vector2(1.55, v0))
	ChurchKit.soffit(m, f, ring, Vector2(0.0, vs), 0.0, -0.3, C.ashlar)
	m.quad(ChurchKit.p(f, -1.55, v0, 0.0), ChurchKit.p(f, 1.55, v0, 0.0), ChurchKit.p(f, 1.55, v0, -0.3), ChurchKit.p(f, -1.55, v0, -0.3), UP, C.steps, 1.0)
	for k in inner.size() - 1:   # the outer order's face, cut in voussoirs
		var s: float = 0.92 if k % 2 == 1 else 1.0
		m.quad(ChurchKit.p(f, inner[k].x, inner[k].y, -0.3), ChurchKit.p(f, inner[k + 1].x, inner[k + 1].y, -0.3),
			ChurchKit.p(f, outer[k + 1].x, outer[k + 1].y, -0.3), ChurchKit.p(f, outer[k].x, outer[k].y, -0.3), f.n, C.ashlar, s)
	for s: float in [-1.0, 1.0]:
		m.rect(f.o, f.r, UP, f.n, minf(s * 1.1, s * 1.55), maxf(s * 1.1, s * 1.55), v0, vs, C.ashlar, 0.92, 0.0, -0.3)
	ChurchKit.reveal(m, f, 0.0, 2.2, v0, vs, -0.3, -0.65, C.ashlar, 5)
	m.rect(f.o, f.r, UP, f.n, -1.1, 1.1, v0, vs, C.oak, 0.9, 0.0, -0.65)
	for k in inner.size() - 1:   # the tympanum
		m._tri(ChurchKit.p(f, 0.0, vs, -0.65), ChurchKit.p(f, inner[k].x, inner[k].y, -0.65), ChurchKit.p(f, inner[k + 1].x, inner[k + 1].y, -0.65), f.n, C.ashlar, 0.8)
	m.slab(f.o, f.r, UP, f.n, -1.1, 1.1, vs - 0.2, vs, -0.65, -0.5, C.ashlar, 0.95)   # the lintel
	ChurchKit.strip(m, f, ChurchKit.arc(0.0, 2.2, vs, 0.62, 5), 0.16, 0.0, 0.15, C.ashlar, 0.95)
	if lod > 0:
		return
	ChurchKit.strip(m, f, [Vector2(0.0, v0), Vector2(0.0, vs - 0.2)], 0.06, -0.65, -0.62, C.oak, 0.55)   # the leaves' meeting stile
	for y: float in [v0 + 0.45, v0 + 1.3, vs - 0.55]:   # strap hinges
		for s: float in [-1.0, 1.0]:
			ChurchKit.strip(m, f, [Vector2(s * 1.05, y), Vector2(s * 0.35, y)], 0.07, -0.65, -0.62, C.iron)
	for s: float in [-0.18, 0.18]:   # ring pulls
		var c: Vector3 = ChurchKit.p(f, s, v0 + 1.05, -0.6)
		m.tube([c + UP * 0.08, c - UP * 0.08], [0.06, 0.06], C.iron, true, 1.0, 6)
	var foot: Vector3 = ChurchKit.p(f, 0.0, vs, -0.5)   # St. Brendan on his corbel
	m.box(foot - f.r * 0.22 - UP * 0.0, foot + f.r * 0.22 + UP * 0.1 + f.n * 0.1, C.ashlar, [], 0.9)
	m.tube([foot + UP * 0.1, foot + UP * 0.55, foot + UP * 0.95, foot + UP * 1.05, foot + UP * 1.2, foot + UP * 1.33],
		[0.2, 0.17, 0.13, 0.07, 0.1, 0.0], C.statue, false, 1.0, 6)


## Nave: three bays a side, two windows boarded, barred basement windows at grade, the basement
## door on the +x side at the back with its lamp; the west wall's shoulders either side of the
## tower; the east gable with its rose; the slate roof.
static func _nave(m: MassMesh, lod: int, lamps: Array, lamp_n: Array) -> void:
	var bays: Array = [0.93, -2.2, -5.33]
	for sx: float in [1.0, -1.0]:
		var f: Dictionary = ChurchKit.face(Vector3(sx * NAVE_X, 0, 0), Vector3.FORWARD * sx, Vector3.RIGHT * sx)
		var ops: Array = []
		var holes: Array = []
		for b in 3:
			var u: float = -bays[b] * sx
			var boarded: bool = (sx > 0.0 and b == 0) or (sx < 0.0 and b == 2)
			ops.append({"cu": u, "span": 1.5, "v0": 3.0, "vs": 5.5, "kind": "boarded" if boarded else "quarry"})
			holes.append(ChurchKit.hole(u, 1.5, 3.0, 5.5))
			holes.append(Rect2(u - 0.55, 0.0, 1.1, 2.15) if sx > 0.0 and b == 2 else Rect2(u - 0.5, 0.25, 1.0, 0.45))
		var ua: float = -TZ0 * sx
		var ub: float = -NAVE_Z0 * sx
		m.wall(f.o, f.r, UP, f.n, minf(ua, ub), maxf(ua, ub), 0.0, NAVE_EAVES, C.rubble, holes, 1.0, NAVE_EAVES)
		for op: Dictionary in ops:
			opening(m, f, op, C.rubble, lod)
		for b in 3:
			var u: float = -bays[b] * sx
			if sx > 0.0 and b == 2:
				_basement_door(m, f, u, lamps, lamp_n)
			else:
				_basement_window(m, f, u, b + (3 if sx < 0.0 else 0), lod)
		for z: float in [2.2, -0.63, -3.77, -6.6]:
			ChurchKit.buttress(m, f, -z * sx, 0.6, [[2.4, 0.8], [5.2, 0.55], [7.4, 0.3]], C.ashlar)
		m.slab(f.o, f.r, UP, f.n, minf(ua, ub), maxf(ua, ub), NAVE_EAVES - 0.3, NAVE_EAVES, 0.0, 0.16, C.ashlar, 0.9)
	# the west wall's shoulders and their gables either side of the tower
	var w: Dictionary = ChurchKit.face(Vector3(0, 0, TZ0), Vector3.RIGHT, Vector3.BACK)
	for s: float in [-1.0, 1.0]:
		var cu: float = s * 4.0
		m.wall(w.o, w.r, UP, w.n, minf(s * TW, s * NAVE_X), maxf(s * TW, s * NAVE_X), 0.0, NAVE_EAVES, C.rubble,
			[ChurchKit.hole(cu, 0.7, 2.6, 4.8)], 1.0, NAVE_EAVES)
		opening(m, w, {"cu": cu, "span": 0.7, "v0": 2.6, "vs": 4.8, "kind": "quarry"}, C.rubble, lod)
		ChurchKit.poly(m, w, [Vector2(s * TW, NAVE_EAVES), Vector2(s * NAVE_X, NAVE_EAVES),
			Vector2(s * TW, NAVE_EAVES + (NAVE_X - TW) * SLOPE)], [], 0.0, C.rubble)
	# the east gable and its rose
	var e: Dictionary = ChurchKit.face(Vector3(0, 0, NAVE_Z0), Vector3.LEFT, Vector3.FORWARD)
	var ridge: float = NAVE_EAVES + NAVE_X * SLOPE
	var rc := Vector2(0.0, 11.2)
	ChurchKit.poly(m, e, [Vector2(-NAVE_X, 0), Vector2(NAVE_X, 0), Vector2(NAVE_X, NAVE_EAVES), Vector2(0, ridge),
		Vector2(-NAVE_X, NAVE_EAVES)], ChurchKit.circle(rc, 1.05, 16).slice(0, 16), 0.0, C.rubble)
	_rose(m, e, rc, lod)
	_cross(m, Vector3(0, ridge, NAVE_Z0 - 0.1))
	_roof(m, NAVE_X, NAVE_EAVES, NAVE_Z0 - 0.3, TZ0 + 0.3, 0.3)


static func _rose(m: MassMesh, f: Dictionary, c: Vector2, lod: int) -> void:
	var ring: Array = ChurchKit.circle(c, 1.05, 16)
	ChurchKit.soffit(m, f, ring, c, 0.0, -0.3, C.ashlar)
	for k in 16:
		m._tri(ChurchKit.p(f, c.x, c.y, -0.3), ChurchKit.p(f, ring[k].x, ring[k].y, -0.3), ChurchKit.p(f, ring[k + 1].x, ring[k + 1].y, -0.3), f.n, C.stained_glass, 1.0)
	ChurchKit.band(m, f, ring, ChurchKit.circle(c, 1.32, 16), 0.0, 0.06, C.ashlar)
	if lod == 0:   # six-petal tracery: a hub and spokes
		ChurchKit.strip(m, f, ChurchKit.circle(c, 0.35, 10), 0.08, -0.3, -0.16, C.ashlar)
		for k in 6:
			var d := Vector2(sin(TAU * k / 6.0), cos(TAU * k / 6.0))
			ChurchKit.strip(m, f, [c + d * 0.35, c + d * 1.02], 0.08, -0.3, -0.16, C.ashlar)


static func _cross(m: MassMesh, at: Vector3) -> void:
	m.box(at + Vector3(-0.3, -0.2, -0.15), at + Vector3(0.3, 0.15, 0.15), C.ashlar, ["-y"], 0.95)
	m.box(at + Vector3(-0.08, 0.15, -0.08), at + Vector3(0.08, 1.45, 0.08), C.ashlar, ["-y"], 1.0)
	m.box(at + Vector3(-0.42, 0.85, -0.08), at + Vector3(0.42, 1.0, 0.08), C.ashlar, [], 1.0)


## A pitched slate roof over x in +-half from the eaves (y eaves at the wall) between z0 and z1,
## over the wall by over: two slopes, their undersides, a lead ridge.
static func _roof(m: MassMesh, half: float, eaves: float, z0: float, z1: float, over: float) -> void:
	var ridge: float = eaves + half * SLOPE
	var ex: float = half + over
	var ey: float = eaves - over * SLOPE
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * ex, ey, z0)
		var b := Vector3(s * ex, ey, z1)
		var c := Vector3(0, ridge, z1)
		var d := Vector3(0, ridge, z0)
		var n: Vector3 = Vector3(s * SLOPE, 1.0, 0.0).normalized()
		m.quad(a, b, c, d, n, C.slate, 1.0)
		m.quad(a, b, c - UP * 0.12, d - UP * 0.12, -n, C.slate, 0.4)
		m.quad(a, b, b - UP * 0.12, a - UP * 0.12, Vector3(s, 0, 0), C.lead, 0.7)   # the fascia
	for z: float in [z0, z1]:   # the verges' edge, so the roof has a thickness at the gables
		var sz: float = signf(z - (z0 + z1) * 0.5)
		for s: float in [-1.0, 1.0]:
			m.quad(Vector3(s * ex, ey, z), Vector3(0, ridge, z), Vector3(0, ridge - 0.12, z), Vector3(s * ex, ey - 0.12, z),
				Vector3(0, 0, sz), C.slate, 0.6)
	m.box(Vector3(-0.12, ridge - 0.05, z0), Vector3(0.12, ridge + 0.12, z1), C.lead, ["-y"], 0.9)


static func _basement_window(m: MassMesh, f: Dictionary, u: float, wid: int, lod: int) -> void:
	var r := Rect2(u - 0.5, 0.25, 1.0, 0.45)
	var ring: Array = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	ChurchKit.soffit(m, f, ring, r.get_center(), 0.0, -0.3, C.ashlar)
	m.rect(f.o, f.r, UP, f.n, r.position.x, r.end.x, r.position.y, r.end.y, C.glass, 0.7, float(wid + 1), -0.3)
	m.slab(f.o, f.r, UP, f.n, r.position.x - 0.12, r.end.x + 0.12, r.end.y, r.end.y + 0.2, 0.0, 0.05, C.ashlar, 0.9)
	if lod == 0:
		for k in 4:
			var bu: float = r.position.x + 0.2 * (k + 1)
			m.pipe(ChurchKit.p(f, bu, r.position.y, -0.1), ChurchKit.p(f, bu, r.end.y, -0.1), 0.014, C.iron, false)


static func _basement_door(m: MassMesh, f: Dictionary, u: float, lamps: Array, lamp_n: Array) -> void:
	var r := Rect2(u - 0.55, 0.0, 1.1, 2.15)
	ChurchKit.soffit(m, f, [r.position, Vector2(r.position.x, r.end.y), r.end, Vector2(r.end.x, 0.0)], r.get_center(), 0.0, -0.25, C.ashlar)
	m.rect(f.o, f.r, UP, f.n, r.position.x, r.end.x, 0.0, r.end.y, C.oak, 0.75, 0.0, -0.25)
	m.slab(f.o, f.r, UP, f.n, r.position.x - 0.18, r.end.x + 0.18, r.end.y, r.end.y + 0.3, 0.0, 0.06, C.ashlar, 0.95)
	var lamp: Vector3 = ChurchKit.p(f, u, r.end.y + 0.55, 0.0)
	LandmarkKit.flood(m, lamp + (f.n as Vector3) * 0.2, f.n, 0.22, C.iron)
	lamps.append(lamp + (f.n as Vector3) * 0.2)
	lamp_n.append(f.n)


## Chancel: lower and narrower, a lancet a side, the east window in stained glass rising into the
## gable, buttresses at its corners, its own slate roof.
static func _chancel(m: MassMesh, lod: int) -> void:
	for sx: float in [1.0, -1.0]:
		var f: Dictionary = ChurchKit.face(Vector3(sx * CH_X, 0, 0), Vector3.FORWARD * sx, Vector3.RIGHT * sx)
		var u: float = -(NAVE_Z0 + CH_Z0) * 0.5 * sx
		var ua: float = -NAVE_Z0 * sx
		var ub: float = -CH_Z0 * sx
		m.wall(f.o, f.r, UP, f.n, minf(ua, ub), maxf(ua, ub), 0.0, CH_EAVES, C.rubble, [ChurchKit.hole(u, 0.7, 1.8, 3.6)], 1.0, CH_EAVES)
		opening(m, f, {"cu": u, "span": 0.7, "v0": 1.8, "vs": 3.6, "kind": "quarry"}, C.rubble, lod)
		m.slab(f.o, f.r, UP, f.n, minf(ua, ub), maxf(ua, ub), CH_EAVES - 0.25, CH_EAVES, 0.0, 0.14, C.ashlar, 0.9)
	var e: Dictionary = ChurchKit.face(Vector3(0, 0, CH_Z0), Vector3.LEFT, Vector3.FORWARD)
	var ridge: float = CH_EAVES + CH_X * SLOPE
	ChurchKit.poly(m, e, [Vector2(-CH_X, 0), Vector2(CH_X, 0), Vector2(CH_X, CH_EAVES), Vector2(0, ridge), Vector2(-CH_X, CH_EAVES)],
		ChurchKit.arch_outline(0.0, 1.4, 1.6, 4.0), 0.0, C.rubble)
	ChurchKit.reveal(m, e, 0.0, 1.4, 1.6, 4.0, 0.0, -0.32, C.ashlar)
	ChurchKit.surround(m, e, 0.0, 1.4, 1.6, 4.0, C.ashlar, 0.2, 0.05)
	ChurchKit.fill(m, e, 0.0, 1.4, 1.6, 4.0, -0.32, C.stained_glass)
	if lod == 0:
		ChurchKit.tracery(m, e, 0.0, 1.4, 1.6, 4.0, -0.32, -0.18, C.ashlar, 0.08)
	for s: float in [-1.0, 1.0]:
		ChurchKit.buttress(m, e, s * (CH_X - 0.3), 0.6, [[2.0, 0.38], [4.0, 0.22]], C.ashlar)
	_roof(m, CH_X, CH_EAVES, CH_Z0 - 0.25, NAVE_Z0, 0.25)


## Before the tower: five granite steps between the buttresses with iron rails, two lantern posts.
static func _front(m: MassMesh, lod: int, lamps: Array, lamp_n: Array) -> void:
	for i in 5:
		m.box(Vector3(-2.1, 0.0, TZ1), Vector3(2.1, 0.17 * (i + 1), TZ1 + 1.5 - 0.3 * i), C.steps, ["-y"], 1.0 - 0.03 * (i % 2))
		# worn: a darker, polished hollow down the middle of each tread where 150 years walked
		var tz: float = TZ1 + 1.5 - 0.3 * i
		m.rect(Vector3(0, 0.17 * (i + 1) + 0.004, 0), Vector3.RIGHT, Vector3.FORWARD, UP, -0.75, 0.75, -tz + 0.04, -tz + 0.27, C.steps, 0.82)
	if lod == 0:
		for s: float in [-1.0, 1.0]:
			LandmarkKit.rail(m, Vector3(s * 1.85, THRESHOLD, TZ1 + 0.15), Vector3(s * 1.85, 0.0, TZ1 + 1.55), 0.95, 1.0, 0.025, C.iron)
	for s: float in [-1.0, 1.0]:
		var b := Vector3(s * 3.45, 0.0, TZ1 + 1.25)
		m.box(b + Vector3(-0.16, 0, -0.16), b + Vector3(0.16, 0.45, 0.16), C.iron, ["-y"], 0.8)
		m.tube([b + UP * 0.45, b + UP * 2.9, b + UP * 3.0], [0.06, 0.05, 0.09], C.iron, false, 1.0, 6)
		m.box(b + Vector3(-0.2, 3.0, -0.2), b + Vector3(0.2, 3.05, 0.2), C.iron, [], 0.8)
		m.box(b + Vector3(-0.17, 3.05, -0.17), b + Vector3(0.17, 3.5, 0.17), C.quarry_glass, ["-y", "+y"], 0.6)
		m.tube([b + UP * 3.5, b + UP * 3.78], [0.27, 0.0], C.iron, false, 1.0, 4)
		for n: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
			lamps.append(b + UP * 3.27 + n * 0.17)
			lamp_n.append(n)
