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
	var mi := MeshInstance3D.new()
	mi.name = "tower"
	mi.mesh = m.commit(HouseMass._material(), [CELL.glass])
	root.add_child(mi)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Billboard._quad(st, Vector3(0, sy, sz + 0.02), 1.0, Rect2(-10.0, 0.0, 20.0, 2.5), Billboard.index().signs.carver_trust, Color(1, 0, 1))
	var sm := MeshInstance3D.new()
	sm.name = "roof_sign"
	sm.mesh = st.commit()
	sm.material_override = Billboard.material()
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
	m.box(Vector3(-hx, y0, -hz), Vector3(hx, y1, hz), CELL.coping, ["-y", "+y"] if y0 > 0.0 else ["-y"])
	m.box(Vector3(-hx - 0.3, y1 - 0.5, -hz - 0.3), Vector3(hx + 0.3, y1, hz + 0.3), CELL.coping, [], 0.92)   # cornice band
	for f: Array in [[Vector3(-hx, 0, hz), Vector3.RIGHT, Vector3.BACK, size.x], [Vector3(hx, 0, -hz), Vector3.LEFT, Vector3.FORWARD, size.x],
			[Vector3(hx, 0, hz), Vector3.FORWARD, Vector3.RIGHT, size.y], [Vector3(-hx, 0, -hz), Vector3.BACK, Vector3.LEFT, size.y]]:
		var o: Vector3 = f[0]
		var r: Vector3 = f[1]
		var n: Vector3 = f[2]
		var w: float = f[3]
		var bays: int = int(w / 2.6)
		var step: float = w / bays
		for b in range(1, bays):   # piers between bays, proud of the wall the whole tier
			m.tint = STONE
			m.slab(o, r, Vector3.UP, n, b * step - 0.25, b * step + 0.25, y0, y1 - 0.5, 0.0, 0.35, CELL.coping, 0.95)
		for fl in range(f0, int(y1 / FLOOR_M)):
			var fy: float = fl * FLOOR_M
			if fl == 0:
				continue   # the banking hall's floor: tall arched windows would be another pass
			for b in bays:
				wid[0] = float(wid[0]) + 1.0
				m.tint = Color.WHITE
				m.rect(o, r, Vector3.UP, n, b * step + 0.4, (b + 1) * step - 0.4, fy + 0.8, fy + 3.2, CELL.glass, 1.0, float(wid[0]), 0.01)
				m.tint = Color(0.55, 0.5, 0.46)
				m.rect(o, r, Vector3.UP, n, b * step + 0.4, (b + 1) * step - 0.4, fy + 3.2, fy + FLOOR_M + 0.8 if fl < int(y1 / FLOOR_M) - 1 else fy + 3.3,
					CELL.coping, 0.8, 0.0, 0.012)   # the spandrel under the next window, darker stone
	m.tint = Color.WHITE
