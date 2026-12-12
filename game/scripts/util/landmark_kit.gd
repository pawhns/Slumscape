class_name LandmarkKit
extends RefCounted
## Shared pieces for the city's landmarks (developer, 2026-12-12: tall visual monuments the player
## can steer by): steel members as boxes on the house_mass atlas tinted to a paint colour
## (MassMesh.tint), and the red obstruction lamps on their tops (beacon.gdshader).

const CELL: Dictionary = HouseMass.CELL
const BEACON_SHADER: String = "res://shaders/beacon.gdshader"

static var _beacon_mat: ShaderMaterial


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
				st.set_color(phase)
				st.add_vertex(p + q[f * 4 + k])
		i += 1
	var mi := MeshInstance3D.new()
	mi.name = "beacons"
	mi.mesh = st.commit()
	mi.material_override = beacon_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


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
