extends RefCounted
## One street bridge over the Rail Cut (tools/rail_cut.gd), as New York and Boston built them when
## they took their crossings out of the street in the 1900s: riveted plate girders on brick
## abutments with granite seats, brick jack arches between the girders, the outer girders standing
## up past the sidewalks as parapets. The street's own mesh carries the road, curbs and sidewalks
## across (RailCut.is_deck covers the whole street to its building lines); this adds what holds
## them up, the parapets, the steel joint plates, and the lip railings near the bridge. Each bridge
## has its own look and name plates (tools/rail_bridge_looks.gd). Streets that meet over the cut share
## a deck: there each bridge stops where its neighbour's street begins, the one nearer the river first.
## The skew follows the street: local x runs along the cut, z across it, y up, origin on the
## street's centre line. `off` is metres from that line, `t` metres across the cut.

const Looks = preload("res://tools/rail_bridge_looks.gd")
const GLOBE: Color = Color(1.0, 0.86, 0.62)
const ATLAS: String = "res://assets/textures/bridge_atlas.png"
const C: Dictionary = {"plate": 0, "flange": 1, "rust": 2, "brick": 3, "granite": 4, "joint": 5, "iron": 12, "concrete": 14}
const WEATHER_CELLS: int = 1 << 3   # the brick; the steel carries its own rust
const UP := Vector3.UP
const END_M: float = 0.6             # the parapets run this far past the walls, onto the banks
const GIRDER_Y: float = -1.0          # the girders' undersides
const SEAT_Y: float = -1.4            # the granite seats' undersides
const GIRDER_M: float = 2.3           # girder spacing, about
const JOINT_W: float = 0.4
const SLAB_Y: float = 0.02            # the deck itself, just under the asphalt: it shows where the drawn street leaves a gap
const LIP_M: float = 9.0              # lip railing built this far past the parapets' ends
const NEAR_M: float = 60.0
const MID_M: float = 150.0

static var _mat: ShaderMaterial

var s: float                 ## the crossing, metres along the cut
var centre: Vector2          ## world xz
var d: Vector2               ## along the cut
var n: Vector2               ## across it
var road: float              ## half the road, curb to centre
var walk: float              ## half the street, building line to centre
var half_w: float            ## half the cut
var floor_y: float
var u: Vector2               ## the street's direction in local x, z (z > 0)
var v: Vector2               ## across the street, to local +x
var look: String = "plate"   ## a key of Looks.LOOKS
var number: int = 0          ## its name plate, counted from 1 at the river; 0 hangs none
var index: int = 0           ## order along the cut: an earlier bridge owns what two share
var others: Array = []       ## the bridges close enough to share a deck
var on_road: Callable        ## func(world xz) -> bool, the asphalt


func _init(at_s: float, at: Vector2, cut_dir: Vector2, street_dir: Vector2, road_half: float, walk_half: float,
		cut_half: float, cut_floor: float) -> void:
	s = at_s
	centre = at
	d = cut_dir
	n = Vector2(-d.y, d.x)
	road = road_half
	walk = walk_half
	half_w = cut_half
	floor_y = cut_floor
	u = Vector2(street_dir.dot(d), street_dir.dot(n)).normalized()
	if u.y < 0.0:
		u = -u
	v = Vector2(u.y, -u.x)
	on_road = func(p: Vector2) -> bool: return lateral(p) < road


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = HouseMass._material().duplicate() as ShaderMaterial
		_mat.set_shader_parameter("atlas", load(ATLAS))
		_mat.set_shader_parameter("brick_cells", false)
		_mat.set_shader_parameter("stone_weather", true)
		_mat.set_shader_parameter("weather_cells", WEATHER_CELLS)
	return _mat


## Metres from the street's centre line, for a world point near the bridge; INF elsewhere.
func lateral(p: Vector2) -> float:
	var q: Vector2 = p - centre
	if absf(q.dot(n)) > half_w + 6.0:
		return INF
	return absf(Vector2(q.dot(d), q.dot(n)).dot(v))


## A point off metres across the street and t metres across the cut.
func at(off: float, t: float, y: float = 0.0) -> Vector3:
	var k: float = (t - off * v.y) / u.y
	return Vector3(v.x * off + u.x * k, y, t)


func xform() -> Transform3D:
	return Transform3D(Basis(Vector3(d.x, 0, d.y), UP, Vector3(n.x, 0, n.y)), Vector3(centre.x, 0.0, centre.y))


## The street's strip over the cut and a little past it, world xz: where the cut's coping stops.
func strip() -> PackedVector2Array:
	var out := PackedVector2Array()
	for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p: Vector3 = xform() * at(k.x * walk, k.y * (half_w + 5.0))
		out.append(Vector2(p.x, p.z))
	return out


## How far along the cut the bridge's edge reaches at the wall on side, from the crossing (m, > 0).
func reach(side: float) -> float:
	return maxf(at(walk, side * half_w).x, at(-walk, side * half_w).x)


## The same the other way (m, < 0).
func reach_back(side: float) -> float:
	return minf(at(walk, side * half_w).x, at(-walk, side * half_w).x)


## True where another bridge's street (its edge moved out by grow) covers p; earlier: only bridges
## that come first.
func shared(p: Vector2, earlier: bool = false, grow: float = 0.0) -> bool:
	for o: RefCounted in others:
		if (not earlier or o.index < index) and o.lateral(p) < o.walk + grow:
			return true
	return false


func _world(p: Vector3) -> Vector2:
	var w: Vector3 = xform() * p
	return Vector2(w.x, w.z)


## The stretches of a..b (Vector2s) where ok(x) holds, to 5 cm.
static func _stretches(a: float, b: float, ok: Callable) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var n: int = maxi(ceili((b - a) / 0.05), 1)
	var from: float = INF
	for i in n + 1:
		var x: float = lerpf(a, b, float(i) / n)
		if ok.call(x):
			from = minf(from, x)
		if from != INF and (i == n or not ok.call(x)):
			if x - from > 0.3:
				out.append(Vector2(from, x))
			from = INF
	return out


## Where the parapet on side stands, in metres across the cut: not across a street that shares the
## deck, nor out on the bank in somebody's road.
func runs(side: float) -> Array[Vector2]:
	var off: float = side * (walk + 0.16)
	return _stretches(-half_w - END_M, half_w + END_M, func(t: float) -> bool:
		var p: Vector2 = _world(at(off, t))
		return not shared(p) and not (absf(t) > half_w and on_road.call(p)))


## Where a line off metres from the street's middle is this bridge's to carry.
func _spans(off: float) -> Array[Vector2]:
	return _stretches(-half_w, half_w, func(t: float) -> bool: return not shared(_world(at(off, t)), true))


## The stretches of the wall on side (metres along the cut) this bridge's abutment covers.
func _bank(side: float, t: float, grow: float) -> Array[Vector2]:
	var far: float = (walk + grow) / absf(u.y) + absf(u.x / u.y) * t + 0.5
	return _stretches(-far, far, func(x: float) -> bool:
		var p: Vector2 = _world(Vector3(x, 0, side * t))
		return lateral(p) < walk + grow and not shared(p, true, grow))


## The parapets as collision: both faces of each and its top, world space.
func faces() -> PackedVector3Array:
	var out := PackedVector3Array()
	var x: Transform3D = xform()
	var h: Vector3 = UP * (0.3 + 0.15 + float(Looks.LOOKS[look].h))
	var c: Array = _slab().map(func(p: Vector3) -> Vector3: return x * p)
	out.append_array([c[0], c[1], c[2], c[0], c[2], c[3]])
	for side: float in [-1.0, 1.0]:
		for run: Vector2 in runs(side):
			for off: float in [walk - 0.02, walk + 0.34]:
				var a: Vector3 = x * at(side * off, run.x, -0.3)
				var b: Vector3 = x * at(side * off, run.y, -0.3)
				out.append_array([a, b, b + h, a, b + h, a + h])
	return out


func _slab() -> Array:
	var w: float = walk + 0.16
	return [at(-w, -half_w, SLAB_Y), at(w, -half_w, SLAB_Y), at(w, half_w, SLAB_Y), at(-w, half_w, SLAB_Y)]


## The whole bridge as a node to place in its chunk. gap: func(along: float, side: float) -> bool,
## true where the lip railing opens (a stair) or is somebody else's.
func build(curb_h: float, road_y: float, gap: Callable) -> Node3D:
	var root := Node3D.new()
	root.name = "RailBridge_%d" % roundi(s)
	root.transform = xform()
	var globes: Array = []
	for lod in 3:
		var m := MassMesh.new()
		_parapets(m, curb_h, lod, globes)
		if Looks.LOOKS[look].has("arch"):
			Looks.arch(m, self, lod)
		elif lod < 2:
			Looks.deck(m, self, lod)
		else:
			m.quad(at(-walk, -half_w, GIRDER_Y + 0.1), at(walk, -half_w, GIRDER_Y + 0.1), at(walk, half_w, GIRDER_Y + 0.1), at(-walk, half_w, GIRDER_Y + 0.1), -UP, C.brick, 0.45)
		if lod < 2:
			_abutments(m, lod)
			var c: Array = _slab()
			m.quad(c[0], c[1], c[2], c[3], UP, C.concrete, 0.4)
		if lod == 0:
			_joints(m, curb_h, road_y)
		_add(root, "bridge_lod%d" % lod, m, [0.0, NEAR_M, MID_M][lod], [NEAR_M, MID_M, 0.0][lod])
	for lod in 2:
		var m := MassMesh.new()
		for side: float in [-1.0, 1.0]:
			_lip_rail(m, side, curb_h, gap, lod)
		if not m.is_empty():
			_add(root, "lip_rail_lod%d" % lod, m, [0.0, NEAR_M][lod], [NEAR_M, MID_M][lod])
	var lens: Vector3 = lamp_at()
	if lens != Vector3.INF:
		LandmarkKit.lamps(root, [lens], [Vector3(0, 0, -signf(lens.z))], 0.2, LandmarkKit.SODIUM, "lamp_lens")
		(root.get_node("lamp_lens") as GeometryInstance3D).visibility_range_end = MID_M
	if not globes.is_empty():   # each globe a lit block, faces all round
		var pts: Array = []
		var ns: Array = []
		for g: Vector3 in globes:
			for f: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD, UP]:
				pts.append(g + f * 0.13)
				ns.append(f)
		LandmarkKit.lamps(root, pts, ns, 0.34, GLOBE, "globes")
	Looks.name_plates(root, self)
	root.add_child(_joint_body(curb_h, road_y))
	return root


func _parapets(m: MassMesh, curb_h: float, lod: int, globes: Array) -> void:
	var l: Dictionary = Looks.LOOKS[look]
	for side: float in [-1.0, 1.0]:
		var off: float = side * (walk + 0.16)
		var stands: Array[Vector2] = runs(side)
		for run: Vector2 in stands:
			if lod == 2:
				_beam(m, off, run.x, run.y, 0.0 if l.has("arch") else GIRDER_Y, curb_h + minf(l.h, 1.3), 0.3, l.plate)
				continue
			Looks.parapet(m, self, side, run.x, run.y, curb_h, lod)
			for t: float in [run.x, run.y]:
				var out: float = -0.2 if t == run.x else 0.2
				var p: Vector3 = at(off, t + out)
				if absf(t) < half_w and shared(_world(p)):   # a corner over the cut: one post for the two bridges
					if not shared(_world(p), true):
						m.box(p + Vector3(-0.2, -0.1, -0.2), p + Vector3(0.2, curb_h + 1.3, 0.2), C.granite, ["-y"], 0.95)
					continue
				var g: Vector3 = Looks.post(m, self, p, curb_h)
				if lod == 0 and g != Vector3.INF:
					globes.append(g)
		if lod < 2 and not l.has("arch"):   # under a shared deck the edge girder carries on below the street
			for span: Vector2 in _spans(off):
				_beam(m, off, span.x, span.y, GIRDER_Y - 0.05, GIRDER_Y, 0.34, l.get("soffit", C.rust), 0.8)
				_beam(m, off, span.x, span.y, GIRDER_Y, -0.2, 0.06, l.get("soffit", C.rust), 0.6, ["top", "bottom"])


## The caged bulkhead lamp on one abutment, local space; INF where the bridge has no wall of its own.
func lamp_at() -> Vector3:
	var y: float = SEAT_Y - 0.55 if not Looks.LOOKS[look].has("arch") else Looks.SPRING_Y - 0.1
	for side: float in [-1.0, 1.0]:
		for b: Vector2 in _bank(side, half_w, 0.0):
			if b.y - b.x > 4.0:
				return Vector3(clampf(0.0, b.x + 1.5, b.y - 1.5), y, side * (half_w - 0.34))
	return Vector3.INF


## Where the abutments carry graffiti: [centre, normal, metres along the wall] in world space.
func graffiti_spots() -> Array:
	var out: Array = []
	for q: Array in [[1.0, -3.4], [1.0, 1.8], [-1.0, 3.6]]:   # two on the dark side, one past the lamp
		for b: Vector2 in _bank(q[0], half_w, 0.0):
			var x: float = clampf(q[1], b.x + 2.0, b.y - 2.0)
			if b.y - b.x < 4.0 or out.any(func(o: Array) -> bool: return o[3] == q[0] and absf(o[2] - x) < 4.0):
				continue
			out.append([xform() * Vector3(x, floor_y + 1.45, q[0] * (half_w - 0.1)), Vector3(n.x, 0, n.y) * -q[0], x, q[0]])
			break
	return out


func _add(root: Node3D, name: String, m: MassMesh, begin: float, end: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = m.commit(material())
	mi.visibility_range_begin = begin
	mi.visibility_range_end = end
	root.add_child(mi)


## A beam of rectangular section along the street at off, between t0 and t1 across the cut.
func _beam(m: MassMesh, off: float, t0: float, t1: float, y0: float, y1: float, w: float, cell: int, shade: float = 1.0,
		skip: Array = []) -> void:
	var a: Vector3 = at(off, t0)
	var dir := Vector3(u.x, 0, u.y)
	var sd := Vector3(v.x, 0, v.y)
	var l: float = a.distance_to(at(off, t1))
	for k: float in [-1.0, 1.0]:
		m.rect(a + sd * k * w * 0.5, dir, UP, sd * k, 0.0, l, y0, y1, cell, shade)
	if not skip.has("top"):
		m.rect(a + UP * y1, dir, sd, UP, 0.0, l, -w * 0.5, w * 0.5, cell, shade)
	if not skip.has("bottom"):
		m.rect(a + UP * y0, dir, sd, -UP, 0.0, l, -w * 0.5, w * 0.5, cell, shade * 0.7)
	if not skip.has("ends"):
		m.rect(a, sd, UP, -dir, -w * 0.5, w * 0.5, y0, y1, cell, shade * 0.9)
		m.rect(a + dir * l, sd, UP, dir, -w * 0.5, w * 0.5, y0, y1, cell, shade * 0.9)


## Sooty brick abutments over the cut's concrete walls, granite pilasters at their ends, and the
## granite seats the girders stand on. Soot thickens upward, where the smoke hung.
func _abutments(m: MassMesh, lod: int) -> void:
	var l: Dictionary = Looks.LOOKS[look]
	var wall: int = l.get("soffit", C.brick)
	var seat: float = Looks.SPRING_Y if l.has("arch") else SEAT_Y
	for side: float in [-1.0, 1.0]:
		for b: Vector2 in _bank(side, half_w, 0.4):
			var z: float = side * (half_w - 0.08)
			var f := Vector3(0, 0, -side)
			var bands: Array = [floor_y, floor_y + 1.6, minf(floor_y + 3.2, seat - 0.1), seat] if lod == 0 else [floor_y, seat]
			for i in bands.size() - 1:
				m.rect(Vector3(0, 0, z), Vector3.RIGHT, UP, f, b.x, b.y, bands[i], bands[i + 1], wall, [0.95, 0.8, 0.62][i])
			var back: float = side * (half_w - 0.02)
			if not l.has("arch"):
				m.rect(Vector3(0, 0, side * (half_w - 0.03)), Vector3.RIGHT, UP, f, b.x, b.y, GIRDER_Y - 0.05, -0.06, wall, 0.45)   # behind the girders' ends
				m.box(Vector3(b.x, SEAT_Y, minf(back, side * (half_w - 0.34))), Vector3(b.y, GIRDER_Y - 0.05, maxf(back, side * (half_w - 0.34))), C.granite, [], 0.75)
			else:
				m.box(Vector3(b.x, seat - 0.2, minf(back, side * (half_w - 0.24))), Vector3(b.y, seat + 0.02, maxf(back, side * (half_w - 0.24))), C.granite, [], 0.9)
			if b.y - b.x < 1.6:
				continue
			for x: float in [b.x, b.y - 0.7]:
				m.box(Vector3(x, floor_y, minf(back, side * (half_w - 0.2))), Vector3(x + 0.7, seat, maxf(back, side * (half_w - 0.2))), C.granite, ["-y"], 0.8)
	var lens: Vector3 = lamp_at()
	if lod > 0 or lens == Vector3.INF:
		return
	var o := Vector3(0, 0, -signf(lens.z))   # its housing, and the cage round the glass
	LandmarkKit.member(m, lens - o * 0.3, lens - o * 0.01, 0.24, C.iron, 0.8)
	for x: float in [-0.14, 0.0, 0.14]:
		m.tube([lens + Vector3(x, -0.15, 0) - o * 0.02, lens + Vector3(x, -0.08, 0) + o * 0.14, lens + Vector3(x, 0.08, 0) + o * 0.14, lens + Vector3(x, 0.15, 0) - o * 0.02], [0.01, 0.01, 0.01, 0.01], C.iron, false, 1.0, 4)


## Steel plates over the expansion joints, wall line to wall line: across the road, up the curb
## and across both sidewalks.
func _joints(m: MassMesh, curb_h: float, road_y: float) -> void:
	for q: Array in _joint_quads(curb_h, road_y):
		m._tri4(q[0], q[1], q[2], q[3], UP, Vector2.ZERO, Vector2((q[0] as Vector3).distance_to(q[1]), JOINT_W), C.joint, 0.7)
		if q[4]:   # the plate turns up the curb at the road's two sides
			for e: Array in [[q[0], q[3], 1.0], [q[1], q[2], -1.0]]:
				var h: Vector3 = UP * (curb_h - road_y)
				var into: Vector3 = Vector3(signf(q[1].x - q[0].x) * e[2], 0, 0)
				m.quad(e[0] + into * 0.015, e[1] + into * 0.015, e[1] + into * 0.015 + h, e[0] + into * 0.015 + h, into, C.joint, 0.6)


## [four corners, true for a piece on the road]
func _joint_quads(curb_h: float, road_y: float) -> Array:
	var out: Array = []
	for side: float in [-1.0, 1.0]:
		var t: float = half_w + 0.1
		var far := Vector3(u.x, 0, u.y) * side * JOINT_W / u.y
		for b: Vector2 in _bank(side, t, 0.0):
			for paved: bool in [false, true]:
				for e: Vector2 in _stretches(b.x, b.y, func(x: float) -> bool: return on_road.call(_world(Vector3(x, 0, side * t))) == paved):
					var y: float = (road_y if paved else curb_h) + 0.02
					var p := Vector3(e.x, y, side * t)
					var q := Vector3(e.y, y, side * t)
					out.append([p, q, q + far, p + far, paved])
	return out


## The plates ring like steel underfoot.
func _joint_body(curb_h: float, road_y: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "JointPlates"
	body.collision_layer = 1
	body.collision_mask = 0
	Surfaces.tag(body, &"metal")
	var f := PackedVector3Array()
	for q: Array in _joint_quads(curb_h, road_y):
		f.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(f)
	sh.backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = sh
	body.add_child(cs)
	return body


## The cut's lip either side of the bridge: iron railings on a low brick upstand, open at a stair.
func _lip_rail(m: MassMesh, side: float, curb_h: float, gap: Callable, lod: int) -> void:
	var z: float = side * (half_w + 0.14)
	for run: Array in [[reach_back(side) - LIP_M, reach_back(side) - 0.5], [reach(side) + 0.5, reach(side) + LIP_M]]:
		var x: float = run[0]
		while x < run[1] - 0.01:   # pieces between openings
			var e: float = x
			while e < run[1] - 0.01 and not gap.call(s + e + 0.1, side):
				e = minf(e + 0.2, run[1])
			if e - x > 0.3:
				m.box(Vector3(x, 0.0, z - 0.14), Vector3(e, curb_h + 0.3, z + 0.14), C.brick, ["-y"], 1.0)
				m.box(Vector3(x - 0.03, curb_h + 0.3, z - 0.18), Vector3(e + 0.03, curb_h + 0.38, z + 0.18), C.granite, [], 0.95)
				_rail(m, Vector3(x + 0.05, curb_h + 0.38, z), Vector3(e - 0.05, curb_h + 0.38, z), lod)
			x = e + 0.2 if e < run[1] - 0.01 else run[1]


func _rail(m: MassMesh, a: Vector3, b: Vector3, lod: int) -> void:
	var l: float = a.distance_to(b)
	for y: float in [0.1, 0.78]:
		LandmarkKit.member(m, a + UP * y, b + UP * y, 0.04, C.iron)
	var posts: int = maxi(roundi(l / 1.8), 1)
	for i in posts + 1:
		LandmarkKit.member(m, a.lerp(b, float(i) / posts), a.lerp(b, float(i) / posts) + UP * 0.9, 0.06, C.iron)
	if lod > 0:
		return
	var bars: int = maxi(int(l / 0.15), 1)
	for i in bars:
		var p: Vector3 = a.lerp(b, (i + 0.5) / bars)
		m.tube([p + UP * 0.1, p + UP * 0.78], [0.011, 0.011], C.iron, false, 1.0, 3)
