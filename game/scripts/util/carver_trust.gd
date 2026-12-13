class_name CarverTrust
extends RefCounted
## The Carver Trust Building (Downtown; places_v2.csv: a 14-floor tower on a 52 x 29 m lot): the
## tallest building in the city and the landmark to the northwest of Mercer Flats (developer
## 2026-12-12: tall monuments to steer by). A 1928 bank tower in limestone: a four-storey base the
## full lot, a shaft of vertical piers with the windows recessed between them, two setbacks near the
## top, and CARVER TRUST in lit letters on a frame on the roof, with a red lamp on its mast. Office
## windows light at night by the same rule as every other window (house_mass.gdshader), so the
## tower stays a shape on the night sky. Local space: front faces +z, origin at the lot's centre.

const CELL: Dictionary = HouseMass.CELL
const FLOOR_M: float = 3.8
const FLOORS: int = 14
const LOT: Vector2 = Vector2(52.0, 29.0)
const STONE: Color = Color(1.1, 1.06, 0.96)   ## limestone, on the coping cell
const BRONZE: Color = Color(0.62, 0.46, 0.3)   ## window frames, spandrels, the doors and the canopy


static func build(spec: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	root.name = "carver_trust"
	var body := StaticBody3D.new()
	body.name = "StaticBody3D"
	root.add_child(body)
	var m := MassMesh.new()
	var wid: Array = [0.0]   # window ids, so each office lights on its own
	# base: floors 0-3 over the whole lot; shaft: floors 4-11 set in; crown: floors 12-13 set in again
	var tiers: Array = [[Vector2(LOT.x - 2.0, LOT.y - 2.0), 0, 4], [Vector2(40.0, 22.0), 4, 12], [Vector2(28.0, 16.0), 12, 14]]
	for t: Array in tiers:
		var size: Vector2 = t[0]
		var y0: float = int(t[1]) * FLOOR_M
		var y1: float = int(t[2]) * FLOOR_M
		_tier(m, size, y0, y1, int(t[1]), wid)
		HouseMass._box(body, Vector3(size.x, y1 - y0, size.y), Vector3(0, (y0 + y1) * 0.5, 0))
	var top: float = FLOORS * FLOOR_M
	m.tint = STONE
	m.box(Vector3(-14.4, top, -8.4), Vector3(14.4, top + 1.2, 8.4), CELL.coping)   # the crown's parapet
	m.tint = Color.WHITE
	m.box(Vector3(-13.6, top + 0.2, -7.6), Vector3(13.6, top + 0.3, 7.6), CELL.roof_paper, ["-y"])
	# the entrance: a tall dark arch in the base, bronze doors
	m.rect(Vector3(0, 0, LOT.y * 0.5 - 1.0), Vector3.RIGHT, Vector3.UP, Vector3.BACK, -3.0, 3.0, 0.0, 7.0, CELL.tar, 0.4, 0.0, 0.02)
	m.tint = Color(0.9, 0.7, 0.4)
	m.rect(Vector3(0, 0, LOT.y * 0.5 - 1.0), Vector3.RIGHT, Vector3.UP, Vector3.BACK, -2.2, 2.2, 0.0, 3.2, CELL.back_door, 0.9, 0.0, 0.03)
	m.tint = Color.WHITE
	# the rooftop sign: a steel frame carrying a 20 x 2.5 m lit board facing front, and the mast
	# It stands near the front edge and well clear of the parapet, so the street sees it: set back
	# behind the parapet it hid from anyone under ~100 m away.
	var sy: float = top + 3.4
	var sz: float = 6.4
	for x: float in [-9.0, -3.0, 3.0, 9.0]:
		LandmarkKit.member(m, Vector3(x, top + 0.3, sz - 0.15), Vector3(x, sy + 2.5, sz - 0.15), 0.18, CELL.iron)
		LandmarkKit.member(m, Vector3(x, top + 0.3, sz - 3.5), Vector3(x, sy + 2.0, sz - 0.15), 0.12, CELL.iron)
	m.box(Vector3(-10.2, sy - 0.1, sz - 0.1), Vector3(10.2, sy + 2.6, sz), CELL.sheet_metal, [], 0.7)
	m.pipe(Vector3(11.5, top + 0.3, -5.0), Vector3(11.5, top + 12.0, -5.0), 0.12, CELL.iron, true)
	_dress(m, root)
	LandmarkKit.weather(m, 0, 0.0, 3.0)
	var mi := MeshInstance3D.new()
	mi.name = "tower"
	mi.mesh = m.commit(LandmarkKit.material(), [CELL.glass])
	root.add_child(mi)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Billboard._quad(st, Vector3(0, sy, sz + 0.02), 1.0, Rect2(-10.0, 0.0, 20.0, 2.5), Billboard.index().signs.carver_trust, Color(1, 0, 1))
	var sm := MeshInstance3D.new()
	sm.name = "roof_sign"
	sm.mesh = st.commit()
	var sign_mat := Billboard.material().duplicate() as ShaderMaterial
	sign_mat.set_shader_parameter("haze", true)
	sm.material_override = sign_mat
	root.add_child(sm)
	LandmarkKit.beacons(root, [Vector3(11.5, top + 12.3, -5.0)], 0.6)
	root.set_meta("height_m", top + 12.0)
	return root


## One tier: limestone walls, a pier at every bay running the tier's height, a window per bay per
## floor set back between the piers, a cornice band on top.
static func _tier(m: MassMesh, size: Vector2, y0: float, y1: float, f0: int, wid: Array) -> void:
	var hx: float = size.x * 0.5
	var hz: float = size.y * 0.5
	m.tint = STONE
	m.box(Vector3(-hx, y0, -hz), Vector3(hx, y1, hz), CELL.coping, ["-y", "+y", "-x", "+x", "-z", "+z"] if y0 > 0.0 else ["-y", "-x", "+x", "-z", "+z"])
	m.box(Vector3(-hx - 0.3, y1 - 0.5, -hz - 0.3), Vector3(hx + 0.3, y1, hz + 0.3), CELL.coping, [], 0.92)   # cornice band
	for f: Array in [[Vector3(-hx, 0, hz), Vector3.RIGHT, Vector3.BACK, size.x], [Vector3(hx, 0, -hz), Vector3.LEFT, Vector3.FORWARD, size.x],
			[Vector3(hx, 0, hz), Vector3.FORWARD, Vector3.RIGHT, size.y], [Vector3(-hx, 0, -hz), Vector3.BACK, Vector3.LEFT, size.y]]:
		var o: Vector3 = f[0]
		var r: Vector3 = f[1]
		var n: Vector3 = f[2]
		var w: float = f[3]
		var bays: int = int(w / 2.6)
		var step: float = w / bays
		# the face itself, with an opening for every office window so the glass can sit back in it
		var holes: Array = []
		for fl in range(maxi(f0, 1), int(y1 / FLOOR_M)):
			for b in bays:
				holes.append(Rect2(b * step + 0.4, fl * FLOOR_M + 0.8, step - 0.8, 2.4))
		m.tint = STONE
		m.wall(o, r, Vector3.UP, n, 0.0, w, y0, y1, CELL.coping, holes)
		for b in range(1, bays):   # piers between bays, proud of the wall the whole tier
			m.tint = STONE
			m.slab(o, r, Vector3.UP, n, b * step - 0.25, b * step + 0.25, y0, y1 - 0.5, 0.0, 0.35, CELL.coping, 0.95)
		for fl in range(f0, int(y1 / FLOOR_M)):
			var fy: float = fl * FLOOR_M
			if fl == 0:
				_hall(m, o, r, n, w, bays, step, wid)
				continue
			for b in bays:
				wid[0] = float(wid[0]) + 1.0
				m.tint = Color.WHITE
				var u0: float = b * step + 0.4
				var u1: float = (b + 1) * step - 0.4
				# the glass sits back in a reveal; a bronze mullion and transom split each window in three
				m.rect(o, r, Vector3.UP, n, u0, u1, fy + 0.8, fy + 3.2, CELL.glass, 1.0, float(wid[0]), -0.12)
				m.tint = STONE
				m.rect(o + r * u0, n, Vector3.UP, r, -0.12, 0.0, fy + 0.8, fy + 3.2, CELL.coping, 0.75)
				m.rect(o + r * u1, -n, Vector3.UP, -r, 0.0, 0.12, fy + 0.8, fy + 3.2, CELL.coping, 0.75)
				m.rect(o + Vector3.UP * (fy + 3.2), r, -n, Vector3.DOWN, u0, u1, 0.0, 0.12, CELL.coping, 0.55)
				m.slab(o, r, Vector3.UP, n, u0 - 0.05, u1 + 0.05, fy + 0.7, fy + 0.8, -0.12, 0.06, CELL.coping, 0.9)   # sill
				m.tint = BRONZE
				var mu: float = (u0 + u1) * 0.5
				m.slab(o, r, Vector3.UP, n, mu - 0.04, mu + 0.04, fy + 0.8, fy + 3.2, -0.12, -0.06, CELL.trim, 0.9)
				m.slab(o, r, Vector3.UP, n, u0, u1, fy + 2.45, fy + 2.52, -0.12, -0.06, CELL.trim, 0.9)
				m.tint = Color(0.5, 0.42, 0.34)
				var sp_top: float = fy + FLOOR_M + 0.7 if fl < int(y1 / FLOOR_M) - 1 else fy + 3.3
				m.rect(o, r, Vector3.UP, n, u0, u1, fy + 3.2, sp_top, CELL.trim, 0.8, 0.0, 0.012)   # the spandrel: cast bronze, gone brown
				if sp_top - fy - 3.2 > 1.0:
					m.slab(o, r, Vector3.UP, n, u0 + 0.25, u1 - 0.25, fy + 3.45, sp_top - 0.25, 0.012, 0.05, CELL.trim, 0.9)   # its raised panel
	m.tint = Color.WHITE


## The banking hall's front on the ground floor: rusticated stone (deep horizontal joints every
## 0.6 m) and a tall window in every other bay with a bronze frame, lit late like the floors above.
static func _hall(m: MassMesh, o: Vector3, r: Vector3, n: Vector3, w: float, bays: int, step: float, wid: Array) -> void:
	var y: float = 0.6
	m.tint = Color(0.6, 0.58, 0.54)
	while y < FLOOR_M - 0.2:
		m.rect(o, r, Vector3.UP, n, 0.0, w, y - 0.04, y + 0.03, CELL.coping, 0.6, 0.0, 0.005)
		y += 0.6
	for b in bays:
		if b % 2 == 0 or (n == Vector3.BACK and absf(o.x + r.x * (b + 0.5) * step) < 4.0):
			continue
		wid[0] = float(wid[0]) + 1.0
		var u0: float = b * step + 0.3
		var u1: float = (b + 1) * step - 0.3
		m.tint = BRONZE
		m.slab(o, r, Vector3.UP, n, u0 - 0.12, u1 + 0.12, 0.9, 3.5, 0.0, 0.03, CELL.trim, 0.85)
		m.tint = Color.WHITE
		m.rect(o, r, Vector3.UP, n, u0, u1, 1.0, 3.4, CELL.glass, 1.0, float(wid[0]), 0.035)
		m.tint = BRONZE
		m.slab(o, r, Vector3.UP, n, u0, u1, 2.7, 2.78, 0.035, 0.06, CELL.trim, 0.9)
	m.tint = Color.WHITE


## The street front's dressing: a bronze canopy over the doors on chains, two flagpoles angled out
## over the sidewalk, a water tank on the shaft's roof behind the crown, crown floods, weathering.
static func _dress(m: MassMesh, root: Node3D) -> void:
	var fz: float = LOT.y * 0.5 - 1.0
	m.tint = BRONZE
	m.box(Vector3(-4.0, 7.3, fz), Vector3(4.0, 7.6, fz + 2.2), CELL.trim, [], 0.9)
	m.box(Vector3(-4.0, 7.6, fz + 2.05), Vector3(4.0, 7.9, fz + 2.2), CELL.trim, [], 0.95)   # its fascia
	for x: float in [-3.6, 3.6]:
		LandmarkKit.member(m, Vector3(x, 7.6, fz + 2.0), Vector3(x, 10.0, fz + 0.1), 0.05, CELL.iron)
	m.tint = Color(0.6, 0.6, 0.6)
	var flags: Array = [Color(0.25, 0.3, 0.55), Color(0.62, 0.2, 0.18)]
	for i in 2:
		var x: float = -7.5 if i == 0 else 7.5
		var a := Vector3(x, 9.0, fz + 0.4)
		var b := Vector3(x, 11.8, fz + 3.4)
		m.tint = Color(0.6, 0.6, 0.6)
		m.pipe(a, b, 0.05, CELL.iron, true)
		m.tint = flags[i]
		var d: Vector3 = (b - a).normalized()
		m.quad(b - d * 0.3, b - d * 0.3 + Vector3.DOWN * 1.4, b - d * 2.2 + Vector3.DOWN * 1.4, b - d * 2.2, Vector3.RIGHT, CELL.flashing, 0.95)
	m.tint = Color.WHITE
	CarverMill._tank(m, Vector3(-16.0, 12 * FLOOR_M, -7.0))
	# floods on the setback roof aimed up at the crown, and over the doors
	var top12: float = 12 * FLOOR_M
	var pts: Array = []
	var nrm: Array = []
	m.tint = Color(0.4, 0.4, 0.4)
	for x: float in [-10.0, -3.5, 3.5, 10.0]:
		var p := Vector3(x, top12 + 0.5, 9.6)
		var aim: Vector3 = Vector3(0, 1.0, -0.35).normalized()
		LandmarkKit.flood(m, p, aim, 0.45)
		pts.append(p)
		nrm.append(aim)
	m.tint = Color.WHITE
	LandmarkKit.lamps(root, pts, nrm, 0.5, LandmarkKit.HALIDE, "crown_floods")
	LandmarkKit.lamps(root, [Vector3(-2.5, 7.28, fz + 1.4), Vector3(2.5, 7.28, fz + 1.4)], [Vector3.DOWN, Vector3.DOWN], 0.4,
		LandmarkKit.SODIUM, "canopy_lamps")
