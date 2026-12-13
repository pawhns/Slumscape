extends RefCounted
## Plans where the billboards go and lays out the landmarks for build_world.gd (developer
## 2026-12-12: billboards along the main roads of Mercer Flats and the Docks for height, tall
## landmarks to steer by). The builder offers every street-facing rowhouse front (its roof point and
## height, from the same per-front draws as the mass) and every yard or open lot; choose() keeps the
## ones beside a named road, tallest first, spaced out, and write() saves them with the landmarks to
## data/world/landmarks.json for CityLandmarks to build at run time. Deterministic: same map, same
## tuning, same plan.

const OUT_PATH: String = "res://data/world/landmarks.json"

var plan: Dictionary
var m_per_px: float
var roads: Array = []   ## {name, a: Vector2, b: Vector2} in metres
var roofs: Array = []   ## offered rooftop sites
var poles: Array = []   ## offered pole sites


func _init(billboard_plan: Dictionary, map_m_per_px: float) -> void:
	plan = billboard_plan
	m_per_px = map_m_per_px
	for r: Dictionary in plan.get("roads", []):
		var c := Vector2(float(r.px[0]), float(r.px[1])) * m_per_px
		var h: float = deg_to_rad(float(r.heading_deg))
		var d := Vector2(cos(h), sin(h)) * float(r.half_px) * m_per_px
		roads.append({"name": String(r.name), "a": c - d, "b": c + d, "segs": []})


## Snaps each road to the real street centre lines (street_field.json lines: [x0, z0, x1, z1, w]
## in metres) that lie along it: within snap_m of the drawn line and running its way.
func snap(lines: Array) -> void:
	var reach: float = float(plan.get("snap_m", 30.0))
	for r: Dictionary in roads:
		var a: Vector2 = r.a
		var b: Vector2 = r.b
		var dir: Vector2 = (b - a).normalized()
		for l: Array in lines:
			var p := Vector2(float(l[0]), float(l[1]))
			var q := Vector2(float(l[2]), float(l[3]))
			if p.distance_to(q) < 0.5 or absf((q - p).normalized().dot(dir)) < 0.9:
				continue
			if _seg_dist(p, a, b) <= reach and _seg_dist(q, a, b) <= reach:
				(r.segs as Array).append([p, q])


## The nearest named road within reach of p: {name, dir (unit, along it), to (unit, from p toward
## it), dist}, or empty.
func road_near(p: Vector2) -> Dictionary:
	var best: Dictionary = {}
	for r: Dictionary in roads:
		var segs: Array = r.segs if not (r.segs as Array).is_empty() else [[r.a, r.b]]
		for sg: Array in segs:
			var a: Vector2 = sg[0]
			var b: Vector2 = sg[1]
			var t: float = clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
			var q: Vector2 = a + (b - a) * t
			var dist: float = p.distance_to(q)
			if dist <= float(plan.get("reach_m", 18.0)) and (best.is_empty() or dist < float(best.dist)):
				best = {"name": r.name, "dir": (b - a).normalized(), "to": (q - p).normalized() if dist > 0.01 else Vector2.ZERO, "dist": dist}
	return best


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var t: float = clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return p.distance_to(a + (b - a) * t)


## A rowhouse front facing a street: base is its front wall's foot (centre), n its outward normal,
## f_h its height. Kept when a named road runs in front of it.
func offer_roof(lot_id: String, k: int, base: Vector3, n: Vector3, front_l: float, f_h: float) -> void:
	if front_l < Billboard.POSTER.x + 0.4:
		return
	var p := Vector2(base.x, base.z) + Vector2(n.x, n.z) * 4.0
	var r: Dictionary = road_near(p)
	if r.is_empty() or (r.to as Vector2).dot(Vector2(n.x, n.z)) < 0.3:
		return   # the road is beside or behind this front, not in front of it
	var setback: float = float(plan.get("roof_setback_m", 3.0))
	var at: Vector3 = base - n * setback + Vector3.UP * f_h
	roofs.append({"id": "%s/%d" % [lot_id, k], "pos": at, "n": n, "h": f_h, "road": r.name})


## A yard or open lot: a pole board at its centre, if a named road runs beside it.
func offer_pole(lot_id: String, c: Vector2, area_m2: float) -> void:
	if area_m2 < float(plan.get("pole_min_area_m2", 60.0)):
		return
	var r: Dictionary = road_near(c)
	if r.is_empty():
		return
	poles.append({"id": lot_id, "pos": c, "dir": r.dir, "dist": r.dist, "road": r.name,
		"road_pt": c + (r.to as Vector2) * float(r.dist)})


## Picks the boards. ground(x, z) gives the lot's ground height or NAN (water, rail cut, street);
## blocked(a, b), if given, is true when a building stands between a pole and its road (a yard
## behind a row is beside the road on the map but hidden from it).
func choose(ground: Callable, faces: Array, blocked: Callable = Callable()) -> Array:
	var out: Array = []
	var spacing: float = float(plan.get("spacing_m", 150.0))
	roofs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.h) > float(b.h) + 0.01 or (absf(float(a.h) - float(b.h)) <= 0.01 and String(a.id) < String(b.id)))
	var taken: Array = []   # Vector2 of every chosen board
	var foot: Array = plan.get("roof_foot_m", [2.5, 4.0])
	for s: Dictionary in roofs:
		if out.size() >= int(plan.get("roof_count", 12)):
			break
		var p := Vector2((s.pos as Vector3).x, (s.pos as Vector3).z)
		if not _clear(p, taken, spacing):
			continue
		taken.append(p)
		var n: Vector3 = s.n
		var i: int = out.size()
		out.append({"kind": "billboard", "pos": _v3(s.pos), "yaw": atan2(n.x, n.z), "road": s.road, "site": s.id,
			"spec": {"kind": "roof", "seed": i + 1, "face": _face(faces, i), "foot_m": lerpf(float(foot[0]), float(foot[1]), _unit(s.id))}})
	poles.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.dist) < float(b.dist) - 0.01 or (absf(float(a.dist) - float(b.dist)) <= 0.01 and String(a.id) < String(b.id)))
	var pole_taken: Array = []
	var ph: Array = plan.get("pole_height_m", [8.0, 12.0])
	var n_poles: int = 0
	for s: Dictionary in poles:
		if n_poles >= int(plan.get("pole_count", 6)):
			break
		var p: Vector2 = s.pos
		var y: float = ground.call(p.x, p.y)
		if is_nan(y) or not _clear(p, taken, float(plan.get("pole_spacing_m", 90.0))) or not _clear(p, pole_taken, spacing):
			continue
		if blocked.is_valid() and blocked.call(p, s.road_pt):
			continue
		pole_taken.append(p)
		var d: Vector2 = s.dir   # the faces look up and down the road, at the traffic
		var i: int = out.size()
		out.append({"kind": "billboard", "pos": [p.x, y, p.y], "yaw": atan2(d.x, d.y), "road": s.road, "site": s.id,
			"spec": {"kind": "pole", "seed": i + 1, "face": _face(faces, i), "back": _face(faces, i + 3),
				"height_m": lerpf(float(ph[0]), float(ph[1]), _unit(s.id))}})
		n_poles += 1
	return out


## Writes the plan: landmarks first, then billboards.
static func write(entries: Array) -> void:
	var f := FileAccess.open(OUT_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "entries": entries}, "\t"))
	f.close()


static func _clear(p: Vector2, taken: Array, d: float) -> bool:
	for q: Vector2 in taken:
		if p.distance_to(q) < d:
			return false
	return true


static func _face(faces: Array, i: int) -> String:
	return faces[i % faces.size()] if not faces.is_empty() else ""


static func _unit(id: String) -> float:
	return float(hash(id) % 1000) / 999.0


static func _v3(v: Vector3) -> Array:
	return [v.x, v.y, v.z]
