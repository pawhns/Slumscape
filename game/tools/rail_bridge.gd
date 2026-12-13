extends RefCounted
## One street bridge over the Rail Cut (tools/rail_cut.gd), as New York and Boston built them when
## they took their crossings out of the street in the 1900s: riveted plate girders on brick
## abutments with granite seats, brick jack arches between the girders, the outer girders standing
## up past the sidewalks as parapets. The street's own mesh carries the road, curbs and sidewalks
## across (RailCut.is_deck covers the whole street to its building lines); this adds what holds
## them up, the parapets, the steel joint plates, and the lip railings near the bridge.
## The skew follows the street: local x runs along the cut, z across it, y up, origin on the
## street's centre line. `off` is metres from that line, `t` metres across the cut.

const ATLAS: String = "res://assets/textures/bridge_atlas.png"
const C: Dictionary = {"plate": 0, "flange": 1, "rust": 2, "brick": 3, "granite": 4, "joint": 5, "iron": 12}
const WEATHER_CELLS: int = 1 << 3   # the brick; the steel carries its own rust
const UP := Vector3.UP
const PARAPET_M: float = 1.1
const GIRDER_Y: float = -1.0          # the girders' undersides
const SEAT_Y: float = -1.4            # the granite seats' undersides
const GIRDER_M: float = 2.3           # girder spacing, about
const JOINT_W: float = 0.4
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


## The parapets as collision: both faces of each plate and its top, world space.
func faces() -> PackedVector3Array:
	var out := PackedVector3Array()
	var x: Transform3D = xform()
	for side: float in [-1.0, 1.0]:
		var rows: Array = []
		for off: float in [walk + 0.02, walk + 0.3]:
			rows.append([x * at(side * off, -half_w - 0.6, -0.3), x * at(side * off, half_w + 0.6, -0.3)])
		var h: Vector3 = UP * (0.3 + 0.15 + PARAPET_M)
		for r: Array in rows:
			out.append_array([r[0], r[1], r[1] + h, r[0], r[1] + h, r[0] + h])
	return out


## The whole bridge as a node to place in its chunk. gap: func(along: float, side: float) -> bool,
## true where the lip railing opens for a stair.
func build(curb_h: float, road_y: float, gap: Callable) -> Node3D:
	var root := Node3D.new()
	root.name = "RailBridge_%d" % roundi(s)
	root.transform = xform()
	for lod in 3:
		var m := MassMesh.new()
		if lod == 2:
			_far(m, curb_h)
		else:
			_girders(m, curb_h, lod)
			_abutments(m, lod)
			if lod == 0:
				_joints(m, curb_h, road_y)
		_add(root, "bridge_lod%d" % lod, m, [0.0, NEAR_M, MID_M][lod], [NEAR_M, MID_M, 0.0][lod])
	for lod in 2:
		var m := MassMesh.new()
		for side: float in [-1.0, 1.0]:
			_lip_rail(m, side, curb_h, gap, lod)
		_add(root, "lip_rail_lod%d" % lod, m, [0.0, NEAR_M][lod], [NEAR_M, MID_M][lod])
	var lens: Vector3 = lamp_at()
	LandmarkKit.lamps(root, [lens], [Vector3(0, 0, 1)], 0.2, LandmarkKit.SODIUM, "lamp_lens")
	(root.get_node("lamp_lens") as GeometryInstance3D).visibility_range_end = MID_M
	root.add_child(_joint_body(curb_h, road_y))
	return root


## The caged bulkhead lamp on one abutment, local space.
func lamp_at() -> Vector3:
	return Vector3(0.0, SEAT_Y - 0.55, -half_w + 0.34)


## Where the abutments carry graffiti: [centre, normal, metres along the wall] in world space.
func graffiti_spots() -> Array:
	var out: Array = []
	for q: Array in [[1.0, -3.4], [1.0, 1.8], [-1.0, 3.6]]:   # two on the dark side, one past the lamp
		var z: float = q[0] * (half_w - 0.1)
		out.append([xform() * Vector3(q[1], floor_y + 1.45, z), Vector3(n.x, 0, n.y) * -q[0], q[1]])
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


## Outer girders from under the deck to the parapet's top, with their flanges and stiffeners; inner
## girders on their seats, brick jack arches springing between them.
func _girders(m: MassMesh, curb_h: float, lod: int) -> void:
	var t: float = half_w + 0.6
	var top: float = curb_h + PARAPET_M
	for side: float in [-1.0, 1.0]:
		var off: float = side * (walk + 0.16)
		_beam(m, off, -t, t, GIRDER_Y, top, 0.08, C.plate, 1.0, ["top", "bottom"])
		_beam(m, off, -t, t, top, top + 0.06, 0.34, C.flange, 1.0)
		_beam(m, off, -half_w - 0.2, half_w + 0.2, GIRDER_Y - 0.05, GIRDER_Y, 0.34, C.rust, 0.8)
		if lod == 0:
			var len: float = at(off, -t).distance_to(at(off, t))
			var k: int = roundi(len / 1.3)
			for i in range(1, k):   # stiffening angles down both faces of the web
				var tt: float = lerpf(-t, t, float(i) / k)
				for f: float in [-1.0, 1.0]:
					var y0: float = curb_h if f == -side else GIRDER_Y
					if f == side and absf(tt) > half_w - 0.1:
						continue   # behind the abutment's line the outer face is in the ground
					_beam(m, off + f * 0.09, tt - 0.04, tt + 0.04, y0, top, 0.1, C.flange, 0.92, ["top", "bottom"])
		for tt: float in [-t - 0.2, t + 0.2]:   # granite end posts: the lip railings die into them
			var p: Vector3 = at(off, tt)
			m.box(p + Vector3(-0.3, -0.1, -0.3), p + Vector3(0.3, top + 0.12, 0.3), C.granite, ["-y"], 1.0)
			m.box(p + Vector3(-0.36, top + 0.12, -0.36), p + Vector3(0.36, top + 0.24, 0.36), C.granite, [], 0.92)
	var bays: int = maxi(roundi(walk * 2.0 / GIRDER_M), 2)
	for i in bays + 1:
		var off: float = lerpf(-walk, walk, float(i) / bays)
		if i > 0 and i < bays:
			_beam(m, off, -half_w, half_w, GIRDER_Y + 0.05, -0.15, 0.05, C.rust, 0.62, ["top", "bottom", "ends"])
			_beam(m, off, -half_w, half_w, GIRDER_Y, GIRDER_Y + 0.05, 0.3, C.rust, 0.7, ["ends"])
		if i == bays:
			break
		var next: float = lerpf(-walk, walk, float(i + 1) / bays)
		var seg: int = 4 if lod == 0 else 1
		for j in seg:   # a jack arch: springs off the bottom flanges, its crown just under the road
			var q: Array = []
			for e: float in [float(j) / seg, float(j + 1) / seg]:
				var y: float = GIRDER_Y + 0.12 + sin(PI * e) * 0.62 if lod == 0 else -0.5
				q.append(Vector2(lerpf(off, next, e), y))
			var a: Vector3 = at(q[0].x, -half_w, q[0].y)
			var b: Vector3 = at(q[1].x, -half_w, q[1].y)
			var run: Vector3 = at(q[0].x, half_w) - at(q[0].x, -half_w)
			var nrm: Vector3 = run.cross(b - a).normalized()
			var mid: float = (float(j) + 0.5) / seg
			# drawn by hand for its UV: courses run along the vault, metres both ways
			m._tri4(a, a + run, b + run, b, nrm if nrm.y < 0.0 else -nrm, Vector2(0, j * 0.5), Vector2(run.length(), j * 0.5 + 0.5), C.brick, lerpf(0.75, 0.5, sin(PI * mid)))


## Sooty brick abutments over the cut's concrete walls, granite pilasters at their ends, and the
## granite seats the girders stand on. Soot thickens upward, where the smoke hung.
func _abutments(m: MassMesh, lod: int) -> void:
	for side: float in [-1.0, 1.0]:
		var x0: float = at(-(walk + 0.4), side * half_w).x
		var x1: float = at(walk + 0.4, side * half_w).x
		var lo: float = minf(x0, x1)
		var hi: float = maxf(x0, x1)
		var z: float = side * (half_w - 0.08)
		var f := Vector3(0, 0, -side)
		var bands: Array = [floor_y, floor_y + 1.6, floor_y + 3.2, SEAT_Y] if lod == 0 else [floor_y, SEAT_Y]
		for i in bands.size() - 1:
			m.rect(Vector3(0, 0, z), Vector3.RIGHT, UP, f, lo, hi, bands[i], bands[i + 1], C.brick, [0.95, 0.8, 0.62][i])
		m.rect(Vector3(0, 0, side * (half_w - 0.03)), Vector3.RIGHT, UP, f, lo, hi, GIRDER_Y - 0.05, -0.06, C.brick, 0.45)   # behind the girders' ends
		var back: float = side * (half_w - 0.02)
		m.box(Vector3(lo, SEAT_Y, minf(back, side * (half_w - 0.34))), Vector3(hi, GIRDER_Y - 0.05, maxf(back, side * (half_w - 0.34))), C.granite, [], 0.75)
		for x: float in [lo, hi - 0.7]:
			m.box(Vector3(x, floor_y, minf(back, side * (half_w - 0.2))), Vector3(x + 0.7, SEAT_Y, maxf(back, side * (half_w - 0.2))), C.granite, ["-y"], 0.8)
	if lod > 0:
		return
	var l: Vector3 = lamp_at()   # its housing, and the cage round the glass
	LandmarkKit.member(m, l - Vector3(0, 0, 0.3), l - Vector3(0, 0, 0.01), 0.24, C.iron, 0.8)
	for x: float in [-0.14, 0.0, 0.14]:
		m.tube([l + Vector3(x, -0.15, -0.02), l + Vector3(x, -0.08, 0.14), l + Vector3(x, 0.08, 0.14), l + Vector3(x, 0.15, -0.02)], [0.01, 0.01, 0.01, 0.01], C.iron, false, 1.0, 4)


## Steel plates over the expansion joints, wall line to wall line: across the road, up the curb
## and across both sidewalks.
func _joints(m: MassMesh, curb_h: float, road_y: float) -> void:
	for q: Array in _joint_quads(curb_h, road_y):
		m._tri4(q[0], q[1], q[2], q[3], UP, Vector2.ZERO, Vector2((q[0] as Vector3).distance_to(q[1]), JOINT_W), C.joint, 0.7)
	for side: float in [-1.0, 1.0]:
		for k: float in [-1.0, 1.0]:   # the plate turns up the curb
			var a: Vector3 = at(k * (road - 0.015), side * (half_w + 0.1), road_y)
			var b: Vector3 = at(k * (road - 0.015), side * (half_w + 0.1 + JOINT_W), road_y)
			var h: Vector3 = UP * (curb_h - road_y + 0.02)
			m.quad(a, b, b + h, a + h, Vector3(-k * v.x, 0, -k * v.y), C.joint, 0.6)


func _joint_quads(curb_h: float, road_y: float) -> Array:
	var out: Array = []
	for side: float in [-1.0, 1.0]:
		var t0: float = side * (half_w + 0.1)
		var t1: float = side * (half_w + 0.1 + JOINT_W)
		for r: Array in [[-walk, -road, curb_h + 0.02], [-road, road, road_y + 0.02], [road, walk, curb_h + 0.02]]:
			out.append([at(r[0], t0, r[2]), at(r[1], t0, r[2]), at(r[1], t1, r[2]), at(r[0], t1, r[2])])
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


## Past MID_M: the two plates and one dark soffit.
func _far(m: MassMesh, curb_h: float) -> void:
	for side: float in [-1.0, 1.0]:
		_beam(m, side * (walk + 0.16), -half_w - 0.6, half_w + 0.6, GIRDER_Y, curb_h + PARAPET_M, 0.3, C.plate)
	var a: Vector3 = at(-walk, -half_w, GIRDER_Y + 0.1)
	var b: Vector3 = at(walk, -half_w, GIRDER_Y + 0.1)
	m.quad(a, b, at(walk, half_w, GIRDER_Y + 0.1), at(-walk, half_w, GIRDER_Y + 0.1), -UP, C.brick, 0.45)
