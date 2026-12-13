extends SceneTree
## Launch-area audit (developer 2026-12-13: "a pass over the whole playable first area ... ensure
## everything is connected and there isn't any clipping"). Headless, reads the built chunks
## (data/world/chunk_index.json) and the landmarks (data/world/landmarks.json) and reports:
## - building_overlap: two building colliders whose footprints overlap by more than OVERLAP_M
##   (placement_check.gd skips building pairs);
## - into_road / into_sidewalk: a building collider's footprint within road_m + CURB_M of the
##   street (over the curb) or short of the building line by more than SIDEWALK_M (on the walk),
##   from streets_v2.py's distance field, the one the curbs were built from;
## - landmark_overlap / landmark_curb: the same for every landmark's colliders;
## - islands: walkable navmesh pieces not joined to the main network (each chunk's Nav region,
##   joined across chunk seams where vertices meet within SEAM_M), with their area and centre;
## - thin_gaps: two buildings with a gap narrower than GAP_MIN_M between them (a slot the player
##   sees but cannot use).
## Writes docs/screens/flow/area_audit.md and a top-down map (--map=<png>), exits non-zero on any
## clipping or island over ISLAND_MIN_M2.
##   godot --headless -s res://tools/area_audit.gd -- --map=/tmp/area_audit.png

const AreaAuditMap = preload("res://tools/area_audit_map.gd")
const INDEX: String = "res://data/world/chunk_index.json"
const FIELD: String = "res://data/world/street_field.json"
const OVERLAP_M: float = 0.1
const CURB_M: float = 0.3
const SIDEWALK_M: float = 0.5
const SEAM_M: float = 0.4
const ISLAND_MIN_M2: float = 4.0
const GAP_MIN_M: float = 1.2
const SAMPLE_M: float = 0.5

var _field: Image
var _meta: Dictionary
var _issues: Dictionary = {}
var _map_path: String = ""
var _raised: int = 0


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--map="):
			_map_path = a.substr(6)
	_run.call_deferred()


func _run() -> void:
	_meta = JSON.parse_string(FileAccess.get_file_as_string(FIELD))
	_field = Image.load_from_file(ProjectSettings.globalize_path("res://data/world/street_field.png"))
	for k: String in ["building_overlap", "into_road", "into_sidewalk", "landmark_overlap", "landmark_curb", "islands", "thin_gaps"]:
		_issues[k] = []
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
	var boxes: Array = []   # {c: Vector2, ax: Vector2, az: Vector2, h: Vector2 (half), top, id}
	var polys: Array = []   # {pts: PackedVector3Array, area}
	var uf := {}            # union-find over polygon ids
	var seam: Dictionary = {}   # quantised vertex -> [poly id]
	for c: Dictionary in index.chunks:
		var chunk: Node3D = (load(String(c.scene)) as PackedScene).instantiate()
		root.add_child(chunk)
		var col: Node = chunk.find_child("Collision", false, false)
		if col:
			for b: Node in col.get_children():
				if b is StaticBody3D and b.get_meta("surface", &"") == &"building":
					var o: Dictionary = _obb(b as StaticBody3D, "%s@%d,%d" % [b.get_meta("building_id", "?"), int(c.ix), int(c.iz)])
					if not o.is_empty():
						boxes.append(o)
		var nav: NavigationRegion3D = chunk.find_child("Nav", false, false) as NavigationRegion3D
		if nav and nav.navigation_mesh:
			_add_nav(nav, polys, uf, seam)
		root.remove_child(chunk)
		chunk.free()
	_check_buildings(boxes)
	_check_landmarks(boxes)
	_check_islands(polys, uf)
	_write(boxes, polys, uf, index.chunks.size())
	var bad: int = 0
	for k: String in _issues:
		if k != "thin_gaps":
			bad += (_issues[k] as Array).size()
	print("area audit: %d chunks, %d buildings, %d nav polygons, %d problems" % [index.chunks.size(), boxes.size(), polys.size(), bad])
	quit(1 if bad > 0 else 0)


func _obb(b: StaticBody3D, id: String) -> Dictionary:
	for cs: Node in b.get_children():
		if cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D:
			var g: Transform3D = (cs as CollisionShape3D).global_transform
			var half: Vector3 = ((cs as CollisionShape3D).shape as BoxShape3D).size * 0.5
			var ax := Vector2(g.basis.x.x, g.basis.x.z).normalized()
			var az := Vector2(g.basis.z.x, g.basis.z.z).normalized()
			return {"c": Vector2(g.origin.x, g.origin.z), "ax": ax, "az": az, "h": Vector2(half.x * g.basis.x.length(), half.z * g.basis.z.length()),
				"top": g.origin.y + half.y, "bottom": g.origin.y - half.y, "id": id}
	return {}


## Street distance (m) at a world point, from the field the curbs were meshed from.
func _dist(p: Vector2) -> float:
	var i: int = floori((p.x - float(_meta.origin.x)) / float(_meta.cell_m))
	var j: int = floori((p.y - float(_meta.origin.z)) / float(_meta.cell_m))
	if i < 0 or j < 0 or i >= _field.get_width() or j >= _field.get_height():
		return INF
	return _field.get_pixel(i, j).r8 * float(_meta.step_m)


## The least street distance over a footprint, sampled every SAMPLE_M on its outline.
func _min_dist(o: Dictionary) -> Array:
	var best: float = INF
	var at := Vector2.ZERO
	var h: Vector2 = o.h
	for e in 4:
		var s0: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][e]
		var s1: Vector2 = [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)][e]
		var a: Vector2 = o.c + o.ax * h.x * s0.x + o.az * h.y * s0.y
		var b: Vector2 = o.c + o.ax * h.x * s1.x + o.az * h.y * s1.y
		var n: int = maxi(int(a.distance_to(b) / SAMPLE_M), 1)
		for k in n + 1:
			var p: Vector2 = a.lerp(b, float(k) / n)
			var d: float = _dist(p)
			if d < best:
				best = d
				at = p
	return [best, at]


## Separating axes on two footprints: the overlap depth (positive) or the gap (negative).
static func _sat(a: Dictionary, b: Dictionary) -> float:
	var depth: float = INF
	for axis: Vector2 in [a.ax, a.az, b.ax, b.az]:
		var ra: float = absf(axis.dot(a.ax)) * a.h.x + absf(axis.dot(a.az)) * a.h.y
		var rb: float = absf(axis.dot(b.ax)) * b.h.x + absf(axis.dot(b.az)) * b.h.y
		var d: float = absf(axis.dot((b.c as Vector2) - (a.c as Vector2)))
		depth = minf(depth, ra + rb - d)
	return depth


func _check_buildings(boxes: Array) -> void:
	var grid: Dictionary = {}
	for i in boxes.size():
		grid.get_or_add(Vector2i((boxes[i].c as Vector2) / 30.0), []).append(i)
	for i in boxes.size():
		var a: Dictionary = boxes[i]
		var md: Array = _min_dist(a)
		if md[0] < float(_meta.road_m) + CURB_M:
			_issues.into_road.append("%s at (%.1f, %.1f): %.2f m from the street, curb at %.2f" % [a.id, md[1].x, md[1].y, md[0], float(_meta.road_m)])
		elif md[0] < float(_meta.building_line_m) - SIDEWALK_M:
			_issues.into_sidewalk.append("%s at (%.1f, %.1f): %.2f m from the street, building line %.2f" % [a.id, md[1].x, md[1].y, md[0], float(_meta.building_line_m)])
		var cell := Vector2i((a.c as Vector2) / 30.0)
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for j: int in grid.get(cell + Vector2i(dx, dz), []):
					if j <= i:
						continue
					var b: Dictionary = boxes[j]
					if a.id.get_slice("@", 0) == b.id.get_slice("@", 0) and a.id.get_slice("@", 0) != "?":
						continue   # one building's own boxes (a body and its back wing)
					var s: float = _sat(a, b)
					if s > OVERLAP_M and minf(a.top, b.top) > maxf(a.bottom, b.bottom):
						_issues.building_overlap.append("%s and %s at (%.1f, %.1f): %.2f m" % [a.id, b.id, ((a.c as Vector2) + (b.c as Vector2)).x * 0.5, ((a.c as Vector2) + (b.c as Vector2)).y * 0.5, s])
					elif s < -0.05 and -s < GAP_MIN_M and _gap_runs(a, b) > 2.0:
						_issues.thin_gaps.append("%s and %s at (%.1f, %.1f): %.2f m gap" % [a.id, b.id, ((a.c as Vector2) + (b.c as Vector2)).x * 0.5, ((a.c as Vector2) + (b.c as Vector2)).y * 0.5, -s])


## How far two near-parallel footprints face each other along their gap (m): a slot only counts
## when it runs, not where two corners nearly touch.
static func _gap_runs(a: Dictionary, b: Dictionary) -> float:
	var best: float = 0.0
	for axis: Vector2 in [a.ax, a.az]:
		var a0: float = axis.dot(a.c) - (absf(axis.dot(a.ax)) * a.h.x + absf(axis.dot(a.az)) * a.h.y)
		var a1: float = axis.dot(a.c) + (absf(axis.dot(a.ax)) * a.h.x + absf(axis.dot(a.az)) * a.h.y)
		var b0: float = axis.dot(b.c) - (absf(axis.dot(b.ax)) * b.h.x + absf(axis.dot(b.az)) * b.h.y)
		var b1: float = axis.dot(b.c) + (absf(axis.dot(b.ax)) * b.h.x + absf(axis.dot(b.az)) * b.h.y)
		best = maxf(best, minf(a1, b1) - maxf(a0, b0))
	return best


func _check_landmarks(boxes: Array) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/landmarks.json"))
	var cl := CityLandmarks.new()
	for e: Dictionary in data.entries:
		var n: Node3D = cl.build_entry(e)
		if n == null:
			continue
		root.add_child(n)
		var label: String = "%s %s" % [e.kind, e.get("place", "")]
		for b: Node in n.find_children("*", "StaticBody3D", true, false):
			for cs: Node in b.get_children():
				if not (cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D):
					continue
				var holder := StaticBody3D.new()   # _obb reads the first box of a body
				var g: Transform3D = (cs as CollisionShape3D).global_transform
				var o: Dictionary = {"c": Vector2(g.origin.x, g.origin.z), "ax": Vector2(g.basis.x.x, g.basis.x.z).normalized(),
					"az": Vector2(g.basis.z.x, g.basis.z.z).normalized(), "id": label}
				var half: Vector3 = ((cs as CollisionShape3D).shape as BoxShape3D).size * 0.5
				o["h"] = Vector2(half.x, half.z)
				o["top"] = g.origin.y + half.y
				o["bottom"] = g.origin.y - half.y
				holder.free()
				if e.kind == "billboard" or e.kind == "gantry_crane":
					continue   # rooftop boards sit on buildings, cranes on the quay: not lot buildings
				var md: Array = _min_dist(o)
				if md[0] < float(_meta.road_m) + CURB_M:
					_issues.landmark_curb.append("%s at (%.1f, %.1f): %.2f m from the street" % [label, md[1].x, md[1].y, md[0]])
				for bx: Dictionary in boxes:
					if (bx.c as Vector2).distance_to(o.c) < 80.0 and _sat(o, bx) > OVERLAP_M and minf(o.top, bx.top) > maxf(o.bottom, bx.bottom):
						_issues.landmark_overlap.append("%s into %s at (%.1f, %.1f): %.2f m" % [label, bx.id, o.c.x, o.c.y, _sat(o, bx)])
		n.free()
	cl.free()


func _find(uf: Dictionary, i: int) -> int:
	while uf[i] != i:
		uf[i] = uf[uf[i]]
		i = uf[i]
	return i


func _union(uf: Dictionary, a: int, b: int) -> void:
	var ra: int = _find(uf, a)
	var rb: int = _find(uf, b)
	if ra != rb:
		uf[ra] = rb


func _add_nav(nav: NavigationRegion3D, polys: Array, uf: Dictionary, seam: Dictionary) -> void:
	var nm: NavigationMesh = nav.navigation_mesh
	var g: Transform3D = nav.global_transform
	var verts: PackedVector3Array = nm.get_vertices()
	var by_vert: Dictionary = {}
	for pi in nm.get_polygon_count():
		var idx: PackedInt32Array = nm.get_polygon(pi)
		var pts := PackedVector3Array()
		for k: int in idx:
			pts.append(g * verts[k])
		var area: float = 0.0
		for k in range(1, pts.size() - 1):
			area += (pts[k] - pts[0]).cross(pts[k + 1] - pts[0]).length() * 0.5
		var id: int = polys.size()
		polys.append({"pts": pts, "area": area})
		uf[id] = id
		for k: int in idx:
			if by_vert.has(k):
				_union(uf, id, by_vert[k])
			else:
				by_vert[k] = id
		for p: Vector3 in pts:   # across chunk seams: border vertices that meet within SEAM_M
			var fx: float = fposmod(p.x - 1740.0, 60.0)
			var fz: float = fposmod(p.z - 360.0, 60.0)
			if minf(minf(fx, 60.0 - fx), minf(fz, 60.0 - fz)) > 0.5:
				continue
			var q := Vector3i(roundi(p.x / SEAM_M), roundi(p.y / 0.5), roundi(p.z / SEAM_M))
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					for dy in range(-1, 2):
						for other: Array in seam.get(q + Vector3i(dx, dy, dz), []):
							if (other[1] as Vector3).distance_to(p) < SEAM_M:
								_union(uf, id, other[0])
			seam.get_or_add(q, []).append([id, p])


func _check_islands(polys: Array, uf: Dictionary) -> void:
	var area: Dictionary = {}
	for i in polys.size():
		var r: int = _find(uf, i)
		area[r] = float(area.get(r, 0.0)) + float(polys[i].area)
	var main: int = -1
	for r: int in area:
		if main < 0 or area[r] > area[main]:
			main = r
	for r: int in area:
		if r == main or area[r] < ISLAND_MIN_M2:
			continue
		var c := Vector3.ZERO
		var n: int = 0
		for i in polys.size():
			if _find(uf, i) == r:
				c += polys[i].pts[0]
				n += 1
		c /= n
		if c.y > 1.2:   # roofs, landings and stoop tops: reached by ladders and mantles, not the navmesh
			_raised += 1
			continue
		_issues.islands.append("%.0f m2 cut off near (%.1f, %.1f), y %.1f" % [area[r], c.x, c.z, c.y])
	print("nav: %d raised pieces (roofs, landings) left out" % _raised)
	print("nav: main network %.0f m2 of %.0f m2" % [area[main], area.values().reduce(func(s: float, v: float) -> float: return s + v, 0.0)])


func _write(boxes: Array, polys: Array, uf: Dictionary, chunks: int) -> void:
	var md := PackedStringArray(["# Launch-area audit", "", "`godot --headless -s res://tools/area_audit.gd` on %d chunks, %d building colliders, %d navmesh polygons." % [chunks, boxes.size(), polys.size()], ""])
	for k: String in _issues:
		var list: Array = _issues[k]
		md.append("## %s: %d" % [k, list.size()])
		md.append("")
		for s: String in list:
			md.append("- " + s)
		md.append("")
		print("%s: %d" % [k, list.size()])
		for s: String in list.slice(0, 8):
			print("  - ", s)
	DirAccess.make_dir_recursive_absolute("res://../docs/screens/flow")
	var f := FileAccess.open(ProjectSettings.globalize_path("res://") + "../docs/screens/flow/area_audit.md", FileAccess.WRITE)
	f.store_string("\n".join(md) + "\n")
	f.close()
	if _map_path != "":
		AreaAuditMap.draw(_map_path, boxes, polys, func(i: int) -> int: return _find(uf, i), _issues)
