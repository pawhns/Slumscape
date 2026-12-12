class_name LandmarkKit
extends RefCounted
## Shared pieces for the city's landmarks (developer, 2026-12-12: tall visual monuments the player
## can steer by): steel members as boxes on the house_mass atlas tinted to a paint colour
## (MassMesh.tint), and the red obstruction lamps on their tops (beacon.gdshader).

const CELL: Dictionary = HouseMass.CELL
const BEACON_SHADER: String = "res://shaders/beacon.gdshader"
const MASS_SHADER: String = "res://shaders/landmark_mass.gdshader"

static var _beacon_mat: ShaderMaterial
static var _lamp_mats: Dictionary = {}
static var _mass_mat: ShaderMaterial

## Work-light colours: sodium for yards and quays, metal halide for site and crown floods.
const SODIUM: Color = Color(1.0, 0.62, 0.25)
const HALIDE: Color = Color(0.92, 0.95, 1.0)


## A straight member of square section w from a to b (any direction), as a closed box.
static func member(m: MassMesh, a: Vector3, b: Vector3, w: float, cell: int, shade: float = 1.0) -> void:
	var d: Vector3 = b - a
	var len: float = d.length()
	if len < 0.001:
		return
	var f: Vector3 = d / len
	var side: Vector3 = (Vector3.UP if absf(f.y) < 0.95 else Vector3.RIGHT).cross(f).normalized()
	var up: Vector3 = f.cross(side).normalized()
	var h: float = w * 0.5
	var c: Array = []
	for k in 4:
		var sx: float = -h if k == 0 or k == 3 else h
		var sy: float = -h if k < 2 else h
		c.append(side * sx + up * sy)
	# four sides, then the two ends
	for k in 4:
		var p0: Vector3 = a + c[k]
		var p1: Vector3 = a + c[(k + 1) % 4]
		var n: Vector3 = (c[k] + c[(k + 1) % 4]).normalized()
		m.quad(p0, p1, p1 + d, p0 + d, n, cell, shade)
	m.quad(a + c[3], a + c[2], a + c[1], a + c[0], -f, cell, shade * 0.8)
	m.quad(b + c[0], b + c[1], b + c[2], b + c[3], f, cell, shade * 0.8)


## A lattice girder from a to b: four chords at the corners of a w x h section (h along up), with
## zigzag web members every bay on its sides, the way crane booms and mill gantries are built.
static func lattice(m: MassMesh, a: Vector3, b: Vector3, w: float, h: float, up: Vector3, chord: float, bay: float,
		cell: int) -> void:
	var d: Vector3 = b - a
	var f: Vector3 = d.normalized()
	var side: Vector3 = up.cross(f).normalized() * w * 0.5
	var u: Vector3 = f.cross(side).normalized() * h * 0.5
	var corners: Array = [-side - u, side - u, side + u, -side + u]
	for c: Vector3 in corners:
		member(m, a + c, b + c, chord, cell)
	var n: int = maxi(int(d.length() / bay), 1)
	for i in n:
		var p0: Vector3 = a + d * (float(i) / n)
		var p1: Vector3 = a + d * (float(i + 1) / n)
		for k in 4:
			var c0: Vector3 = corners[k]
			var c1: Vector3 = corners[(k + 1) % 4]
			member(m, p0 + (c0 if i % 2 == 0 else c1), p1 + (c1 if i % 2 == 0 else c0), chord * 0.6, cell, 0.9)


## Red lamps at points: one small mesh for all of them, a child of parent named "beacons".
static func beacons(parent: Node3D, points: Array, size: float = 0.5) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var i: int = 0
	for p: Vector3 in points:
		var h: float = size * 0.5
		var phase := Color(fmod(i * 0.37, 1.0), 0, 0)
		var q: Array = [Vector3(-h, -h, 0), Vector3(h, -h, 0), Vector3(h, h, 0), Vector3(-h, h, 0),
			Vector3(0, -h, -h), Vector3(0, -h, h), Vector3(0, h, h), Vector3(0, h, -h),
			Vector3(-h, 0, -h), Vector3(h, 0, -h), Vector3(h, 0, h), Vector3(-h, 0, h)]
		for f in 3:
			for k: int in [0, 1, 2, 0, 2, 3]:
				var off: Vector3 = q[f * 4 + k]
				st.set_color(phase)
				st.set_uv(Vector2(off.x, off.y))
				st.set_uv2(Vector2(off.z, 0.0))
				st.add_vertex(p + off)
		i += 1
	var mi := MeshInstance3D.new()
	mi.name = "beacons"
	mi.mesh = st.commit()
	mi.material_override = beacon_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## The house_mass material with the landmark haze: what every landmark's steel and brick commits with.
static func material() -> ShaderMaterial:
	if _mass_mat:
		return _mass_mat
	_mass_mat = HouseMass._material().duplicate() as ShaderMaterial
	_mass_mat.shader = load(MASS_SHADER)
	return _mass_mat


static func beacon_material() -> ShaderMaterial:
	if _beacon_mat:
		return _beacon_mat
	_beacon_mat = ShaderMaterial.new()
	_beacon_mat.shader = load(BEACON_SHADER)
	return _beacon_mat


## A painted piece on a flat face (wall_paint.gdshader on wall_sign_atlas.png): r in the face's own
## metres (x along right, y along up from o), px its atlas rect. right is the viewer's right, so it
## reads the right way round. UV2 carries the face metres so mortar shows through the paint.
static func paint_quad(st: SurfaceTool, o: Vector3, right: Vector3, up: Vector3, n: Vector3, r: Rect2, px: Array,
		c: Color, lift: float = 0.02, atlas: Vector2 = SideDetail.ATLAS_PX) -> void:
	var a0 := Vector2(float(px[0]), float(px[1])) / atlas
	var a1 := Vector2(float(px[0]) + float(px[2]), float(px[1]) + float(px[3])) / atlas
	var q: Array = []
	for k: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]:
		var x: float = r.position.x + r.size.x * k.x
		var y: float = r.position.y + r.size.y * k.y
		q.append([o + right * x + up * y + n * lift, Vector2(lerpf(a0.x, a1.x, k.x), lerpf(a1.y, a0.y, k.y)), Vector2(x, y)])
	if (q[1][0] - q[0][0]).cross(q[3][0] - q[0][0]).dot(n) > 0.0:
		q.reverse()   # clockwise seen from the front
	for k: Array in [q[0], q[1], q[2], q[0], q[2], q[3]]:
		st.set_color(c)
		st.set_normal(n)
		st.set_uv(k[1])
		st.set_uv2(k[2])
		st.add_vertex(k[0])


## A guard rail along a walkway edge from a to b (level or sloped): posts every post_m, a top rail at
## h and a knee rail at half height, round bar, as on every catwalk and crane girder.
static func rail(m: MassMesh, a: Vector3, b: Vector3, h: float = 1.1, post_m: float = 1.8, r: float = 0.025,
		cell: int = CELL.iron) -> void:
	var d: Vector3 = b - a
	var n: int = maxi(int(ceil(d.length() / post_m)), 1)
	for i in n + 1:
		var p: Vector3 = a + d * (float(i) / n)
		m.pipe(p, p + Vector3.UP * h, r * 0.8, cell, false)
	m.pipe(a + Vector3.UP * h, b + Vector3.UP * h, r, cell, true)
	m.pipe(a + Vector3.UP * h * 0.5, b + Vector3.UP * h * 0.5, r * 0.8, cell, true)


## A fixed ladder up from base to base + h on a face with outward normal n: two flat stiles and
## round rungs every 0.3 m, standing 0.18 m off the face. cage adds hoops every 1.5 m above 2.5 m.
static func ladder(m: MassMesh, base: Vector3, h: float, n: Vector3, w: float = 0.45, cage: bool = false,
		cell: int = CELL.iron, lean: Vector3 = Vector3.ZERO) -> void:
	var rt: Vector3 = Vector3.UP.cross(n).normalized()
	var o: Vector3 = base + n * 0.18
	var at := func(y: float) -> Vector3: return o + Vector3.UP * y + lean * (y / h)   # lean: the top's offset, up a tapering face
	for s: float in [-0.5, 0.5]:
		member(m, at.call(0.0) + rt * w * s, at.call(h) + rt * w * s, 0.05, cell)
	var y: float = 0.25
	while y < h:
		m.pipe(at.call(y) - rt * w * 0.5, at.call(y) + rt * w * 0.5, 0.014, cell, false)
		y += 0.3
	if cage:
		var hy: float = 2.5
		while hy < h:
			var c: Vector3 = at.call(hy)
			var pts: Array = []
			for k in 7:
				var t: float = PI * k / 6.0
				pts.append(c - rt * cos(t) * 0.38 + n * sin(t) * 0.7)
			m.tube(pts, pts.map(func(_p: Vector3) -> float: return 0.015), cell, false, 1.0, 4)
			hy += 1.5
		for t: float in [PI * 0.25, PI * 0.5, PI * 0.75]:   # the cage's straps up its back
			var off: Vector3 = -rt * cos(t) * 0.38 + n * sin(t) * 0.7
			member(m, at.call(2.5) + off, at.call(h) + off, 0.03, cell)


## A straight stair flight from a (foot of the bottom tread) to b (top), w wide across: two channel
## stringers, open treads every 0.2 m rise, and a rail on both sides.
static func stair(m: MassMesh, a: Vector3, b: Vector3, w: float = 0.9, cell: int = CELL.iron) -> void:
	var run: Vector3 = Vector3(b.x - a.x, 0, b.z - a.z)
	var f: Vector3 = run.normalized()
	var side: Vector3 = Vector3.UP.cross(f).normalized() * w * 0.5
	for s: float in [-1.0, 1.0]:
		member(m, a + side * s, b + side * s, 0.12, cell)
		rail(m, a + side * s * 1.05, b + side * s * 1.05, 1.0, 2.0, 0.02, cell)
	var steps: int = maxi(int((b.y - a.y) / 0.2), 1)
	for i in steps:
		var p: Vector3 = a.lerp(b, (i + 0.5) / steps)
		m.box(Vector3(minf(p.x - side.x, p.x + side.x) - absf(f.x) * 0.13, p.y - 0.03, minf(p.z - side.z, p.z + side.z) - absf(f.z) * 0.13),
			Vector3(maxf(p.x - side.x, p.x + side.x) + absf(f.x) * 0.13, p.y + 0.02, maxf(p.z - side.z, p.z + side.z) + absf(f.z) * 0.13), cell, [], 0.85)


## A switchback stair tower up a column: flights along axis f (x or z) alternating direction with a
## landing at each turn, from y0 to y1, beside the point at (one flight's foot).
static func switchback(m: MassMesh, at: Vector3, f: Vector3, y0: float, y1: float, flight_m: float = 3.0,
		w: float = 0.9, cell: int = CELL.iron) -> void:
	var side: Vector3 = Vector3.UP.cross(f).normalized()
	var y: float = y0
	var k: int = 0
	var rise: float = flight_m * 0.75
	while y < y1 - 0.1:
		var top: float = minf(y + rise, y1)
		var lane: Vector3 = at + side * (w * 0.55 if k % 2 == 0 else -w * 0.55)
		var a: Vector3 = lane + (Vector3.ZERO if k % 2 == 0 else f * flight_m) + Vector3.UP * y
		var b: Vector3 = lane + (f * flight_m if k % 2 == 0 else Vector3.ZERO) + Vector3.UP * top
		stair(m, a, b, w * 0.95, cell)
		# the landing at the top of the flight, across both lanes
		var lc: Vector3 = at + (f * (flight_m + 0.5) if k % 2 == 0 else -f * 0.5) + Vector3.UP * top
		var ext: Vector3 = side * w * 1.1 + f * 0.5
		m.box(Vector3(lc.x - absf(ext.x), top - 0.06, lc.z - absf(ext.z)), Vector3(lc.x + absf(ext.x), top, lc.z + absf(ext.z)), cell, [], 0.8)
		var tip: Vector3 = lc + (f if k % 2 == 0 else -f) * 0.5
		rail(m, tip - side * w * 1.1 + Vector3.UP * top * 0.0, tip + side * w * 1.1, 1.0, 1.2, 0.02, cell)
		y = top
		k += 1


## Steady work lights (floods on cranes, yard lamps, crown floods): a bright lens of size s at each
## point, facing along its normal, on beacon.gdshader held steady in colour c. One mesh per colour.
static func lamps(parent: Node3D, points: Array, normals: Array, size: float, c: Color, name: String = "lamps") -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		var n: Vector3 = (normals[i] as Vector3).normalized()
		var rt: Vector3 = (Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).cross(n).normalized()
		var up: Vector3 = n.cross(rt)
		var p: Vector3 = (points[i] as Vector3) + n * 0.02
		var h: float = size * 0.5
		var q: Array = [p - rt * h - up * h * 0.7, p + rt * h - up * h * 0.7, p + rt * h + up * h * 0.7, p - rt * h + up * h * 0.7]
		for k: int in [0, 2, 1, 0, 3, 2]:
			var off: Vector3 = (q[k] as Vector3) - p
			st.set_color(Color(0, 1, 0))
			st.set_normal(n)
			st.set_uv(Vector2(off.x, off.y))
			st.set_uv2(Vector2(off.z, 0.0))
			st.add_vertex(q[k])
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = st.commit()
	mi.material_override = lamp_material(c)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## A flood's housing: a small hooded box at p aimed along n, for lamps() to put its lens on.
static func flood(m: MassMesh, p: Vector3, n: Vector3, size: float = 0.5, cell: int = CELL.sheet_metal) -> void:
	var f: Vector3 = n.normalized()
	member(m, p - f * size * 0.5, p, size, cell, 0.8)


static func lamp_material(c: Color) -> ShaderMaterial:
	var key: String = c.to_html()
	if _lamp_mats.has(key):
		return _lamp_mats[key]
	var mat := ShaderMaterial.new()
	mat.shader = load(BEACON_SHADER)
	mat.set_shader_parameter("lamp_color", Color(c.r, c.g, c.b))
	mat.set_shader_parameter("glow", 3.0)
	_lamp_mats[key] = mat
	return mat


## Grime by height on everything added to m since index from: darker at the foot (splash and soot
## from the street) and, for chimneys, darker toward the top (soot from the flue).
static func weather(m: MassMesh, from: int, ground: float, foot_m: float = 2.5, soot_from: float = INF,
		soot_to: float = INF) -> void:
	for i in range(from, m.colors.size()):
		var y: float = m.verts[i].y - ground
		var k: float = lerpf(0.72, 1.0, clampf(y / foot_m, 0.0, 1.0))
		if y > soot_from:
			k *= lerpf(1.0, 0.55, clampf((y - soot_from) / (soot_to - soot_from), 0.0, 1.0))
		var c: Color = m.colors[i]
		m.colors[i] = Color(c.r * k, c.g * k, c.b * k)
