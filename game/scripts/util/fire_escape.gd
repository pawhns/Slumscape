class_name FireEscape
extends RefCounted
## A walk-up's rear fire escape, built with its body (bible 18, Fire escape: iron stairs with a
## raised drop ladder; 10, Fire escapes: ladders alternate ends of the bay and rise through a hatch
## in each landing). One bay over a column of rear windows: a landing at every upper floor that has
## a window there, made of an angle-iron frame and flat-bar grating, railed on three sides at
## landing_rail_h_m with a mid rail and square balusters, carried on diagonal struts into the brick.
## Ladders alternate ends of the bay, each up through a hatch in the landing above; the drop ladder
## hangs raised under the lowest landing (its bottom rung within reach from a bin's top), and a
## gooseneck ladder runs from the top landing over the parapet. Numbers are the route kit's
## (data/tuning/route_kit.tres), so this and the whitebox kit keep the same movement rules.
## House meta "fire_escape": {x0, x1 (bay, house x), landings: [{floor, y}], window_keys}.

const CELL: Dictionary = HouseMass.CELL
const ROUTE_TUNING: String = "res://data/tuning/route_kit.tres"
const RUNG_M: float = 0.3
const BAR: float = 0.016 ## baluster and grating bar thickness


## Picks the bay for a fire escape: the rear window column (not the back door's) nearest the middle.
## Returns {cu (house x of its centre), k} or an empty Dictionary when the house has no column.
static func pick_bay(rear_info: Dictionary, hx: float) -> Dictionary:
	var count: int = int(rear_info.count)
	var door: Rect2 = rear_info.door
	var best: Dictionary = {}
	for k in count:
		var cu: float = -hx + (k + 0.5) * hx * 2.0 / count   # rear u: house x is -u
		if door.size.x > 0.0 and absf(door.get_center().x - cu) < 0.1:
			continue
		if best.is_empty() or absf(cu) < absf(float(best.cu)):
			best = {"cu": cu, "k": k}
	if best.is_empty():
		return {}
	return {"x": -float(best.cu), "k": best.k}


## Builds it on m and body, its ladders as VolumeArea children of house. bay_x is the bay's centre
## (house x), wins the rear windows with their floors and keys (from the rear anchors), par the
## parapet top.
static func build(m: MassMesh, house: Node3D, body: StaticBody3D, bay_x: float, hx: float, depth: float,
		par: float, coping_h: float, sill: float, anchors: Array) -> Dictionary:
	var t: RouteKitTuning = load(ROUTE_TUNING)
	var z: float = -depth
	var d: float = t.landing_depth_m
	var bay_w: float = minf(2.4, (hx - absf(bay_x)) * 2.0 - 0.2)
	bay_w = minf(bay_w, hx * 2.0 - 0.4)
	var x0: float = bay_x - bay_w * 0.5
	var x1: float = bay_x + bay_w * 0.5
	var landings: Array = []
	var keys: Array = []
	for a: Dictionary in anchors:
		if a.level == "rear" and a.kind == "window" and int(a.floor) >= 1 and absf((a.o as Vector3).x - bay_x) < 0.2:
			landings.append({"floor": int(a.floor), "y": float((a.o as Vector3).y) - sill})
			keys.append(a.key)
	if landings.is_empty():
		return {}
	landings.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p.y) < float(q.y))
	var hatch_half: float = t.ladder_w_m * 0.5 + t.hatch_margin_m
	var side_m: float = minf(t.ladder_side_m, bay_w * 0.5 - hatch_half - 0.1)
	var hd: float = minf(t.hatch_depth_m, d - 0.2)
	var ladder_z: float = z - (d * 0.5 - hd * 0.5) - 0.04   # against the hatch's wall-side edge
	for i in landings.size():
		var y: float = float(landings[i].y)
		var hatch_x: float = bay_x + (side_m if i % 2 == 0 else -side_m)
		_landing(m, body, x0, x1, z, d, y, hatch_x, hatch_half, hd, t.landing_rail_h_m)
		var bottom: float = t.dumpster_size.y + t.drop_ladder_reach_m if i == 0 else float(landings[i - 1].y)
		_ladder(m, house, Vector3(hatch_x, 0, ladder_z), bottom, y + 0.02, t.ladder_w_m, i == 0)
	# the gooseneck ladder to the roof, from the top landing's solid end, over the coping
	var top_y: float = float(landings.back().y)
	var rx: float = bay_x - (side_m if (landings.size() - 1) % 2 == 0 else -side_m)
	_ladder(m, house, Vector3(rx, 0, z - 0.18), top_y, par + 0.25, t.ladder_w_m * 0.8, false, par + coping_h)
	var info: Dictionary = {"x0": x0, "x1": x1, "landings": landings, "window_keys": keys}
	house.set_meta("fire_escape", info)
	return info


## A landing at y: frame, grating with a hatch, rails on its three open sides, struts to the wall.
static func _landing(m: MassMesh, body: StaticBody3D, x0: float, x1: float, z: float, d: float, y: float,
		hatch_x: float, hatch_half: float, hd: float, rail_h: float) -> void:
	var zo: float = z - d   # the landing's outer edge
	var hz0: float = z - d * 0.5 - hd * 0.5
	var hz1: float = z - d * 0.5 + hd * 0.5
	# angle-iron frame round the edge and round the hatch
	var f: float = 0.05
	m.box(Vector3(x0, y - 0.07, zo), Vector3(x1, y, zo + f), CELL.iron)
	m.box(Vector3(x0, y - 0.07, z - f), Vector3(x1, y, z), CELL.iron, ["+z"])
	m.box(Vector3(x0, y - 0.07, zo), Vector3(x0 + f, y, z), CELL.iron)
	m.box(Vector3(x1 - f, y - 0.07, zo), Vector3(x1, y, z), CELL.iron)
	m.box(Vector3(hatch_x - hatch_half - f, y - 0.07, hz0), Vector3(hatch_x - hatch_half, y, hz1), CELL.iron)
	m.box(Vector3(hatch_x + hatch_half, y - 0.07, hz0), Vector3(hatch_x + hatch_half + f, y, hz1), CELL.iron)
	# flat-bar grating running out from the wall, stopping at the hatch
	var x: float = x0 + f + 0.04
	while x < x1 - f - 0.02:
		var in_hatch: bool = absf(x - hatch_x) < hatch_half + 0.01
		if in_hatch:
			m.box(Vector3(x, y - 0.04, zo + f), Vector3(x + BAR, y - 0.005, hz0), CELL.iron, [], 0.9)
			m.box(Vector3(x, y - 0.04, hz1), Vector3(x + BAR, y - 0.005, z - f), CELL.iron, [], 0.9)
		else:
			m.box(Vector3(x, y - 0.04, zo + f), Vector3(x + BAR, y - 0.005, z - f), CELL.iron, [], 0.9)
		x += 0.075
	m.box(Vector3(x0, y - 0.07, zo + d * 0.5 - 0.01), Vector3(x1, y - 0.04, zo + d * 0.5 + 0.01), CELL.iron, [], 0.8)   # cross bearer under the bars
	# rails: top and mid rail on posts, square balusters between
	var top: float = y + rail_h
	var r: float = 0.022
	m.tube([Vector3(x0 + 0.02, top, z), Vector3(x0 + 0.02, top, zo + 0.02), Vector3(x1 - 0.02, top, zo + 0.02), Vector3(x1 - 0.02, top, z)], [r, r, r, r], CELL.iron)
	var mid: float = y + rail_h * 0.5
	m.tube([Vector3(x0 + 0.02, mid, z), Vector3(x0 + 0.02, mid, zo + 0.02), Vector3(x1 - 0.02, mid, zo + 0.02), Vector3(x1 - 0.02, mid, z)], [0.012, 0.012, 0.012, 0.012], CELL.iron)
	for px: float in [x0 + 0.02, x1 - 0.02]:
		m.pipe(Vector3(px, y, zo + 0.02), Vector3(px, top, zo + 0.02), 0.025, CELL.iron, false)
	var bx: float = x0 + 0.14
	while bx < x1 - 0.1:
		m.box(Vector3(bx - BAR * 0.5, y, zo + 0.02 - BAR * 0.5), Vector3(bx + BAR * 0.5, top, zo + 0.02 + BAR * 0.5), CELL.iron, ["-y", "+y"], 0.85)
		bx += 0.12
	for ex: float in [x0 + 0.02, x1 - 0.02]:
		var bz: float = zo + 0.14
		while bz < z - 0.05:
			m.box(Vector3(ex - BAR * 0.5, y, bz - BAR * 0.5), Vector3(ex + BAR * 0.5, top, bz + BAR * 0.5), CELL.iron, ["-y", "+y"], 0.85)
			bz += 0.12
	# struts: from a plate in the brick below up to the outer edge
	for sx: float in [x0 + 0.08, x1 - 0.08]:
		m.box(Vector3(sx - 0.05, y - 0.95, z - 0.01), Vector3(sx + 0.05, y - 0.75, z), CELL.iron, ["+z"])
		m.pipe(Vector3(sx, y - 0.85, z - 0.01), Vector3(sx, y - 0.06, zo + 0.1), 0.02, CELL.iron, false)
	# colliders: the deck round the hatch, and the rails as thin walls
	_box(body, Vector3(x0, y - 0.07, zo), Vector3(hatch_x - hatch_half, y, z))
	_box(body, Vector3(hatch_x + hatch_half, y - 0.07, zo), Vector3(x1, y, z))
	_box(body, Vector3(hatch_x - hatch_half, y - 0.07, zo), Vector3(hatch_x + hatch_half, y, hz0))
	_box(body, Vector3(hatch_x - hatch_half, y - 0.07, hz1), Vector3(hatch_x + hatch_half, y, z))
	_box(body, Vector3(x0, y, zo), Vector3(x1, top, zo + 0.04))
	_box(body, Vector3(x0, y, zo), Vector3(x0 + 0.04, top, z))
	_box(body, Vector3(x1 - 0.04, y, zo), Vector3(x1, top, z))


## A ladder at (x, z) from y0 to y1: flat-bar stiles, round rungs every RUNG_M, a ladder volume.
## drop: the raised drop ladder (its stiles run on up as guides to the landing). goose: the roof
## ladder's stiles bend over the coping at that height.
static func _ladder(m: MassMesh, house: Node3D, at: Vector3, y0: float, y1: float, w: float, drop: bool,
		goose: float = -1.0) -> void:
	for s: float in [-1.0, 1.0]:
		var sx: float = at.x + s * w * 0.5
		if goose > 0.0:
			m.tube([Vector3(sx, y0, at.z), Vector3(sx, goose + 0.55, at.z), Vector3(sx, goose + 0.75, at.z + 0.2),
				Vector3(sx, goose + 0.75, at.z + 0.45), Vector3(sx, goose, at.z + 0.6)], [0.02, 0.02, 0.02, 0.02, 0.02], CELL.iron)
		else:
			m.box(Vector3(sx - 0.008, y0, at.z - 0.03), Vector3(sx + 0.008, y1 + (0.9 if drop else 0.0), at.z + 0.03), CELL.iron)
	var y: float = y0 + 0.15
	while y < y1 - 0.05:
		m.pipe(Vector3(at.x - w * 0.5, y, at.z), Vector3(at.x + w * 0.5, y, at.z), 0.012, CELL.iron, false)
		y += RUNG_M
	if drop:   # the counterweight's hook and chain stop at the bottom
		m.box(Vector3(at.x - w * 0.5 - 0.03, y0, at.z - 0.04), Vector3(at.x + w * 0.5 + 0.03, y0 + 0.04, at.z + 0.04), CELL.iron, [], 0.8)
	var area := VolumeArea.new()
	area.kind = &"ladder"
	area.name = "fire_escape_ladder"
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(w, maxf(y1 - y0, 0.3) + 0.4, 0.7)
	cs.shape = sh
	area.add_child(cs)
	area.position = Vector3(at.x, (y0 + y1) * 0.5 + 0.2, at.z - 0.25)
	house.add_child(area)


static func _box(body: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = (b - a).abs()
	cs.shape = sh
	cs.position = (a + b) * 0.5
	body.add_child(cs)
