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
	_shed(m, body, Vector3(-30.0, 0, -25.0), Vector3(30.0, 6.0, z0))
	_tank(m, Vector3(-32.0, BLOCK.y, z0 + 10.0))
	_stack(m, paint, body, Vector3(48.0, 0, -12.0))
	var mi := MeshInstance3D.new()
	mi.name = "mill"
	mi.mesh = m.commit(HouseMass._material())
	root.add_child(mi)
	var pm := MeshInstance3D.new()
	pm.name = "mill_paint"
	pm.mesh = paint.commit()
	pm.material_override = SideDetail.material()
	pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pm)
	LandmarkKit.beacons(root, [Vector3(48.0, STACK_H + 0.8, -12.0)], 0.7)
	root.set_meta("height_m", STACK_H)
	return root


## The main block: brick walls with dead windows in rows, a string course at every floor, a parapet.
static func _block(m: MassMesh, rng: RandomNumberGenerator, lo: Vector3, hi: Vector3) -> void:
	var brick: int = CELL.brick_red
	m.box(lo, Vector3(hi.x, hi.y + 1.0, hi.z), brick, ["-y"])
	m.box(Vector3(lo.x - 0.1, hi.y + 1.0, lo.z - 0.1), Vector3(hi.x + 0.1, hi.y + 1.2, hi.z + 0.1), CELL.coping)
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
		for fl in 4:
			var y0: float = fl * FLOOR_M + 0.9
			# the string course over each floor's windows
			m.slab(o, r, Vector3.UP, n, 0.0, w, y0 + 2.75, y0 + 2.95, 0.0, 0.08, CELL.lintel, 0.9)
			for b in bays:
				var c: float = (b + 0.5) * step
				if absf(o.x + r.x * c) < 5.5 and n == Vector3.BACK:
					continue   # behind the stair tower
				var boarded: bool = rng.randf() < 0.22
				m.tint = Color.WHITE if boarded else Color(0.42, 0.5, 0.58)
				m.rect(o, r, Vector3.UP, n, c - 0.7, c + 0.7, y0, y0 + 2.6, CELL.back_door if boarded else CELL.tar,
					0.75 if boarded else 0.8, 0.0, 0.012)
				m.tint = Color.WHITE
	m.tint = Color.WHITE


## The stair tower: square, proud of the front, up past the roof to a belfry and a hipped roof.
static func _tower(m: MassMesh, body: StaticBody3D, front: Vector3) -> void:
	var h: float = 26.0
	var lo := Vector3(-4.5, 0, front.z - 1.0)
	var hi := Vector3(4.5, h, front.z + 2.5)
	m.box(lo, hi, CELL.brick_red, ["-y", "+y"])
	m.box(Vector3(lo.x - 0.2, h, lo.z - 0.2), Vector3(hi.x + 0.2, h + 0.4, hi.z + 0.2), CELL.coping)
	# belfry openings, dark, and the door at its foot
	for f: Array in [[Vector3(lo.x, 0, hi.z), Vector3.RIGHT, Vector3.BACK, hi.x - lo.x],
			[Vector3(hi.x, 0, hi.z), Vector3.FORWARD, Vector3.RIGHT, hi.z - lo.z],
			[Vector3(lo.x, 0, lo.z), Vector3.BACK, Vector3.LEFT, hi.z - lo.z]]:
		var w: float = f[3]
		m.rect(f[0], f[1], Vector3.UP, f[2], w * 0.5 - 1.0, w * 0.5 + 1.0, h - 4.5, h - 1.0, CELL.tar, 0.4, 0.0, 0.012)
		m.rect(f[0], f[1], Vector3.UP, f[2], w * 0.5 - 0.6, w * 0.5 + 0.6, 17.0, 19.6, CELL.tar, 0.7, 0.0, 0.012)
	m.rect(Vector3(lo.x, 0, hi.z), Vector3.RIGHT, Vector3.UP, Vector3.BACK, 3.0, 6.0, 0.0, 3.4, CELL.back_door, 0.9, 0.0, 0.012)
	# the hipped roof: four slopes to a point, verdigris copper, and a flagpole
	m.tint = Color(0.62, 0.86, 0.78)
	var a := Vector3(0, h + 5.0, (lo.z + hi.z) * 0.5)
	var e: Array = [Vector3(lo.x - 0.3, h + 0.4, lo.z - 0.3), Vector3(hi.x + 0.3, h + 0.4, lo.z - 0.3),
		Vector3(hi.x + 0.3, h + 0.4, hi.z + 0.3), Vector3(lo.x - 0.3, h + 0.4, hi.z + 0.3)]
	for k in 4:
		var p0: Vector3 = e[k]
		var p1: Vector3 = e[(k + 1) % 4]
		var n: Vector3 = (p1 - p0).cross(a - p0).normalized()
		if n.y < 0.0:
			n = -n
		m._tri(p0, p1, a, n, CELL.flashing, 1.0)
	m.tint = Color.WHITE
	m.pipe(a, a + Vector3.UP * 4.0, 0.05, CELL.iron, true)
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
