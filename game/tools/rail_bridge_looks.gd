extends RefCounted
## What sets each Rail Cut bridge (tools/rail_bridge.gd) apart, so a player learns which is which from
## the street and from the tracks. One family (riveted steel, sooty brick, granite), eight parapets:
##   plate     riveted plate girder               lattice   oxblood riveted lattice, see-through
##   avenue    black girder, globe lamps          bow       blue bowstring truss, arching over head height
##   stone     granite wall on a masonry arch     balusters 1930s cast concrete balustrade
##   cage      brown plate under a fence that curls in overhead     brick     brick parapet in panels
## Everything is drawn between t0 and t1 metres across the cut, along the bridge's side edge.

## plate and flange cells, how high the parapet stops you (m above the curb), and the deck's soffit.
const LOOKS: Dictionary = {
	"plate": {"plate": 0, "flange": 1, "h": 1.1},
	"lattice": {"plate": 8, "flange": 9, "h": 1.25},
	"avenue": {"plate": 13, "flange": 13, "h": 1.15},
	"bow": {"plate": 10, "flange": 11, "h": 1.1},
	"stone": {"plate": 4, "flange": 4, "h": 1.15, "arch": true},
	"balusters": {"plate": 14, "flange": 14, "h": 1.1, "soffit": 14},
	"cage": {"plate": 15, "flange": 15, "h": 2.5},
	"brick": {"plate": 15, "flange": 15, "h": 1.15},
}
const SIGNS: Array[String] = ["res://assets/textures/bridge_signs_a.png", "res://assets/textures/bridge_signs_b.png"]   ## four plates each
const SIGN_M := Vector2(3.2, 0.8)
const RUST: int = 2
const GRANITE: int = 4
const BRICK: int = 3
const IRON: int = 12
const CONCRETE: int = 14
const UP := Vector3.UP
## The stone bridge's arch: where it springs from the walls and its crown, under the street.
const SPRING_Y: float = -3.3
const CROWN_Y: float = -0.85

static var _sign_mats: Dictionary = {}


static func parapet(m: MassMesh, br: RefCounted, side: float, t0: float, t1: float, curb_h: float, lod: int) -> void:
	var off: float = side * (br.walk + 0.16)
	var look: Dictionary = LOOKS[br.look]
	var top: float = curb_h + float(look.h)
	var length: float = br.at(off, t0).distance_to(br.at(off, t1))
	var p := func(k: float, y: float) -> Vector3: return br.at(off, lerpf(t0, t1, k), y)
	match String(br.look):
		"plate", "avenue":
			_plate(m, br, side, t0, t1, curb_h, top, lod)
			if br.look == "avenue":
				br._beam(m, off, t0, t1, top + 0.06, top + 0.1, 0.4, IRON)
		"lattice":
			br._beam(m, off, t0, t1, br.GIRDER_Y, curb_h + 0.12, 0.08, look.plate, 1.0, ["top", "bottom"])
			for y: float in [curb_h + 0.12, top - 0.08]:
				br._beam(m, off, t0, t1, y, y + 0.1, 0.22, look.flange)
			var bays: int = maxi(roundi(length / 1.2), 1)
			for i in bays + 1:
				LandmarkKit.member(m, p.call(float(i) / bays, curb_h + 0.2), p.call(float(i) / bays, top - 0.08), 0.08, look.flange)
			for i in bays:   # flat bars crossing, a rivet plate where they meet
				var a: float = float(i) / bays
				var b: float = float(i + 1) / bays
				LandmarkKit.member(m, p.call(a, curb_h + 0.2), p.call(b, top - 0.06), 0.055, look.flange, 0.95)
				if lod == 0:
					LandmarkKit.member(m, p.call(a, top - 0.06), p.call(b, curb_h + 0.2), 0.055, look.flange, 0.85)
					br._beam(m, off, lerpf(t0, t1, (a + b) * 0.5) - 0.06, lerpf(t0, t1, (a + b) * 0.5) + 0.06, (curb_h + top) * 0.5 - 0.02, (curb_h + top) * 0.5 + 0.12, 0.08, look.flange)
		"bow":
			br._beam(m, off, t0, t1, br.GIRDER_Y, curb_h + 0.1, 0.08, look.plate, 1.0, ["top", "bottom"])
			br._beam(m, off, t0, t1, curb_h + 0.1, curb_h + 0.28, 0.3, look.flange)
			var n: int = maxi(roundi(length / 2.1), 4)
			var rise: float = clampf(length * 0.13, 1.3, 2.3)
			var y := func(i: int) -> float: return curb_h + 0.75 + rise * sin(PI * float(i) / n)
			for i in n:
				LandmarkKit.member(m, p.call(float(i) / n, y.call(i)), p.call(float(i + 1) / n, y.call(i + 1)), 0.26, look.flange)
				var up: bool = i < n / 2   # the diagonals lean to midspan
				LandmarkKit.member(m, p.call(float(i + (0 if up else 1)) / n, y.call(i + (0 if up else 1))), p.call(float(i + (1 if up else 0)) / n, curb_h + 0.28), 0.1, look.flange, 0.9)
			for i in n + 1:
				LandmarkKit.member(m, p.call(float(i) / n, curb_h + 0.2), p.call(float(i) / n, y.call(i)), 0.16, look.flange, 0.95)
			for h: float in ([0.5, 0.8, 1.1] if lod == 0 else [1.1]):   # the sidewalk's own rail, inside the truss
				br._beam(m, off - side * 0.1, t0, t1, curb_h + h - 0.03, curb_h + h + 0.03, 0.06, look.flange)
		"stone":
			br._beam(m, off, t0, t1, -0.2, top - 0.14, 0.36, GRANITE, 0.92, ["bottom"])
			br._beam(m, off, t0, t1, top - 0.14, top + 0.04, 0.52, GRANITE)
			br._beam(m, off + side * 0.2, t0, t1, -0.06, 0.1, 0.16, GRANITE, 1.0)   # string course at the street's level
		"balusters":
			br._beam(m, off, t0, t1, br.GIRDER_Y, curb_h + 0.22, 0.3, CONCRETE, 0.95)
			br._beam(m, off, t0, t1, top - 0.14, top, 0.36, CONCRETE)
			if lod > 0:
				br._beam(m, off, t0, t1, curb_h + 0.22, top - 0.14, 0.1, CONCRETE, 0.72, ["top", "bottom"])
				return
			var bays: int = maxi(roundi(length / 2.8), 1)
			for i in bays + 1:
				var t: float = lerpf(t0, t1, float(i) / bays)
				br._beam(m, off, t - 0.16, t + 0.16, br.GIRDER_Y, top + 0.05, 0.4, CONCRETE, 1.0, ["bottom"])
			var k: int = int(length / 0.34)
			for i in k:
				var c: Vector3 = p.call((i + 0.5) / k, 0.0)
				m.tube([c + UP * (curb_h + 0.2), c + UP * (curb_h + 0.42), c + UP * (top - 0.12)], [0.06, 0.1, 0.055], CONCRETE, false, 0.95, 4)
		"cage":
			br._beam(m, off, t0, t1, br.GIRDER_Y, curb_h + 0.55, 0.08, look.plate, 1.0, ["top", "bottom"])
			br._beam(m, off, t0, t1, curb_h + 0.55, curb_h + 0.61, 0.3, look.flange, 0.9)
			var inward: Vector3 = Vector3(br.v.x, 0, br.v.y) * -side
			var curl: Array = [UP * (curb_h + 0.6), UP * (curb_h + 1.95), UP * (curb_h + 2.35) + inward * 0.22, UP * (curb_h + 2.6) + inward * 0.62]
			var posts: int = maxi(roundi(length / 2.4), 1)
			for i in posts + 1:
				for j in 3:
					LandmarkKit.member(m, p.call(float(i) / posts, 0.0) + curl[j], p.call(float(i) / posts, 0.0) + curl[j + 1], 0.07, IRON)
			var ends: Array = [p.call(0.0, 0.0), p.call(1.0, 0.0)]
			for j in 4:
				LandmarkKit.member(m, ends[0] + curl[j], ends[1] + curl[j], 0.045, IRON)
			if lod > 0:
				return
			var wires: int = maxi(int(length / 0.3), 1)
			for i in wires:   # pickets up the straight part, then over
				var c: Vector3 = p.call((i + 0.5) / wires, 0.0)
				m.tube([c + curl[0], c + curl[1], c + curl[3]], [0.012, 0.012, 0.012], IRON, false, 1.0, 3)
		"brick":
			br._beam(m, off, t0, t1, br.GIRDER_Y, curb_h + 0.02, 0.1, look.plate, 0.9, ["top", "bottom"])
			br._beam(m, off, t0, t1, curb_h - 0.1, top - 0.1, 0.24, BRICK, 1.0)
			br._beam(m, off, t0, t1, top - 0.1, top + 0.02, 0.46, GRANITE)
			br._beam(m, off, t0, t1, curb_h - 0.1, curb_h + 0.24, 0.36, BRICK, 0.85, ["bottom"])
			var bays: int = maxi(roundi(length / 2.6), 1)
			for i in bays + 1:   # piers, the panels set back between them
				var t: float = lerpf(t0, t1, float(i) / bays)
				br._beam(m, off, t - 0.24, t + 0.24, curb_h - 0.1, top - 0.1, 0.38, BRICK, 1.0, ["top", "bottom"])


## Outer girder from under the deck to the parapet's top, with flanges and stiffeners.
static func _plate(m: MassMesh, br: RefCounted, side: float, t0: float, t1: float, curb_h: float, top: float, lod: int) -> void:
	var off: float = side * (br.walk + 0.16)
	var look: Dictionary = LOOKS[br.look]
	br._beam(m, off, t0, t1, br.GIRDER_Y, top, 0.08, look.plate, 1.0, ["top", "bottom"])
	br._beam(m, off, t0, t1, top, top + 0.06, 0.34, look.flange, 1.0)
	if lod > 0:
		return
	var k: int = roundi(br.at(off, t0).distance_to(br.at(off, t1)) / 1.3)
	for i in range(1, k):   # stiffening angles down both faces of the web
		var tt: float = lerpf(t0, t1, float(i) / k)
		for f: float in [-1.0, 1.0]:
			var y0: float = curb_h if f == -side else br.GIRDER_Y
			if f == side and absf(tt) > br.half_w - 0.1:
				continue   # behind the abutment's line the outer face is in the ground
			br._beam(m, off + f * 0.09, tt - 0.04, tt + 0.04, y0, top, 0.1, look.flange, 0.92, ["top", "bottom"])


## The stone bridge's arch from wall to wall: barrel, and both faces with their ring of voussoirs.
static func arch(m: MassMesh, br: RefCounted, lod: int) -> void:
	var seg: int = [14, 8, 4][lod]
	var y := func(i: int) -> float:
		var k: float = 2.0 * i / seg - 1.0
		return SPRING_Y + (CROWN_Y - SPRING_Y) * sqrt(maxf(1.0 - k * k, 0.0))
	var w: float = br.walk + 0.34
	for i in seg:
		var t0: float = lerpf(-br.half_w, br.half_w, float(i) / seg)
		var t1: float = lerpf(-br.half_w, br.half_w, float(i + 1) / seg)
		var a: Vector3 = br.at(-w, t0, y.call(i))
		var b: Vector3 = br.at(-w, t1, y.call(i + 1))
		var c: Vector3 = br.at(w, t1, y.call(i + 1))
		var d: Vector3 = br.at(w, t0, y.call(i))
		var n: Vector3 = (b - a).cross(d - a).normalized()
		var run := Vector2(a.distance_to(d), a.distance_to(b))
		m._tri4(a, d, c, b, n if n.y < 0.0 else -n, Vector2(0, i * run.y), Vector2(run.x, (i + 1) * run.y), BRICK, 0.6)
		for side: float in [-1.0, 1.0]:
			var out := Vector3(br.v.x, 0, br.v.y) * side
			var lo0: Vector3 = br.at(side * w, t0, y.call(i))
			var lo1: Vector3 = br.at(side * w, t1, y.call(i + 1))
			m.quad(lo0, lo1, Vector3(lo1.x, 0.0, lo1.z), Vector3(lo0.x, 0.0, lo0.z), out, GRANITE, 0.72)
			if lod < 2:   # the ring, proud of the wall, every other stone a shade lighter
				var r: Vector3 = UP * 0.46
				m.quad(lo0 + out * 0.05, lo1 + out * 0.05, lo1 + r + out * 0.05, lo0 + r + out * 0.05, out, GRANITE, 1.0 if i % 2 == 0 else 0.84)


## The posts at a parapet's two ends on the banks, in the bridge's own manner. Returns where a lamp
## glows on top, or INF.
static func post(m: MassMesh, br: RefCounted, p: Vector3, curb_h: float) -> Vector3:
	var top: float = curb_h + 1.1
	var cell: int = GRANITE
	var half: float = 0.3
	match String(br.look):
		"stone":
			half = 0.42
			top += 0.25
		"balusters":
			cell = CONCRETE
			half = 0.34
			top += 0.2
		"brick":
			cell = BRICK
			half = 0.34
			top += 0.15
		"bow", "lattice", "cage":
			top -= 0.1
	m.box(p + Vector3(-half, -0.1, -half), p + Vector3(half, top + 0.12, half), cell, ["-y"], 1.0)
	var cap: int = CONCRETE if cell == CONCRETE else GRANITE
	m.box(p + Vector3(-half - 0.06, top + 0.12, -half - 0.06), p + Vector3(half + 0.06, top + 0.24, half + 0.06), cap, [], 0.92)
	if br.look == "balusters":   # a stepped block, the 1930s touch
		m.box(p + Vector3(-0.22, top + 0.24, -0.22), p + Vector3(0.22, top + 0.5, 0.22), cap, ["-y"], 1.0)
	if br.look != "avenue":
		return Vector3.INF
	var foot: Vector3 = p + UP * (top + 0.24)
	m.tube([foot, foot + UP * 0.25, foot + UP * 0.3, foot + UP * 1.7, foot + UP * 1.8], [0.14, 0.11, 0.06, 0.045, 0.1], IRON, true, 1.0, 6)
	return foot + UP * 1.98


## The girders on their seats and brick jack arches springing between them; on the concrete bridge,
## cast beams and a flat slab.
static func deck(m: MassMesh, br: RefCounted, lod: int) -> void:
	var cell: int = LOOKS[br.look].get("soffit", RUST)
	var cast: bool = cell != RUST
	var bays: int = maxi(roundi(br.walk * 2.0 / br.GIRDER_M), 2)
	for i in bays + 1:
		var off: float = lerpf(-br.walk, br.walk, float(i) / bays)
		if i > 0 and i < bays:
			for span: Vector2 in br._spans(off):
				br._beam(m, off, span.x, span.y, br.GIRDER_Y + 0.05, -0.15, 0.34 if cast else 0.05, cell, 0.62, ["top", "bottom", "ends"])
				br._beam(m, off, span.x, span.y, br.GIRDER_Y, br.GIRDER_Y + 0.05, 0.34 if cast else 0.3, cell, 0.7, ["ends"])
		if i == bays:
			break
		var next: float = lerpf(-br.walk, br.walk, float(i + 1) / bays)
		var seg: int = 4 if lod == 0 and not cast else 1
		for span: Vector2 in br._spans((off + next) * 0.5):
			for j in seg:   # a jack arch: springs off the bottom flanges, its crown just under the road
				var q: Array = []
				for e: float in [float(j) / seg, float(j + 1) / seg]:
					var y: float = br.GIRDER_Y + 0.12 + sin(PI * e) * 0.62 if lod == 0 and not cast else -0.5
					q.append(Vector2(lerpf(off, next, e), y))
				var a: Vector3 = br.at(q[0].x, span.x, q[0].y)
				var b: Vector3 = br.at(q[1].x, span.x, q[1].y)
				var run: Vector3 = br.at(q[0].x, span.y) - br.at(q[0].x, span.x)
				var nrm: Vector3 = run.cross(b - a).normalized()
				var mid: float = (float(j) + 0.5) / seg
				# drawn by hand for its UV: courses run along the vault, metres both ways
				m._tri4(a, a + run, b + run, b, nrm if nrm.y < 0.0 else -nrm, Vector2(0, j * 0.5), Vector2(run.length(), j * 0.5 + 0.5),
					BRICK if not cast else cell, lerpf(0.75, 0.5, sin(PI * mid)))


## The name plates, hung on both sides where they read from the tracks.
static func name_plates(root: Node3D, br: RefCounted) -> void:
	if br.number < 1:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hung: int = 0
	var need: float = SIGN_M.x * 0.5 * br.u.y + 0.2   # half the plate, measured across the cut
	for side: float in [-1.0, 1.0]:
		for run: Vector2 in br.runs(side):
			var lo: float = maxf(run.x, -br.half_w) + need
			var hi: float = minf(run.y, br.half_w) - need
			if lo > hi:
				continue
			var out := Vector3(br.v.x, 0, br.v.y) * side
			var right: Vector3 = UP.cross(out)
			var c: Vector3 = br.at(side * (br.walk + 0.42), clampf(0.0, lo, hi), -0.43)
			var q: Array = []
			for k: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]:   # clockwise from the front
				q.append([c + right * (k.x - 0.5) * SIGN_M.x + UP * (k.y - 0.5) * SIGN_M.y, Vector2(k.x, ((br.number - 1) % 4 + 1 - k.y) / 4.0)])
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(out)
				st.set_uv(q[i][1])
				st.add_vertex(q[i][0])
			hung += 1
			break
	if hung == 0:
		return
	var sheet: int = (br.number - 1) / 4
	if not _sign_mats.has(sheet):
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load(SIGNS[sheet])
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		mat.roughness = 1.0
		mat.metallic_specular = 0.0
		_sign_mats[sheet] = mat
	var mi := MeshInstance3D.new()
	mi.name = "name_plates"
	mi.mesh = st.commit()
	mi.material_override = _sign_mats[sheet]
	mi.visibility_range_end = br.MID_M
	root.add_child(mi)
