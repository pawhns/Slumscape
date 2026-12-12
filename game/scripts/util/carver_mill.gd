class_name CarverMill
extends RefCounted
## The Carver Woolen Mill (Ironside; 01_world.md: the mill closed in 1992): the landmark to the west
## of Mercer Flats (developer 2026-12-12: tall monuments to steer by). A New England woollen mill:
## a long four-storey brick block with a string course at each floor and tall windows (dead now,
## some boarded), a stair tower with a belfry and a hipped roof over the middle of the front, a
## weaving shed behind with a sawtooth roof glazed to the north, a wooden water tank on the roof, and
## the boiler-house chimney, 56 m of tapering brick with CARVER painted down two faces and a red
## lamp on top. Local space: the front faces +z, origin at the lot's centre, y up from grade.
## Sized for its lot (places_v2.csv: 166 x 55 m).

const CELL: Dictionary = HouseMass.CELL
const BLOCK: Vector3 = Vector3(110.0, 15.2, 20.0)   ## length, height to the roof, depth
const FLOOR_M: float = 3.8
const STACK_H: float = 56.0
const STACK_BASE: float = 5.0
const STACK_TOP: float = 3.2

static var _paint: ShaderMaterial


static func build(spec: Dictionary = {}) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1992))
	var root := Node3D.new()
	root.name = "carver_mill"
	var body := StaticBody3D.new()
	body.name = "StaticBody3D"
	root.add_child(body)
	var m := MassMesh.new()
	var paint := SurfaceTool.new()
	paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z0: float = 7.0
	var z1: float = z0 + BLOCK.z
	var hx: float = BLOCK.x * 0.5
	_block(m, rng, Vector3(-hx, 0, z0), Vector3(hx, BLOCK.y, z1))
	HouseMass._box(body, Vector3(BLOCK.x, BLOCK.y + 1.0, BLOCK.z), Vector3(0, (BLOCK.y + 1.0) * 0.5, (z0 + z1) * 0.5))
	_tower(m, body, Vector3(0, 0, z1))
	_shed(m, body, Vector3(-30.0, 0, -24.6), Vector3(30.0, 6.0, z0))
	_tank(m, Vector3(-32.0, BLOCK.y, z0 + 10.0))
	_stack(m, paint, body, Vector3(48.0, 0, -12.0))
	LandmarkKit.weather(m, 0, 0.0, 2.5, STACK_H - 16.0, STACK_H)
	var mi := MeshInstance3D.new()
	mi.name = "mill"
	mi.mesh = m.commit(LandmarkKit.material())
	root.add_child(mi)
	var pm := MeshInstance3D.new()
	pm.name = "mill_paint"
	pm.mesh = paint.commit()
	pm.material_override = SideDetail.material()
	pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pm)
	LandmarkKit.beacons(root, [Vector3(48.0, STACK_H + 0.8, -12.0)], 1.0)
	# the watchman's lamps: sodium wall packs over the tower door and the east loading doors, so the
	# mill keeps a few warm points at night though it has been dark inside since 1992
	LandmarkKit.lamps(root, [Vector3(0, 4.2, z1 + 2.62), Vector3(BLOCK.x * 0.5 + 0.12, 3.6, (z0 + z1) * 0.5 - 2.0)],
		[Vector3.BACK, Vector3.RIGHT], 0.5, LandmarkKit.SODIUM, "wall_packs")
	root.set_meta("height_m", STACK_H)
	return root


## The main block: brick walls between pilasters, a granite water table, deep-set windows with
## granite sills and brick arches over them (dead now: broken panes, some boarded), a corbelled
## cornice under the parapet, a clerestory monitor along the roof, a stack of loading doors and a
## hoist beam on the east gable. Walls carry their top in the window id, so rain streaks run down.
static func _block(m: MassMesh, rng: RandomNumberGenerator, lo: Vector3, hi: Vector3) -> void:
	var brick: int = CELL.brick_red
	var top: float = hi.y + 1.0
	m.box(Vector3(lo.x - 0.1, top, lo.z - 0.1), Vector3(hi.x + 0.1, top + 0.2, hi.z + 0.1), CELL.coping)
	m.box(Vector3(lo.x + 0.4, hi.y + 0.1, lo.z + 0.4), Vector3(hi.x - 0.4, hi.y + 0.2, hi.z - 0.4), CELL.roof_paper, ["-y"])
	var faces: Array = [   # origin, right, outward, width
		[Vector3(lo.x, 0, hi.z), Vector3.RIGHT, Vector3.BACK, hi.x - lo.x],
		[Vector3(hi.x, 0, lo.z), Vector3.LEFT, Vector3.FORWARD, hi.x - lo.x],
		[Vector3(hi.x, 0, hi.z), Vector3.FORWARD, Vector3.RIGHT, hi.z - lo.z],
		[Vector3(lo.x, 0, lo.z), Vector3.BACK, Vector3.LEFT, hi.z - lo.z]]
	for f: Array in faces:
		var o: Vector3 = f[0]
		var r: Vector3 = f[1]
		var n: Vector3 = f[2]
		var w: float = f[3]
		var bays: int = int(w / 3.2)
		var step: float = w / bays
		var gable_doors: bool = n == Vector3.RIGHT
		var holes: Array = []
		var wins: Array = []   # [u0, u1, v0, v1, kind]
		for b in bays:
			var c: float = (b + 0.5) * step
			if absf(o.x + r.x * c) < 5.5 and n == Vector3.BACK:
				continue   # behind the stair tower
			for fl in 4:
				var y0: float = fl * FLOOR_M + 1.2
				if gable_doors and b == bays / 2:
					# loading doors, one per floor, plank doors flush with the wall
					wins.append([c - 1.0, c + 1.0, fl * FLOOR_M + 0.9, fl * FLOOR_M + 3.4, "door"])
				else:
					var k: String = "boarded" if rng.randf() < 0.22 else "glass"
					wins.append([c - 0.7, c + 0.7, y0, y0 + 2.4, k])
				var wv: Array = wins[-1]
				holes.append(Rect2(wv[0], wv[2], wv[1] - wv[0], wv[3] - wv[2]))
		m.wall(o, r, Vector3.UP, n, 0.0, w, 0.0, top, brick, holes, 1.0, top)
		for wv: Array in wins:
			_window(m, rng, o, r, n, wv)
		# the water table: granite, proud of the brick, along the foot
		m.slab(o, r, Vector3.UP, n, -0.12, w + 0.12, 0.0, 0.9, 0.0, 0.12, CELL.coping, 0.85)
		# pilasters at every bay line, from the water table to the cornice
		for b in bays + 1:
			var u: float = b * step
			if absf(o.x + r.x * u) < 4.0 and n == Vector3.BACK:
				continue
			m.slab(o, r, Vector3.UP, n, u - 0.35, u + 0.35, 0.9, hi.y + 0.3, 0.0, 0.22, brick, 0.95)
		# the corbel table: brick blocks stepping out under a projecting band, then the parapet
		var cu: float = 0.3
		while cu < w - 0.3:
			m.slab(o, r, Vector3.UP, n, cu - 0.18, cu + 0.18, hi.y - 0.2, hi.y + 0.3, 0.0, 0.3, brick, 0.9)
			cu += 0.9
		m.slab(o, r, Vector3.UP, n, -0.3, w + 0.3, hi.y + 0.3, hi.y + 0.6, 0.0, 0.42, brick, 0.85)
		m.slab(o, r, Vector3.UP, n, -0.3, w + 0.3, hi.y + 0.6, hi.y + 0.7, 0.0, 0.48, CELL.coping, 0.9)
		if gable_doors:   # the hoist beam over the loading doors
			var hu: float = (bays / 2 + 0.5) * step
			var hp: Vector3 = o + r * hu + Vector3.UP * (4 * FLOOR_M + 0.2)
			LandmarkKit.member(m, hp, hp + n * 1.6, 0.3, CELL.iron)
			m.pipe(hp + n * 1.4, hp + n * 1.4 + Vector3.DOWN * 0.8, 0.12, CELL.iron, true)
	_monitor(m, rng, lo, hi)


## One window opening in a wall face: brick reveals 0.35 m deep, a painted sash frame at the back
## with twelve panes (some broken out), or plywood, or plank loading doors; a granite sill and a
## brick arch over it.
static func _window(m: MassMesh, rng: RandomNumberGenerator, o: Vector3, r: Vector3, n: Vector3, wv: Array) -> void:
	var u0: float = wv[0]
	var u1: float = wv[1]
	var v0: float = wv[2]
	var v1: float = wv[3]
	var kind: String = wv[4]
	var d: float = 0.35 if kind != "door" else 0.12
	var up := Vector3.UP
	m.rect(o + r * u0, n, up, r, -d, 0.0, v0, v1, CELL.brick_red, 0.7)
	m.rect(o + r * u1, -n, up, -r, 0.0, d, v0, v1, CELL.brick_red, 0.7)
	m.rect(o + up * v1, r, -n, -up, u0, u1, 0.0, d, CELL.brick_red, 0.5)
	m.rect(o + up * v0, r, n, up, u0, u1, -d, 0.0, CELL.coping, 0.8)
	if kind == "door":
		m.tint = Color(0.55, 0.42, 0.34)
		m.rect(o, r, up, n, u0, u1, v0, v1, CELL.back_door, 0.85, 0.0, -d)
		m.tint = Color.WHITE
		m.slab(o, r, up, n, u0 - 0.2, u1 + 0.2, v1, v1 + 0.3, 0.0, 0.05, CELL.iron, 0.8)   # the steel lintel
		return
	if kind == "boarded":
		m.rect(o, r, up, n, u0, u1, v0, v1, CELL.back_door, 0.8, 0.0, -d + 0.05)
	else:
		# the sash frame, then the panes standing just in front of it with the bars showing between
		m.tint = Color(0.42, 0.46, 0.4)   # old mill green, gone grey
		m.rect(o, r, up, n, u0, u1, v0, v1, CELL.trim, 0.8, 0.0, -d)
		m.tint = Color.WHITE
		var cols: int = 3
		var rows: int = 4
		var pw: float = (u1 - u0) / cols
		var ph: float = (v1 - v0) / rows
		for i in cols:
			for j in rows:
				var broken: bool = rng.randf() < 0.18
				var g: float = rng.randf_range(0.0, 1.0)
				# intact panes catch the sky in grey-blues; broken ones show the black floor inside
				m.tint = Color(0.12, 0.12, 0.13) if broken else Color(0.38 + 0.2 * g, 0.46 + 0.2 * g, 0.54 + 0.18 * g)
				m.rect(o, r, up, n, u0 + i * pw + 0.04, u0 + (i + 1) * pw - 0.04, v0 + j * ph + 0.04, v0 + (j + 1) * ph - 0.04,
					CELL.tar, 1.0, 0.0, -d + 0.02)
		m.tint = Color.WHITE
	# the granite sill, and the arch: a soldier course over the opening with a raised crown
	m.slab(o, r, up, n, u0 - 0.12, u1 + 0.12, v0 - 0.16, v0, 0.0, 0.1, CELL.coping, 0.9)
	m.slab(o, r, up, n, u0 - 0.18, u1 + 0.18, v1, v1 + 0.32, 0.0, 0.05, CELL.lintel, 0.85)
	m.slab(o, r, up, n, u0 + 0.25, u1 - 0.25, v1 + 0.32, v1 + 0.42, 0.0, 0.05, CELL.lintel, 0.85)


## The clerestory monitor down the middle of the roof: a long raised box with a band of small
## windows on each side and its own coping, the way mills lit their top floor.
static func _monitor(m: MassMesh, rng: RandomNumberGenerator, lo: Vector3, hi: Vector3) -> void:
	var cz: float = (lo.z + hi.z) * 0.5
	var a := Vector3(lo.x + 6.0, hi.y + 0.2, cz - 3.0)
	var b := Vector3(hi.x - 6.0, hi.y + 2.4, cz + 3.0)
	m.box(a, b, CELL.brick_sooty, ["-y"])
	m.box(Vector3(a.x - 0.2, b.y, a.z - 0.3), Vector3(b.x + 0.2, b.y + 0.25, b.z + 0.3), CELL.coping)
	for z: float in [a.z - 0.01, b.z + 0.01]:
		var nz: float = signf(z - cz)
		var x: float = a.x + 1.0
		while x < b.x - 1.6:
			var g: float = rng.randf()
			m.tint = Color(0.1, 0.1, 0.1) if g < 0.2 else Color(0.4 + 0.2 * g, 0.48 + 0.2 * g, 0.56 + 0.15 * g)
			m.rect(Vector3(0, 0, z), Vector3.RIGHT * nz, Vector3.UP, Vector3(0, 0, nz), x if nz > 0.0 else -(x + 1.1),
				x + 1.1 if nz > 0.0 else -x, hi.y + 0.9, hi.y + 1.9, CELL.tar, 1.0)
			m.tint = Color.WHITE
			x += 1.6


## The stair tower: square, proud of the front, up past the roof to a belfry and a hipped roof.
static func _tower(m: MassMesh, body: StaticBody3D, front: Vector3) -> void:
	var h: float = 26.0
	var lo := Vector3(-4.5, 0, front.z - 1.0)
	var hi := Vector3(4.5, h, front.z + 2.5)
	var tf: Array = [[Vector3(lo.x, 0, hi.z), Vector3.RIGHT, Vector3.BACK, hi.x - lo.x],
		[Vector3(hi.x, 0, hi.z), Vector3.FORWARD, Vector3.RIGHT, hi.z - lo.z],
		[Vector3(lo.x, 0, lo.z), Vector3.BACK, Vector3.LEFT, hi.z - lo.z],
		[Vector3(hi.x, 0, lo.z), Vector3.LEFT, Vector3.FORWARD, hi.x - lo.x]]
	for f: Array in tf:
		var o: Vector3 = f[0]
		var r: Vector3 = f[1]
		var n: Vector3 = f[2]
		var w: float = f[3]
		var is_front: bool = n == Vector3.BACK
		var holes: Array = []
		if n != Vector3.FORWARD:
			holes.append(Rect2(w * 0.5 - 1.1, h - 5.0, 2.2, 3.8))      # the belfry's arched opening
			holes.append(Rect2(w * 0.5 - 0.5, 17.0, 1.0, 2.6))         # stair windows, one per landing
			holes.append(Rect2(w * 0.5 - 0.5, 10.5, 1.0, 2.6))
		if is_front:
			holes.append(Rect2(w * 0.5 - 1.5, 0.0, 3.0, 3.6))          # the door
		m.wall(o, r, Vector3.UP, n, 0.0, w, 0.0, h, CELL.brick_red, holes, 1.0, h)
		# corner piers, a granite base, string courses, and a corbel table under the coping
		for u: float in [0.0, w]:
			m.slab(o, r, Vector3.UP, n, u - 0.45, u + 0.45, 0.0, h - 0.6, 0.0, 0.25, CELL.brick_red, 0.95)
		m.slab(o, r, Vector3.UP, n, -0.5, w + 0.5, 0.0, 1.0, 0.0, 0.3, CELL.coping, 0.85)
		for y: float in [9.6, 16.2, h - 6.0]:
			m.slab(o, r, Vector3.UP, n, -0.45, w + 0.45, y, y + 0.25, 0.0, 0.3, CELL.coping, 0.9)
		var cu: float = 0.5
		while cu < w - 0.4:
			m.slab(o, r, Vector3.UP, n, cu - 0.15, cu + 0.15, h - 0.9, h - 0.4, 0.0, 0.32, CELL.brick_red, 0.9)
			cu += 0.7
		m.slab(o, r, Vector3.UP, n, -0.6, w + 0.6, h - 0.4, h, 0.0, 0.45, CELL.coping, 0.9)
		for hr: Rect2 in holes:
			var d: float = 0.5
			var u0: float = hr.position.x
			var u1: float = hr.end.x
			var v0: float = hr.position.y
			var v1: float = hr.end.y
			m.rect(o + r * u0, n, Vector3.UP, r, -d, 0.0, v0, v1, CELL.brick_red, 0.7)
			m.rect(o + r * u1, -n, Vector3.UP, -r, 0.0, d, v0, v1, CELL.brick_red, 0.7)
			m.rect(o + Vector3.UP * v1, r, -n, Vector3.DOWN, u0, u1, 0.0, d, CELL.brick_red, 0.5)
			if v0 > 0.1:
				m.rect(o + Vector3.UP * v0, r, n, Vector3.UP, u0, u1, -d, 0.0, CELL.coping, 0.8)
				m.slab(o, r, Vector3.UP, n, u0 - 0.15, u1 + 0.15, v0 - 0.18, v0, 0.0, 0.12, CELL.coping, 0.9)
			# a brick arch ring round the head: three stepped soldier courses
			m.slab(o, r, Vector3.UP, n, u0 - 0.25, u1 + 0.25, v1, v1 + 0.3, 0.0, 0.06, CELL.lintel, 0.85)
			m.slab(o, r, Vector3.UP, n, u0, u1, v1 + 0.3, v1 + 0.5, 0.0, 0.06, CELL.lintel, 0.85)
			if hr.size.y > 3.5 and v0 > 1.0:
				# belfry louvres: slats sloping down and out, behind the opening
				m.tint = Color(0.5, 0.62, 0.58)
				var ly: float = v0 + 0.2
				while ly < v1 - 0.2:
					var p0: Vector3 = o + r * u0 + Vector3.UP * (ly + 0.22) - n * (d - 0.05)
					m.quad(p0, p0 + r * (u1 - u0), p0 + r * (u1 - u0) + n * 0.3 - Vector3.UP * 0.22, p0 + n * 0.3 - Vector3.UP * 0.22,
						(n + Vector3.UP).normalized(), CELL.flashing, 0.85)
					ly += 0.32
				m.tint = Color(0.08, 0.08, 0.08)
				m.rect(o, r, Vector3.UP, n, u0, u1, v0, v1, CELL.tar, 1.0, 0.0, -d)
				m.tint = Color.WHITE
			elif v0 < 0.1:
				m.tint = Color(0.38, 0.3, 0.26)
				m.rect(o, r, Vector3.UP, n, u0, u1, v0, v1, CELL.back_door, 0.85, 0.0, -d)
				m.tint = Color.WHITE
			else:
				m.tint = Color(0.45, 0.52, 0.58)
				m.rect(o, r, Vector3.UP, n, u0, u1, v0, v1, CELL.tar, 1.0, 0.0, -d + 0.04)
				m.tint = Color.WHITE
	m.box(Vector3(lo.x - 0.6, h, lo.z - 0.6), Vector3(hi.x + 0.6, h + 0.4, hi.z + 0.6), CELL.coping)
	# the hipped roof: four slopes to a point, verdigris copper, and a flagpole
	m.tint = Color(0.62, 0.86, 0.78)
	var a := Vector3(0, h + 5.0, (lo.z + hi.z) * 0.5)
	var e: Array = [Vector3(lo.x - 0.7, h + 0.4, lo.z - 0.7), Vector3(hi.x + 0.7, h + 0.4, lo.z - 0.7),
		Vector3(hi.x + 0.7, h + 0.4, hi.z + 0.7), Vector3(lo.x - 0.7, h + 0.4, hi.z + 0.7)]
	for k in 4:
		var p0: Vector3 = e[k]
		var p1: Vector3 = e[(k + 1) % 4]
		var n: Vector3 = (p1 - p0).cross(a - p0).normalized()
		if n.y < 0.0:
			n = -n
		m._tri(p0, p1, a, n, CELL.flashing, 1.0)
	m.tint = Color.WHITE
	m.pipe(a, a + Vector3.UP * 4.0, 0.05, CELL.iron, true)
	m.box(Vector3(-0.15, h + 3.4, a.z - 0.15), Vector3(0.15, h + 5.6, a.z + 0.15), CELL.iron, [], 0.8)   # the weathervane's post
	m.tint = Color(0.62, 0.86, 0.78)
	m.quad(a + Vector3(0, 2.6, 0), a + Vector3(1.2, 2.6, 0), a + Vector3(1.2, 3.2, 0), a + Vector3(0, 3.2, 0), Vector3.BACK, CELL.flashing)
	m.tint = Color.WHITE
	HouseMass._box(body, hi - lo, (lo + hi) * 0.5)


## The weaving shed: low brick walls and a sawtooth roof, each tooth's steep face glazed.
static func _shed(m: MassMesh, body: StaticBody3D, lo: Vector3, hi: Vector3) -> void:
	m.box(lo, hi, CELL.brick_sooty, ["-y", "+y"])
	var teeth: int = 6
	var d: float = (hi.z - lo.z) / teeth
	for k in teeth:
		var za: float = lo.z + k * d
		var zb: float = za + d
		var top: float = hi.y + 3.2
		# the long slope from the eave up to the ridge, roofing paper; the steep glazed face back down
		var s0 := Vector3(lo.x, hi.y, zb)
		var s1 := Vector3(hi.x, hi.y, zb)
		var r0 := Vector3(lo.x, top, za + 0.6)
		var r1 := Vector3(hi.x, top, za + 0.6)
		var sn: Vector3 = Vector3.RIGHT.cross(r0 - s0).normalized()
		if sn.y < 0.0:
			sn = -sn
		m.quad(s0, s1, r1, r0, sn, CELL.roof_paper)
		m.tint = Color(0.5, 0.58, 0.64)
		m.quad(Vector3(lo.x, hi.y, za), Vector3(hi.x, hi.y, za), r1, r0, Vector3(0, 0.2, -1).normalized(), CELL.tar, 0.8)
		m.tint = Color.WHITE
		for x: float in [lo.x, hi.x]:   # the gable ends' triangles
			m._tri(Vector3(x, hi.y, za), Vector3(x, hi.y, zb), Vector3(x, top, za + 0.6), Vector3(signf(x), 0, 0), CELL.brick_sooty, 0.9)
	HouseMass._box(body, hi - lo + Vector3(0, 3.2, 0), (lo + hi) * 0.5 + Vector3(0, 1.6, 0))


## A wooden water tank on a steel stand: staves held by iron hoops, a conical roof.
static func _tank(m: MassMesh, base: Vector3) -> void:
	var leg: float = 6.0
	for k in 4:
		var a: float = TAU * (k + 0.5) / 4.0
		var p := base + Vector3(cos(a), 0, sin(a)) * 2.4
		LandmarkKit.member(m, p, p + Vector3.UP * leg, 0.3, CELL.iron)
	m.box(base + Vector3(-3.0, leg, -3.0), base + Vector3(3.0, leg + 0.4, 3.0), CELL.iron, [], 0.8)
	var c: Vector3 = base + Vector3.UP * (leg + 0.4)
	m.tint = Color(0.62, 0.46, 0.34)   # weathered cedar
	m.tube([c, c + Vector3.UP * 4.5], [3.0, 2.9], CELL.flashing, false, 0.9, 16)
	m.tint = Color.WHITE
	for y: float in [0.6, 1.6, 2.6, 3.6]:
		PipeKit.collar(m, c + Vector3.UP * (y - 0.05), c + Vector3.UP * (y + 0.05), 3.0 - y * 0.022, 3.04 - y * 0.022, CELL.iron, 0.8)
	m.tube([c + Vector3.UP * 4.5, c + Vector3.UP * 6.2], [3.15, 0.05], CELL.roof_paper, true, 0.85, 16)


## The boiler-house chimney: a plinth, a tapering square shaft, a corbelled cap; CARVER painted
## down its +z and +x faces.
static func _stack(m: MassMesh, paint: SurfaceTool, body: StaticBody3D, base: Vector3) -> void:
	var b0: float = STACK_BASE * 0.5
	var b1: float = STACK_TOP * 0.5
	m.box(base + Vector3(-b0 - 0.6, 0, -b0 - 0.6), base + Vector3(b0 + 0.6, 4.0, b0 + 0.6), CELL.brick_sooty, ["-y"])
	var y0: float = 4.0
	var hw := func(y: float) -> float: return lerpf(b0, b1, (y - y0) / (STACK_H - 1.2 - y0))
	var top: float = STACK_H - 1.2
	for k in 4:
		var a: float = TAU * k / 4.0
		var n := Vector3(sin(a), 0, cos(a)).snapped(Vector3.ONE)
		var rt: Vector3 = Vector3.UP.cross(n)   # the viewer's right on that face
		var p0: Vector3 = base + n * hw.call(y0) - rt * hw.call(y0) + Vector3.UP * y0
		var p1: Vector3 = base + n * hw.call(y0) + rt * hw.call(y0) + Vector3.UP * y0
		var p2: Vector3 = base + n * b1 + rt * b1 + Vector3.UP * top
		var p3: Vector3 = base + n * b1 - rt * b1 + Vector3.UP * top
		var fn: Vector3 = (p1 - p0).cross(p3 - p0).normalized()
		if fn.dot(n) < 0.0:
			fn = -fn
		m.quad(p0, p1, p2, p3, fn, CELL.brick_sooty)
		if n == Vector3.BACK or n == Vector3.RIGHT:
			_letters(paint, "CARVER", base, n, rt, fn, hw, y0)
	# iron bands every 5 m that hold the shaft together, a caged ladder up its back, the flue's
	# cleanout arch in the plinth
	var by: float = y0 + 3.0
	while by < top - 1.0:
		var bw: float = float(hw.call(by)) + 0.05
		m.box(base + Vector3(-bw, by, -bw), base + Vector3(bw, by + 0.18, bw), CELL.iron, [], 0.75)
		by += 5.0
	var lw: float = float(hw.call(y0))
	LandmarkKit.ladder(m, base + Vector3(0, y0, -lw), top - y0, Vector3.FORWARD, 0.45, true, CELL.iron, Vector3(0, 0, lw - b1))
	m.tint = Color(0.08, 0.08, 0.08)
	m.rect(base + Vector3(0, 0, b0 + 0.6), Vector3.RIGHT, Vector3.UP, Vector3.BACK, -0.8, 0.8, 0.3, 2.4, CELL.tar, 1.0, 0.0, 0.01)
	m.tint = Color.WHITE
	m.slab(base + Vector3(0, 0, b0 + 0.6), Vector3.RIGHT, Vector3.UP, Vector3.BACK, -1.05, 1.05, 2.4, 2.75, 0.0, 0.06, CELL.lintel, 0.85)
	m.slab(base + Vector3(0, 0, b0 + 0.6), Vector3.RIGHT, Vector3.UP, Vector3.BACK, -b0 - 0.75, b0 + 0.75, 3.7, 4.0, 0.0, 0.1, CELL.coping, 0.85)
	# the cap: three corbelled courses and a cast-iron band
	for c in 3:
		var w: float = b1 + 0.12 * (c + 1)
		m.box(base + Vector3(-w, top + c * 0.4, -w), base + Vector3(w, top + c * 0.4 + 0.4, w), CELL.brick_sooty, [], 0.95)
	m.box(base + Vector3(-b1 - 0.1, STACK_H - 0.05, -b1 - 0.1), base + Vector3(b1 + 0.1, STACK_H + 0.1, b1 + 0.1), CELL.iron)
	m.tint = Color(0.25, 0.25, 0.25)
	m.rect(base + Vector3(0, STACK_H + 0.11, 0), Vector3.RIGHT, Vector3.FORWARD, Vector3.UP, -b1 + 0.3, b1 - 0.3, -b1 + 0.3, b1 - 0.3, CELL.tar, 0.3)
	m.tint = Color.WHITE
	HouseMass._box(body, Vector3(STACK_BASE + 1.2, STACK_H, STACK_BASE + 1.2), base + Vector3(0, STACK_H * 0.5, 0))


## Letters painted one under another down a face, from high up, each 2 x 3 m.
static func _letters(paint: SurfaceTool, word: String, base: Vector3, n: Vector3, rt: Vector3, fn: Vector3,
		hw: Callable, y0: float) -> void:
	var letters: Dictionary = SideDetail.index().letters
	var y: float = STACK_H - 8.0
	for ch in word:
		var lh: float = 3.0
		var mid: float = y - lh * 0.5
		var o: Vector3 = base + n * float(hw.call(mid)) + Vector3.UP * (y - lh)
		LandmarkKit.paint_quad(paint, o, rt, Vector3.UP, fn, Rect2(-1.0, 0.0, 2.0, lh), letters[ch], Color(1, 1, 1, 0.35), 0.04)
		y -= lh + 0.6
