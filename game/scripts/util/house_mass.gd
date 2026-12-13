class_name HouseMass
extends RefCounted
## The body behind a rowhouse front, built with the house so its sides are part of its shape
## (developer, 2026-12-11: the sides of buildings are detailed and flush with the rest of the shape).
## Side walls run back from the front face on the front's own party lines, up past the roof deck to a
## parapet with stone coping, and rise under the cornice's end so the front and side read as one
## block; a tar-paper roof deck; a rear wall with windows on every floor and a steel back door.
## Sides are "party" (a neighbour covers it, or it shows above a lower one: common brick with cement
## parging patches) or "exposed" (a row end: also the plaster and tar outline of the neighbour that
## was pulled down, and lot-line windows punched in later). Values: data/tuning/house_mass.tres.

const TUNING_PATH: String = "res://data/tuning/house_mass.tres"
const ATLAS: String = "res://assets/textures/house_mass.png"
const SHADER: String = "res://shaders/house_mass.gdshader"
const WORLD_TUNING: String = "res://data/tuning/world_build.tres"
const CELL: Dictionary = {"brick_red": 0, "brick_sooty": 1, "parging": 2, "tar": 3, "coping": 4, "roof_paper": 5,
	"glass": 6, "trim": 7, "back_door": 8, "flashing": 9, "brick_buff": 10, "brick_painted": 11, "iron": 12,
	"sheet_metal": 13, "lintel": 14, "conduit": 15}

static var _mat: ShaderMaterial


## Adds the body to house: mesh "mass" and its collision on body. w is the front's width, top_y the
## roof deck (where the cornice starts), cornice_top the cornice's top, floor_y each floor's level.
## spec: depth_m, side_left / side_right ("party" or "exposed", default exposed), mass_seed, roof_hatch
## (RoofHatch).
static func build(house: Node3D, body: StaticBody3D, spec: Dictionary, w: float, top_y: float,
		cornice_top: float, floor_y: Array) -> void:
	var t: HouseMassTuning = load(TUNING_PATH)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("mass_seed", spec.get("dress_seed", hash(spec)))) ^ 0x3A55
	var depth: float = float(spec.get("depth_m", rng.randf_range(t.depth_m.x, t.depth_m.y)))
	var brick: int = CELL[String(_weighted(rng, t.side_bricks))]
	var m := MassMesh.new()
	var hx: float = w * 0.5
	var par: float = top_y + t.parapet_m
	var win_id: float = 0.0
	var anchors: Array = []
	# the rear wall's window and door heights, so the side walls split on them too and the corners
	# share vertices (the sides' lot-line heights are added before the rear is built)
	for f in floor_y.size():
		var fy: float = float(floor_y[f])
		m.shared_vs.append_array([fy + t.rear_sill_m, fy + t.rear_sill_m + t.rear_window_m.y])
	m.shared_vs.append(t.back_door_m.y)
	var plans: Dictionary = {}   # side -> SideDetail plan, with the side's lot windows under "lots"
	for side: int in [-1, 1]:
		var kind: String = spec.get("side_left" if side < 0 else "side_right", "exposed")
		win_id = _side(m, t, rng, side, kind, hx, depth, top_y, par, cornice_top, floor_y, brick, win_id, anchors, plans)
	var rear: Dictionary = _rear(m, t, rng, hx, depth, par, floor_y, top_y, brick, win_id, anchors)
	# a fire escape over one rear bay when the spec asks (or by chance on walk-ups of 3+ floors);
	# the pipes keep clear of its bay
	var fe_bay: Dictionary = FireEscape.pick_bay(rear, hx)
	var want_fe: bool = bool(spec.get("fire_escape", floor_y.size() >= 3 and rng.randf() < t.fire_escape_chance))
	var avoid := Vector2(INF, -INF)
	if want_fe and not fe_bay.is_empty():
		avoid = Vector2(float(fe_bay.x) - 1.4, float(fe_bay.x) + 1.4)
	var runs: Array = MassDetail.rear(m, t, rng, hx, depth, par, top_y, rear, brick, avoid)
	if want_fe and not fe_bay.is_empty():
		FireEscape.build(m, house, body, float(fe_bay.x), hx, depth, par, t.coping_h_m, t.rear_sill_m, anchors)
	_rear_windows(m, t, rear, (house.get_meta("fire_escape") as Dictionary).window_keys if house.has_meta("fire_escape") else [])
	var paint := SurfaceTool.new()
	paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	var painted: bool = false
	for side: int in [-1, 1]:
		var kind: String = spec.get("side_left" if side < 0 else "side_right", "exposed")
		var plan: Dictionary = plans[side]
		runs += MassDetail.side(m, t, rng, side, kind, hx, depth, par, top_y, brick, plan)
		if kind == "exposed":
			SideDetail.build(m, paint, body, t, rng, side, hx, par, floor_y, brick, plan.lots, plan)
			painted = painted or not (plan.sign as Dictionary).is_empty() or not (plan.buffs as Array).is_empty() \
				or not (plan.tags as Array).is_empty()
	RoofHatch.build(m, house, body, spec, hx, depth, top_y, t.wall_m)   # the deck, with a hatch if asked
	# coping along the sides and the back, overhanging both faces
	var c: float = t.coping_over_m
	for side: int in [-1, 1]:
		var x0: float = side * hx - side * t.wall_m
		m.box(Vector3(minf(x0, side * hx) - c, par, -depth - c), Vector3(maxf(x0, side * hx) + c, par + t.coping_h_m, 0.0),
			CELL.coping)
	# the rear run stops where the side runs begin, so the corners are one stone, not two overlapping
	m.box(Vector3(-hx + t.wall_m + c, par, -depth - c), Vector3(hx - t.wall_m - c, par + t.coping_h_m, -depth + t.wall_m + c), CELL.coping)
	var mi := MeshInstance3D.new()
	mi.name = "mass"
	mi.mesh = m.commit(_material(), [CELL.glass])
	house.add_child(mi)
	if painted:   # ghost signs, buff and tags on the row ends: one more draw call, blended
		var pm := MeshInstance3D.new()
		pm.name = "mass_paint"
		pm.mesh = paint.commit()
		pm.material_override = SideDetail.material()
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		house.add_child(pm)
	_collide(body, hx, depth, top_y, par, t.wall_m, house, anchors)
	PipeKit.add_climbs(house, body, runs, t.pipe_volume_m)
	house.set_meta("depth_m", depth)
	house.set_meta("pipe_runs", runs)
	house.set_meta("mass_anchors", anchors)
	# the painted ads on its row ends, for studies and checks: side, rect (wall u back, v up), atlas px
	var signs: Array = []
	for side: int in plans:
		var sg: Dictionary = plans[side].sign
		if not sg.is_empty():
			signs.append({"side": side, "rect": sg.rect, "px": sg.px})
	house.set_meta("side_signs", signs)


## One side wall: outer face on the party line from the front face back, parapet inner face, the
## return that rises under the cornice's end, then its detail. Returns the next window id.
static func _side(m: MassMesh, t: HouseMassTuning, rng: RandomNumberGenerator, side: int, kind: String, hx: float,
		depth: float, top_y: float, par: float, cornice_top: float, floor_y: Array, brick: int, wid: float,
		anchors: Array, plans: Dictionary) -> float:
	var x: float = side * hx
	var n := Vector3(side, 0, 0)
	# u runs back from the front face (so bricks keep their courses), v up
	var u := Vector3(0, 0, -1)
	var holes: Array = []
	var lots: Array = []
	if kind == "exposed" and rng.randf() < t.lot_window_chance:
		for f in range(1, floor_y.size()):
			var fy: float = float(floor_y[f])
			if fy + 2.4 > top_y:
				break
			var z: float = rng.randf_range(2.5, depth - 2.5)
			var r := Rect2(z - t.lot_window_m.x * 0.5, fy + t.rear_sill_m, t.lot_window_m.x, t.lot_window_m.y)
			holes.append(r)
			lots.append([r, f])
			m.shared_vs.append_array([r.position.y, r.end.y])
	# what else fills a row end (SideDetail); its bricked-up windows are holes in the wall too
	var plan: Dictionary = SideDetail.plan(t, rng, kind, depth, par, top_y, floor_y, holes)
	plan.lots = holes.duplicate()
	plans[side] = plan
	for r: Rect2 in plan.bricked:
		holes.append(r)
		m.shared_vs.append_array([r.position.y, r.end.y])
	m.wall(Vector3(x, 0, 0), u, Vector3.UP, n, 0.0, depth, 0.0, par, brick, holes, 1.0, par)
	plan.grid_u = m.last_us.duplicate()
	plan.grid_v = m.last_vs.duplicate()
	# the return: brick up to the cornice's top for the first 0.45 m, behind its end console, so the
	# side's silhouette steps up to meet the front instead of stopping under it
	if cornice_top > par + t.coping_h_m + 0.05:
		var xi: float = x - side * t.wall_m
		m.box(Vector3(minf(x, xi), par + t.coping_h_m, -0.45), Vector3(maxf(x, xi), cornice_top, 0.0), brick, ["+z", "-y"])
	# the parapet's inner face, seen from the roof
	m.rect(Vector3(x - side * t.wall_m, 0, 0), -u, Vector3.UP, -n, -depth + t.wall_m, -0.3, top_y, par, brick, 0.85, par)
	for lf: Array in lots:
		wid += 1.0
		_window(m, t, Vector3(x, 0, 0), u, n, lf[0], wid)
		anchors.append(_anchor(Vector3(x, 0, 0), u, n, lf[0], t.reveal_m, int(lf[1]), "side%+d:%d" % [side, anchors.size()], "window", wid))
	# parging on every side: patches of cement where the brick was repointed or a flue was closed
	# (each a skim thicker, never coplanar; never over an opening, a sign or the breast)
	var occ: Array = plan.occ.duplicate()
	for h: Rect2 in holes:
		occ.append(h.grow(0.1))
	for k in rng.randi_range(t.parging_patches.x, t.parging_patches.y):
		for tries in 6:
			var pw: float = rng.randf_range(0.8, 3.2)
			var ph: float = rng.randf_range(0.6, 2.6)
			var pz: float = rng.randf_range(0.3, maxf(depth - pw - 0.3, 0.4))
			var py: float = rng.randf_range(0.0, maxf(top_y - ph, 0.1))
			if SideDetail._free(occ, Rect2(pz, py, pw, ph)):
				m.rect(Vector3(x, 0, 0), u, Vector3.UP, n, pz, pz + pw, py, py + ph, CELL.parging, 1.0, 0.0, 0.004 + k * 0.0015)
				break
	if float(plan.ghost_h) > 0.0:
		_ghost(m, t, rng, x, n, u, depth, float(plan.ghost_h), holes)
	return wid


## The neighbour that was pulled down: its rooms' plaster left on the wall in patches.
## gh is how tall it stood; holes are the wall's openings, which the plaster stops at.
static func _ghost(m: MassMesh, t: HouseMassTuning, rng: RandomNumberGenerator, x: float, n: Vector3, u: Vector3, depth: float, gh: float,
		holes: Array) -> void:
	var z0: float = 0.15
	var z1: float = depth * rng.randf_range(0.7, 0.95)
	var o := Vector3(x, 0, 0)
	# plaster left in patches where its rooms were, one or two per floor, never the whole wall
	var fy: float = 0.0
	while fy < gh - 1.0:
		for k in rng.randi_range(1, 2):
			var pw: float = rng.randf_range(1.5, (z1 - z0) * 0.5)
			var pz: float = rng.randf_range(z0, z1 - pw)
			var top: float = minf(fy + rng.randf_range(1.6, 2.9), gh)
			# most rooms still show their paint or paper: faded colours, one per room, so the wall
			# reads as the rooms of a house that stood there, not as cement
			m.tint = t.ghost_room_tints[rng.randi_range(0, t.ghost_room_tints.size() - 1)] if rng.randf() < 0.75 else Color.WHITE
			m.wall(o, u, Vector3.UP, n, pz, pz + pw, fy + 0.1, top, CELL.parging, holes, 0.95, 0.0, 0.011 + (fy / 3.1 * 2.0 + k) * 0.0015)
			m.tint = Color.WHITE
		fy += 3.1
	# No tar lines for its floors, roof or stair: drawn on the brick they read as the house's own
	# floors and stair poking through the wall (developer, 2026-12-11), so only the plaster stays.


## Rear wall: brick with a window per rear_window_every_m on each floor and a back door at grade.
static func _rear(m: MassMesh, t: HouseMassTuning, rng: RandomNumberGenerator, hx: float, depth: float, par: float,
		floor_y: Array, top_y: float, brick: int, wid: float, anchors: Array) -> Dictionary:
	var o := Vector3(0, 0, -depth)
	var u := Vector3.LEFT     # seen from the yard, u runs right
	var n := Vector3.FORWARD
	var holes: Array = []
	var wins: Array = []
	var floors: Array = []
	var count: int = maxi(int(floor(hx * 2.0 / t.rear_window_every_m)), 1)
	var door := Rect2()
	var door_k: int = rng.randi_range(0, count - 1)
	for f in floor_y.size():
		var fy: float = float(floor_y[f])
		if fy + t.rear_sill_m + t.rear_window_m.y > top_y - 0.2:
			break
		for k in count:
			var cu: float = -hx + (k + 0.5) * hx * 2.0 / count
			if f == 0 and k == door_k:
				var d := Rect2(cu - t.back_door_m.x * 0.5, 0.0, t.back_door_m.x, t.back_door_m.y)
				holes.append(d)
				door = d
				anchors.append(_anchor(o, u, n, d, 0.08, 0, "rear:door", "door", 0.0))
				continue
			var r := Rect2(cu - t.rear_window_m.x * 0.5, fy + t.rear_sill_m, t.rear_window_m.x, t.rear_window_m.y)
			holes.append(r)
			wins.append(r)
			floors.append(f)
	m.wall(o, u, Vector3.UP, n, -hx, hx, 0.0, par, brick, holes, 1.0, par)
	if door.size.x > 0.0:
		_door(m, t, o, u, n, door)
	# rear parapet's inner face
	m.rect(Vector3(0, 0, -depth + t.wall_m), Vector3.RIGHT, Vector3.UP, Vector3.BACK, -hx + t.wall_m, hx - t.wall_m, top_y, par, brick, 0.85, par)
	var wids: Array = []
	for i in wins.size():
		wid += 1.0
		wids.append(wid)
		anchors.append(_anchor(o, u, n, wins[i], t.reveal_m, int(floors[i]), "rear:%d" % i, "window", wid))
	# the windows themselves are drawn by _rear_windows once it is known which open onto a fire escape
	return {"wins": wins, "door": door, "count": count, "wids": wids, "o": o, "u": u, "n": n,
		"grid_u": m.last_us.duplicate(), "grid_v": m.last_vs.duplicate()}


## Draws the rear windows. Those in open_keys (a fire escape's) get no lower pane or meeting rail:
## the interior hangs a working SashWindow there, whose sash and rail move.
static func _rear_windows(m: MassMesh, t: HouseMassTuning, rear: Dictionary, open_keys: Array) -> void:
	m.last_us = rear.grid_u
	m.last_vs = rear.grid_v
	for i in (rear.wins as Array).size():
		_window(m, t, rear.o, rear.u, rear.n, rear.wins[i], float(rear.wids[i]), open_keys.has("rear:%d" % i))


## A window in a wall: reveals, glass set back, a frame and meeting rail, a stone sill.
static func _window(m: MassMesh, t: HouseMassTuning, o: Vector3, u: Vector3, n: Vector3, r: Rect2, wid: float,
		working_sash: bool = false) -> void:
	var v := Vector3.UP
	var d: float = t.reveal_m
	var a: float = r.position.x
	var b: float = r.end.x
	var y0: float = r.position.y
	var y1: float = r.end.y
	var back: Vector3 = o - n * d
	# the frame: four bars and a meeting rail with real depth, standing off the glass; the glass is
	# two panes filling exactly the space between them, so every edge meets an edge
	var f: float = 0.06
	var mid: float = (y0 + y1) * 0.5
	if not working_sash:
		m.rect(back, u, v, n, a + f, b - f, y0 + f, mid - 0.025, CELL.glass, 1.0, wid)
	m.rect(back, u, v, n, a + f, b - f, mid + 0.025, y1 - f, CELL.glass, 1.0, wid)
	m.slab(back, u, v, n, a, a + f, y0, y1, 0.0, 0.04, CELL.trim)
	m.slab(back, u, v, n, b - f, b, y0, y1, 0.0, 0.04, CELL.trim)
	m.slab(back, u, v, n, a + f, b - f, y1 - f, y1, 0.0, 0.04, CELL.trim)
	m.slab(back, u, v, n, a + f, b - f, y0, y0 + f, 0.0, 0.04, CELL.trim)
	if not working_sash:   # the meeting rail belongs to the lower sash
		m.slab(back, u, v, n, a + f, b - f, mid - 0.025, mid + 0.025, 0.0, 0.03, CELL.trim)
	_reveals(m, o, u, n, a, b, y0, y1, d, false)   # the sill's top is the opening's floor
	# sill: a stone block from the frame out past the face, its top the opening's floor
	m.slab(o, u, v, n, a - 0.05, b + 0.05, y0 - 0.06, y0, -d, 0.05, CELL.lintel, 0.9)


static func _door(m: MassMesh, t: HouseMassTuning, o: Vector3, u: Vector3, n: Vector3, r: Rect2) -> void:
	var back: Vector3 = o - n * 0.08
	m.rect_cut(back, u, Vector3.UP, n, r.position.x, r.end.x, 0.0, r.end.y, CELL.back_door, 1.0, m.last_us, m.last_vs)
	_reveals(m, o, u, n, r.position.x, r.end.x, 0.0, r.end.y, 0.08)
	m.slab(o, u, Vector3.UP, n, r.position.x - 0.1, r.end.x + 0.1, r.end.y, r.end.y + 0.12, 0.0, 0.03, CELL.flashing, 0.9)


## An opening in the body, in the shape of the front's anchors (HouseAssembler._house_anchor): o the
## bottom centre on the wall face, w, h, out, right, depth (reveal), floor, key; kind window or
## door, level "rear" or "side"; wid the glass's window id (house_mass.gdshader, lit at night).
static func _anchor(o: Vector3, u: Vector3, n: Vector3, r: Rect2, depth: float, f: int, key: String, kind: String, wid: float) -> Dictionary:
	return {"o": o + u * (r.position.x + r.size.x * 0.5) + Vector3.UP * r.position.y, "w": r.size.x, "h": r.size.y,
		"out": n, "right": Vector3.UP.cross(n).normalized(), "depth": depth, "floor": f, "key": key, "kind": kind,
		"level": "rear" if key.begins_with("rear") else "side", "wid": wid}


## The four faces inside an opening, darker than the wall.
## Their edges on the wall face are split on the wall's own grid lines (MassMesh.last_us / last_vs:
## call after the wall), so they share the brick's corners and no hairline crack opens at a distance.
static func _reveals(m: MassMesh, o: Vector3, u: Vector3, n: Vector3, a: float, b: float, y0: float, y1: float, d: float,
		bottom: bool = true) -> void:
	var v := Vector3.UP
	var cu: Array = m.last_us
	var cv: Array = m.last_vs
	m.rect_cut(o + u * a, -n, v, u, 0.0, d, y0, y1, CELL.parging, 0.7, [], cv)
	m.rect_cut(o + u * b, n, v, -u, -d, 0.0, y0, y1, CELL.parging, 0.7, [], cv)
	m.rect_cut(o + v * y1, u, -n, -v, a, b, 0.0, d, CELL.parging, 0.55, cu, [])
	if bottom:
		m.rect_cut(o + v * y0, u, n, v, a, b, -d, 0.0, CELL.parging, 0.8, cu, [])


## Side and rear wall colliders. The rear wall is solid except at the windows that open onto a fire
## escape (house meta "fire_escape" window_keys), so a player can climb out once the sash is up;
## the interior hangs a SashWindow there whose sash carries the collider.
static func _collide(body: StaticBody3D, hx: float, depth: float, top_y: float, par: float, wall: float,
		house: Node3D = null, anchors: Array = []) -> void:
	_box(body, Vector3(wall, par, depth), Vector3(-hx + wall * 0.5, par * 0.5, -depth * 0.5))
	_box(body, Vector3(wall, par, depth), Vector3(hx - wall * 0.5, par * 0.5, -depth * 0.5))
	var holes: Array = []
	if house and house.has_meta("fire_escape"):
		var keys: Array = (house.get_meta("fire_escape") as Dictionary).window_keys
		for a: Dictionary in anchors:
			if keys.has(a.key):
				var o: Vector3 = a.o
				holes.append(Rect2(o.x - float(a.w) * 0.5, o.y, float(a.w), float(a.h)))
	# the rear wall cut into a grid on the holes' edges, keeping every cell outside them
	var xs: Array[float] = [-hx, hx]
	var ys: Array[float] = [0.0, par]
	for h: Rect2 in holes:
		xs.append_array([h.position.x, h.end.x])
		ys.append_array([h.position.y, h.end.y])
	xs.sort()
	ys.sort()
	var zc: float = -depth + wall * 0.5
	for i in xs.size() - 1:
		var j: int = 0
		while j < ys.size() - 1:
			var w: float = xs[i + 1] - xs[i]
			var mid := Vector2((xs[i] + xs[i + 1]) * 0.5, (ys[j] + ys[j + 1]) * 0.5)
			var open: bool = w < 0.001 or ys[j + 1] - ys[j] < 0.001
			for h: Rect2 in holes:
				open = open or h.has_point(mid)
			if open:
				j += 1
				continue
			var y0: float = ys[j]
			while j < ys.size() - 1:   # merge the column's solid cells upward into one box
				var m2 := Vector2(mid.x, (ys[j] + ys[j + 1]) * 0.5)
				var hit: bool = false
				for h: Rect2 in holes:
					hit = hit or h.has_point(m2)
				if hit:
					break
				j += 1
			_box(body, Vector3(w, ys[j] - y0, wall), Vector3(mid.x, (y0 + ys[j]) * 0.5, zc))


static func _box(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = pos
	body.add_child(cs)


static func _material() -> ShaderMaterial:
	if _mat:
		return _mat
	_mat = ShaderMaterial.new()
	_mat.shader = load(SHADER)
	_mat.set_shader_parameter("atlas", load(ATLAS))
	if ResourceLoader.exists(WORLD_TUNING):
		var wt: Resource = load(WORLD_TUNING)
		_mat.set_shader_parameter("lit_by_hour", wt.get("lit_by_hour"))
		_mat.set_shader_parameter("lit_window_share", wt.get("lit_window_share"))
	return _mat


static func _weighted(rng: RandomNumberGenerator, weights: Dictionary) -> Variant:
	var total: float = 0.0
	for k in weights:
		total += float(weights[k])
	var roll: float = rng.randf() * total
	for k in weights:
		roll -= float(weights[k])
		if roll <= 0.0:
			return k
	return weights.keys()[-1]
