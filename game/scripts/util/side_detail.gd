class_name SideDetail
extends RefCounted
## What fills a row end's exposed side wall (developer, 2026-12-11: the big side walls were too
## blank; fill them naturally without it feeling generic). Each house rolls its own mix from what
## such walls really carry, so two row ends rarely share one: a chimney breast stepping out and up
## past the coping; windows from when the end faced a street, bricked up later with their sills and
## lintels left; cast-iron tie-rod plates at the floor lines; iron bars on lot-line windows; a faded
## hand-painted ad high up (wall_sign_atlas.png: Port Carver brands, bible 01); and at street level,
## rollered buff paint over old graffiti with new tags on and around it.
## plan() runs before the wall is built (bricked-up windows are holes in it) and keeps every feature
## clear of the others; build() draws them once the wall and its pipes are down.
## Wall coordinates: u back from the front face (m), v up; the wall's outward normal is (side, 0, 0).

const CELL: Dictionary = HouseMass.CELL
const INDEX_PATH: String = "res://assets/textures/wall_sign_index.json"
const ATLAS_PATH: String = "res://assets/textures/wall_sign_atlas.png"
const SHADER: String = "res://shaders/wall_paint.gdshader"
const ATLAS_PX: Vector2 = Vector2(512.0, 640.0)
const PX_PER_M: float = 64.0
const SIGN_LIFT_M: float = 0.012 ## signs sit above the parging patches (at most 1 cm)
const STREET_LIFT_M: float = 0.028 ## street paint sits above a demolished neighbour's plaster too
const BRICKS: Array[String] = ["brick_red", "brick_sooty", "brick_buff"]

static var _index: Dictionary
static var _mat: ShaderMaterial


## The layout of one side. lots: the lot-line windows (Rect2 in wall u, v). For a party side,
## everything is empty. Keys: occ (Rect2s nothing else may cross), bricked, breast (Rect2, empty if
## none), ghost_h (height of a demolished neighbour's plaster, 0 if none), conduit (u at the meter,
## u where the run ends), flue_u (-1 if none), sign, buffs, tags, stars, bars.
static func plan(t: HouseMassTuning, rng: RandomNumberGenerator, kind: String, depth: float, par: float, top_y: float,
		floor_y: Array, lots: Array) -> Dictionary:
	var p: Dictionary = {"depth": depth, "occ": [], "bricked": [], "breast": Rect2(), "ghost_h": 0.0, "conduit": Vector2(-1, -1),
		"flue_u": -1.0, "sign": {}, "buffs": [], "tags": [], "stars": false, "bars": false}
	if kind != "exposed":
		return p
	var occ: Array = p.occ
	for r: Rect2 in lots:
		occ.append(r.grow(0.25))
	# conduit from a meter near the back, up under the corbel and along to the front third
	var uc: float = depth - rng.randf_range(1.0, 2.5)
	var u1: float = rng.randf_range(2.0, depth * 0.5)
	p.conduit = Vector2(uc, u1)
	occ.append(Rect2(uc - 0.3, 0.9, 0.6, par - 0.3 - 0.9))
	occ.append(Rect2(minf(uc, u1) - 0.15, par - 0.65, absf(uc - u1) + 0.3, 0.4))
	# an old stove flue on brackets, from the second floor up past the coping
	if rng.randf() < 0.5:
		for k in 8:
			var fu: float = rng.randf_range(depth * 0.35, depth * 0.75)
			var r := Rect2(fu - 0.35, 3.1, 0.7, par - 3.1)
			if _free(occ, r):
				p.flue_u = fu
				occ.append(r)
				break
	if rng.randf() < t.breast_chance:
		var w: float = rng.randf_range(t.breast_w_m.x, t.breast_w_m.y)
		for k in 10:
			var bu: float = rng.randf_range(2.0, depth - 2.0 - w)
			var r := Rect2(bu, 0.0, w, par + 2.0)
			if _free(occ, r.grow(0.3)):
				p.breast = r
				occ.append(r.grow(0.3))
				break
	# bricked-up windows: one or two columns, each a run of floors, the size of the rear windows
	if rng.randf() < t.bricked_chance:
		for col in rng.randi_range(1, 2):
			var bu: float = rng.randf_range(1.5, depth - 1.5 - t.rear_window_m.x)
			var f0: int = rng.randi_range(0, maxi(floor_y.size() - 2, 0))
			var f1: int = rng.randi_range(f0, floor_y.size() - 1)
			for f in range(f0, f1 + 1):
				var fy: float = float(floor_y[f])
				var r := Rect2(bu, fy + t.rear_sill_m, t.rear_window_m.x, t.rear_window_m.y)
				if r.end.y > top_y - 0.3 or not _free(occ, r.grow(0.3)):
					continue
				p.bricked.append(r)
				occ.append(r.grow(0.3))
	if rng.randf() < t.ghost_chance:
		p.ghost_h = rng.randf_range(minf(5.5, top_y - 1.0), maxf(top_y - 1.0, 5.6))
	# the painted ad: high, above the plaster of a pulled-down neighbour if there was one
	if rng.randf() < t.sign_chance:
		var signs: Array = index().signs
		var s: Dictionary = signs[0]   # old hand-lettered signs twice as often as the one newer job
		var total: float = 0.0
		for c: Dictionary in signs:
			total += 1.0 if c.era == "old" else 0.5
		var roll: float = rng.randf() * total
		for c: Dictionary in signs:
			roll -= 1.0 if c.era == "old" else 0.5
			if roll <= 0.0:
				s = c
				break
		var vmin: float = maxf(float(floor_y[1]) if floor_y.size() > 1 else 2.6, 2.6)
		if p.ghost_h > 0.0:
			vmin = maxf(vmin, float(p.ghost_h) + 0.3)
		for scale: float in [rng.randf_range(t.sign_scale.x, t.sign_scale.y), 1.0]:   # never smaller: the small print must read
			var sw: float = s.px[2] / PX_PER_M * scale
			var sh: float = s.px[3] / PX_PER_M * scale
			var vmax: float = par - 0.7 - sh
			if vmax < vmin or depth - 1.6 < sw:
				continue
			for k in 16:
				var r := Rect2(rng.randf_range(0.8, depth - 0.8 - sw), rng.randf_range(vmin, vmax), sw, sh)
				if _free(occ, r):
					p.sign = {"rect": r, "px": s.px,
						"age": rng.randf_range(0.3, 0.5) if s.era == "old" else rng.randf_range(0.05, 0.25)}
					occ.append(r)
					break
			if not (p.sign as Dictionary).is_empty():
				break
	# street level: buff paint rolled over old tags, then new tags, some on the buff
	for k in rng.randi_range(t.buff_patches.x, t.buff_patches.y):
		var w: float = rng.randf_range(1.2, 2.6)
		var r := Rect2(rng.randf_range(0.6, depth - 0.6 - w), rng.randf_range(0.15, 0.4), w, rng.randf_range(1.0, 2.0))
		if _free(occ, r):
			p.buffs.append({"rect": r, "tint": t.buff_tints[rng.randi_range(0, t.buff_tints.size() - 1)],
				"age": rng.randf_range(0.0, 0.3)})
	var tags: Array = index().tags
	for k in rng.randi_range(t.tags.x, t.tags.y):
		var cu: float = rng.randf_range(1.2, depth - 1.2)
		var cv: float = rng.randf_range(1.1, 1.6)
		if not p.buffs.is_empty() and rng.randf() < 0.5:   # a new tag on the fresh buff, as it always goes
			var b: Rect2 = (p.buffs[rng.randi_range(0, p.buffs.size() - 1)] as Dictionary).rect
			cu = b.get_center().x
			cv = clampf(b.get_center().y, 1.0, 1.7)
		if _free(occ, Rect2(cu - 0.7, cv - 0.4, 1.4, 0.8)):
			p.tags.append({"rect": Rect2(cu - 1.0, cv - 1.0, 2.0, 2.0), "px": (tags[rng.randi_range(0, tags.size() - 1)] as Dictionary).px,
				"age": rng.randf_range(0.0, 0.6), "flip": false})
	p.stars = rng.randf() < t.tie_rod_chance
	p.bars = not lots.is_empty() and rng.randf() < t.bars_chance
	return p


static func _free(occ: Array, r: Rect2) -> bool:
	for o: Rect2 in occ:
		if o.intersects(r):
			return false
	return true


static func index() -> Dictionary:
	if _index.is_empty():
		_index = JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
	return _index


## Draws the side's features into m (geometry), paint (the painted pieces) and body (the breast's
## collider). sd is the side (-1 left, 1 right), hx half the front's width, p the side's plan.
static func build(m: MassMesh, paint: SurfaceTool, body: StaticBody3D, t: HouseMassTuning, rng: RandomNumberGenerator,
		sd: int, hx: float, par: float, floor_y: Array, brick: int, lots: Array, p: Dictionary) -> void:
	var o := Vector3(sd * hx, 0, 0)
	var u := Vector3(0, 0, -1)
	var n := Vector3(sd, 0, 0)
	var v := Vector3.UP
	# bricked-up windows: infill set back in a brick that doesn't match, the old sill and lintel left
	m.last_us = p.grid_u
	m.last_vs = p.grid_v
	var others: Array = BRICKS.map(func(b: String) -> int: return int(CELL[b])).filter(func(c: int) -> bool: return c != brick)
	# mostly common red or sooty brick (buff only on a red wall, where it reads as brick, not boards)
	var infill: int = CELL.parging if rng.randf() < 0.2 else int(others[rng.randi_range(0, others.size() - 1)])
	if infill == CELL.brick_buff and brick != CELL.brick_red:
		infill = CELL.brick_red
	for r: Rect2 in p.bricked:
		var rec: float = t.bricked_recess_m
		m.rect(o, u, v, n, r.position.x, r.end.x, r.position.y, r.end.y, infill, 0.8, par, -rec)
		HouseMass._reveals(m, o, u, n, r.position.x, r.end.x, r.position.y, r.end.y, rec, false)
		m.slab(o, u, v, n, r.position.x - 0.05, r.end.x + 0.05, r.position.y - 0.06, r.position.y, -rec, 0.05, CELL.lintel, 0.9)
		m.slab(o, u, v, n, r.position.x - 0.08, r.end.x + 0.08, r.end.y, r.end.y + 0.18, 0.0, 0.05, CELL.lintel)
	var b: Rect2 = p.breast
	if b.size.x > 0.0:
		_breast(m, body, t, sd, hx, par, b, brick)
	if p.stars:
		_tie_rods(m, t, o, u, v, n, floor_y, p)
	if p.bars:
		for r: Rect2 in lots:
			_bars(m, o, u, v, n, r)
	# paint
	var s: Dictionary = p.sign
	if not s.is_empty():
		_paint_quad(paint, o, u, n, sd, s.rect, s.px, Color(1, 1, 1, float(s.age)), SIGN_LIFT_M)
	var lift: float = STREET_LIFT_M
	for bf: Dictionary in p.buffs:
		var tint: Color = bf.tint
		_paint_quad(paint, o, u, n, sd, bf.rect, index().buff.px, Color(tint, float(bf.age)), lift)
		lift += 0.001
	for tg: Dictionary in p.tags:
		_paint_quad(paint, o, u, n, sd, tg.rect, tg.px, Color(1, 1, 1, float(tg.age)), lift)
		lift += 0.001


## A chimney breast: brick standing proud of the wall from the ground, a stack above the coping
## with a stone cap and two pots.
static func _breast(m: MassMesh, body: StaticBody3D, t: HouseMassTuning, sd: int, hx: float, par: float, b: Rect2,
		brick: int) -> void:
	var x0: float = sd * hx
	var x1: float = sd * (hx + t.breast_out_m)
	var lo_x: float = minf(x0, x1)
	var hi_x: float = maxf(x0, x1)
	var inner: String = "-x" if sd > 0 else "+x"
	var z0: float = -b.end.x
	var z1: float = -b.position.x
	var cop: float = par + t.coping_h_m
	var top: float = par + t.stack_m
	m.box(Vector3(lo_x, 0.0, z0), Vector3(hi_x, cop, z1), brick, [inner, "+y", "-y"])
	# the stack sits on the coping and runs back over the wall's thickness; it is seen from the roof on all four sides
	var sx0: float = sd * (hx - t.wall_m * 0.5)
	m.box(Vector3(minf(sx0, x1), cop, z0), Vector3(maxf(sx0, x1), top, z1), brick, ["-y"])
	m.box(Vector3(minf(sx0, x1) - 0.05, top, z0), Vector3(maxf(sx0, x1) + 0.05, top + 0.1, z1), CELL.coping)
	var cx: float = (sx0 + x1) * 0.5
	var pots: int = 2 if b.size.x > 1.2 else 1
	for k in pots:
		var cz: float = lerpf(z0, z1, (k + 1.0) / (pots + 1.0))
		var base := Vector3(cx, top + 0.1, cz)
		var h: float = 0.3 + 0.08 * k
		m.tube([base, base + Vector3.UP * h], [0.1, 0.085], CELL.lintel, false, 0.85)
		m.ring_cap(base + Vector3.UP * h, Vector3.UP, 0.055, 0.085, CELL.lintel, 0.95)
		m.ring_cap(base + Vector3.UP * (h - 0.06), Vector3.UP, 0.0, 0.055, CELL.tar, 0.3)   # the bore, sooted
		m.tube([base + Vector3.UP * h, base + Vector3.UP * (h - 0.06)], [0.055, 0.055], CELL.tar, false, 0.4, 8, true)
	HouseMass._box(body, Vector3(hi_x - lo_x, top + 0.1, z1 - z0), Vector3((lo_x + hi_x) * 0.5, (top + 0.1) * 0.5, (z0 + z1) * 0.5))


## Cast-iron tie-rod plates along each upper floor line, a cross on a boss, clear of everything else.
static func _tie_rods(m: MassMesh, t: HouseMassTuning, o: Vector3, u: Vector3, v: Vector3, n: Vector3, floor_y: Array,
		p: Dictionary) -> void:
	var depth: float = float(p.depth)
	for f in range(1, floor_y.size()):
		var y: float = float(floor_y[f]) + 0.3
		var cu: float = 1.2
		while cu < depth - 1.0:
			if _free(p.occ, Rect2(cu - 0.25, y - 0.25, 0.5, 0.5)):
				m.slab(o, u, v, n, cu - 0.025, cu + 0.025, y - 0.17, y + 0.17, 0.0, 0.02, CELL.iron, 0.9)
				m.slab(o, u, v, n, cu - 0.17, cu - 0.025, y - 0.025, y + 0.025, 0.0, 0.016, CELL.iron, 0.9)
				m.slab(o, u, v, n, cu + 0.025, cu + 0.17, y - 0.025, y + 0.025, 0.0, 0.016, CELL.iron, 0.9)
				var c: Vector3 = o + u * cu + v * y
				m.tube([c + n * 0.02, c + n * 0.05], [0.03, 0.022], CELL.iron, true)
			cu += t.tie_rod_every_m


## Iron bars set in a window's reveal: uprights and two flat rails.
static func _bars(m: MassMesh, o: Vector3, u: Vector3, v: Vector3, n: Vector3, r: Rect2) -> void:
	var count: int = maxi(int(r.size.x / 0.12), 3)
	for k in range(1, count):
		var c: Vector3 = o + u * (r.position.x + r.size.x * k / count) - n * 0.03
		m.pipe(c + v * r.position.y, c + v * r.end.y, 0.009, CELL.iron, false)
	for y: float in [r.position.y + 0.18, r.end.y - 0.18]:
		m.slab(o, u, v, n, r.position.x, r.end.x, y - 0.02, y + 0.02, -0.045, -0.015, CELL.iron, 0.9)


## A painted piece: a quad lift off the wall over rect (wall u, v), its atlas rect px [x, y, w, h],
## reading left to right as the viewer faces the wall. UV2 is the wall's own metres, for the bond.
static func _paint_quad(st: SurfaceTool, o: Vector3, u: Vector3, n: Vector3, sd: int, r: Rect2, px: Array, c: Color,
		lift: float) -> void:
	var a0 := Vector2(float(px[0]), float(px[1])) / ATLAS_PX
	var a1 := Vector2(float(px[0]) + float(px[2]), float(px[1]) + float(px[3])) / ATLAS_PX
	# the viewer's right is +u on the right side (normal +x), -u on the left
	var corner := func(cu: float, cv: float) -> Array:
		var s: float = (cu - r.position.x) / r.size.x
		if sd < 0:
			s = 1.0 - s
		var tv: float = (r.end.y - cv) / r.size.y
		return [o + u * cu + Vector3.UP * cv + n * lift, Vector2(lerpf(a0.x, a1.x, s), lerpf(a0.y, a1.y, tv)), Vector2(cu, cv)]
	var q: Array = [corner.call(r.position.x, r.position.y), corner.call(r.position.x, r.end.y),
		corner.call(r.end.x, r.end.y), corner.call(r.end.x, r.position.y)]
	if u.cross(Vector3.UP).dot(n) < 0.0:   # wind clockwise as seen from outside
		q.reverse()
	for k: Array in [q[0], q[1], q[2], q[0], q[2], q[3]]:
		st.set_color(c)
		st.set_normal(n)
		st.set_uv(k[1])
		st.set_uv2(k[2])
		st.add_vertex(k[0])


static func material() -> ShaderMaterial:
	if _mat:
		return _mat
	_mat = ShaderMaterial.new()
	_mat.shader = load(SHADER)
	_mat.set_shader_parameter("atlas", load(ATLAS_PATH))
	return _mat
