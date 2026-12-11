class_name FrontDresser
extends RefCounted
## Dresses one building front from FrontDressingCatalog (data/tuning/front_dressing.tres): window
## coverings for every pane and pieces of the front dressing kit wherever they fit. Works from the
## front's openings (anchors, which every facade module exports: rowhouse_kit.py writes
## data/buildings/rowhouse_anchors.json and HouseAssembler moves them into house space), so it dresses
## any building whose modules export anchors, at any width, height or mirror.
##
## plan() only decides; HouseAssembler builds what it returns into the house's merged mesh. The same
## seed always gives the same front.

const CATALOG_PATH: String = "res://data/tuning/front_dressing.tres"
const SILL_DROP: float = 0.15     ## a window's stone sill and the trim below the opening
const SIDE_TRIM: float = 0.18     ## the reveal's trim and head moulding past the opening's sides
const EDGE_M: float = 0.3         ## party-wall piers and downspout at each end of the front


## anchors: HouseAssembler's house-space openings ({kind, o, right, out, w, h, head_top, glass_y,
## floor, level, key, ...}). info: {width, top_y, floor_y (Array of each floor's base height)}.
## Returns {covers: {key: Vector3i(covering, colour, drawn)}, pieces: [{id, scene, xf, paint,
## collide}], households: {floor: kind}, door: {leaf, build, key, paint}} (door only on fronts that
## have one).
static func plan(anchors: Array, info: Dictionary, district: String, rng_seed: int,
		catalog: FrontDressingCatalog = null) -> Dictionary:
	var c: FrontDressingCatalog = catalog if catalog else load(CATALOG_PATH) as FrontDressingCatalog
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var out: Dictionary = {"covers": {}, "pieces": [], "households": {}}
	var wins: Array = anchors.filter(func(a: Dictionary) -> bool: return a.kind == "window" or a.kind == "basement")
	var doors: Array = anchors.filter(func(a: Dictionary) -> bool: return a.kind == "door")
	# one household per floor; the basement goes with the ground floor
	var floors: Array = []
	for a in wins:
		var f: int = _household_floor(a)
		if not floors.has(f):
			floors.append(f)
	floors.sort()
	var weights: Dictionary = c.household_weights.get(district, c.household_weights["default"])
	var palette_pick: Dictionary = {}
	for f in floors:
		var kind: String = _weighted(rng, weights)
		out.households[f] = kind
		palette_pick[f] = rng.randi_range(0, c.cover_colors.size() - 1)
	# coverings
	for f in floors:
		var kind: String = out.households[f]
		var cw: Dictionary = c.household_covers.get(kind, {-1: 1.0})
		var main: int = int(_weighted(rng, cw))
		for a in wins:
			if _household_floor(a) != f:
				continue
			var t: int = main if rng.randf() >= c.miss_chance else int(_weighted(rng, cw))
			if t < 0:
				continue
			var r: Vector2i = c.cover_drawn.get(t, Vector2i(7, 7))
			out.covers[a.key] = Vector3i(t, palette_pick[f], rng.randi_range(r.x, r.y))
	# what's on each window and wall so far
	var taken: Dictionary = {}     # window key -> Array of piece ids
	var walls: Array[Rect2] = _wall_obstacles(anchors, info)
	for p: Dictionary in c.pieces:
		var chance: float = float(p.districts.get(district, p.districts.get("default", 0.0)))
		if chance <= 0.0:
			continue
		match String(p.mount):
			"door_side":
				if not doors.is_empty() and rng.randf() < chance:
					_door_piece(rng, c, p, doors[0], out, walls)
			"wall":
				for f in floors:
					if p.households.has(out.households[f]) and rng.randf() < chance:
						_wall_piece(rng, c, p, f, wins, info, out, walls)
			_:
				for f in floors:
					if not p.households.has(out.households[f]) or rng.randf() >= chance:
						continue
					var fits: Array = wins.filter(func(a: Dictionary) -> bool:
						return _household_floor(a) == f and _fits(p, a, anchors, info, taken))
					if fits.is_empty():
						continue
					if p.per == "one":
						fits = [fits[rng.randi_range(0, fits.size() - 1)]]
					var paint: Variant = _paint(rng, c, p)
					for a in fits:
						out.pieces.append(_window_piece(rng, p, a, paint))
						taken.get_or_add(a.key, []).append(p.id)
						walls.append(_piece_rect(p, a))
						if p.id == "board_up":
							out.covers.erase(a.key)
	if not doors.is_empty() and out.households.has(0):
		out["door"] = _door_leaf(c, doors[0], String(out.households[0]), rng_seed)
	return out


## The front door leaf for the street-level household. Its own generator, so adding doors did not
## reshuffle the coverings and pieces of fronts that were already approved.
static func _door_leaf(c: FrontDressingCatalog, door: Dictionary, household: String, rng_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed ^ 0x5D00
	var w: Dictionary = (c.door_leaves.get(household, c.door_leaves["plain"]) as Dictionary).duplicate()
	if float(door.get("leaf_d", 0.25)) < c.altered_below_m:
		for id: String in w:
			if id == "door_panel4" or id == "door_brownstone":
				w[id] = float(w[id]) * c.altered_wood
		# whoever altered the front put in the aluminium door, even if an old-timer lives there now
		w["door_alu"] = maxf(float(w.get("door_alu", 0.0)), 1.0) * c.altered_alu
	var leaf: String = String(_weighted(rng, w))
	return {"leaf": leaf, "build": c.door_builds.get(leaf, &"solid"), "key": door.key,
		"paint": not c.unpainted_leaves.has(leaf)}


static func _household_floor(a: Dictionary) -> int:
	return 0 if a.level == "basement" else int(a.floor)


## Whether piece p can go on window a: its size, its floor, and what is already there.
static func _fits(p: Dictionary, a: Dictionary, anchors: Array, info: Dictionary, taken: Dictionary) -> bool:
	if not (p.floors as Array).has(a.level):
		return false
	var fw: Vector2 = p.get("fit_w", Vector2(0, 99))
	var fh: Vector2 = p.get("fit_h", Vector2(0, 99))
	if a.w < fw.x or a.w > fw.y or a.h < fh.x or a.h > fh.y:
		return false
	var here: Array = taken.get(a.key, [])
	if here.has("board_up"):
		return false
	for id in here:
		if (p.get("excludes", []) as Array).has(id):
			return false
	if p.mount == "in_window" and here.any(func(id: String) -> bool: return id.begins_with("sign") or id == "box_fan"):
		return false
	if p.mount == "window_face" and (here.has("grille") or here.has("board_up")):
		return false
	if p.id == "grille" and (a.get("grille", false) or a.get("shutters", false)):
		return false   # the module already has bars, or shutters fold back over the spot
	if p.has("clear_above") and _room_above(a, anchors, info) < float(p.clear_above):
		return false
	if p.mount == "window_sill" and p.id == "planter" and _room_below(a, anchors) < 0.45:
		return false
	return true


## Wall height free above a window's head moulding: up to the next opening's sill or the cornice.
static func _room_above(a: Dictionary, anchors: Array, info: Dictionary) -> float:
	var top: float = a.o.y + a.h + float(a.get("head_top", 0.0))
	var limit: float = float(info.get("top_y", 99.0))
	for b in anchors:
		if b.o.y > a.o.y + 0.1 and absf(b.o.x - a.o.x) < (a.w + b.w) * 0.5 + 0.2:
			limit = minf(limit, b.o.y - SILL_DROP)
	return limit - top


static func _room_below(a: Dictionary, anchors: Array) -> float:
	var floor_y: float = -99.0
	for b in anchors:
		if b.o.y < a.o.y - 0.1 and absf(b.o.x - a.o.x) < (a.w + b.w) * 0.5 + 0.2:
			floor_y = maxf(floor_y, b.o.y + b.h + float(b.get("head_top", 0.0)))
	return a.o.y - SILL_DROP - maxf(floor_y, 0.0)


static func _window_piece(rng: RandomNumberGenerator, p: Dictionary, a: Dictionary, paint: Variant) -> Dictionary:
	var up := Vector3.UP
	var outv: Vector3 = a.out
	var right: Vector3 = up.cross(outv).normalized()
	var pad: Vector2 = p.get("pad", Vector2.ZERO)
	var sx: float = 1.0
	var sy: float = 1.0
	match String(p.get("stretch", "")):
		"x":
			sx = (a.w + pad.x) / (1.0 + pad.x)
		"xy":
			sx = a.w + pad.x
			sy = a.h + pad.y
	var origin: Vector3 = a.o
	match String(p.mount):
		"window_head":
			origin += up * (a.h + float(a.get("head_top", 0.0)))
		"window_face":
			origin -= up * (pad.y * 0.5)
		"in_window":
			origin -= outv * (float(a.get("glass_y", 0.06)) - 0.004)
			if String(p.id).begins_with("sign"):
				var slack: float = maxf(a.w * 0.5 - 0.3, 0.0)
				origin += right * rng.randf_range(-slack, slack) + up * 0.12
		"window_sill":
			if p.id == "ac_unit":   # the street kit's unit: origin at its base centre, 0.5 m deep
				origin += outv * (0.25 - float(a.get("glass_y", 0.06)))
	var basis := Basis(right * sx, up * sy, outv)
	return {"id": p.id, "scene": p.scene, "xf": Transform3D(basis, origin), "paint": paint,
		"collide": p.get("collide", false), "on": a.key}


## The wall space a window piece takes, so wall pieces keep clear of it.
static func _piece_rect(p: Dictionary, a: Dictionary) -> Rect2:
	var x0: float = a.o.x - a.w * 0.5 - 0.2
	match String(p.mount):
		"window_head":
			return Rect2(x0, a.o.y + a.h, a.w + 0.4, float(a.get("head_top", 0.0)) + 0.65)
		"window_sill":
			return Rect2(x0, a.o.y - 0.5, a.w + 0.4, 0.5 if p.id != "ac_unit" else 1.1)
	return Rect2(x0, a.o.y - 0.1, a.w + 0.4, a.h + 0.2)


## Rectangles on the flat front (x across, y up, house space) that wall pieces must keep off.
static func _wall_obstacles(anchors: Array, info: Dictionary) -> Array[Rect2]:
	var rs: Array[Rect2] = []
	var hw: float = float(info.get("width", 7.0)) * 0.5
	var top: float = float(info.get("top_y", 99.0))
	rs.append(Rect2(-hw - 1.0, -1.0, 1.0 + EDGE_M, top + 2.0))
	rs.append(Rect2(hw - EDGE_M, -1.0, 1.0 + EDGE_M, top + 2.0))
	rs.append(Rect2(-hw - 1.0, top - 0.2, 2.0 * hw + 2.0, 10.0))
	for a in anchors:
		var flat: bool = absf(a.o.z) < 0.05 and a.out.z > 0.99
		if not flat:   # a bay: keep the whole projection clear, every floor
			rs.append(Rect2(a.o.x - a.w * 0.5 - 0.6, -1.0, a.w + 1.2, top + 2.0))
			continue
		match String(a.kind):
			"door":
				var side: float = 0.35 if a.get("cols", false) else 0.12
				rs.append(Rect2(a.o.x - a.w * 0.5 - side, a.o.y - 0.05, a.w + 2.0 * side, a.h + 0.45))
				var lamp: Vector3 = a.get("lamp", a.o)
				rs.append(Rect2(lamp.x - 0.12, a.o.y + 1.85, 0.24, 0.4))
				if a.o.y > 0.3:   # the stoop and its railings, below hand height on either side of the door
					rs.append(Rect2(a.o.x - 0.98, -1.0, 1.96, a.o.y + 2.05))
			_:
				rs.append(Rect2(a.o.x - a.w * 0.5 - SIDE_TRIM, a.o.y - SILL_DROP, a.w + 2.0 * SIDE_TRIM,
					a.h + float(a.get("head_top", 0.0)) + SILL_DROP + 0.05))
	return rs


static func _free(walls: Array[Rect2], r: Rect2) -> bool:
	for w in walls:
		if w.intersects(r):
			return false
	return true


## House numbers, mailboxes and the buzzer: beside the door, away from the lamp first.
static func _door_piece(rng: RandomNumberGenerator, c: FrontDressingCatalog, p: Dictionary, door: Dictionary,
		out: Dictionary, walls: Array[Rect2]) -> void:
	# (scene, wall size) to try, best first
	var tries: Array = []
	if p.has("variants"):
		tries.append([String(p.scene) % rng.randi_range(0, int(p.variants) - 1), p.size])
	elif p.get("per_household", false) or p.get("needs_split", false):
		var n: int = 0
		for f in out.households:
			n += 0 if out.households[f] == "vacant" else 1
		if p.get("needs_split", false):
			if n < 2:
				return
			tries.append([p.scene, p.size])
		else:
			# one box per apartment, stacked; where the stack won't fit, fewer (the rest are inside)
			for k in range(clampi(n, 1, 3), 0, -1):
				tries.append([String(p.scene) % k, Vector2(p.size.x, 0.4 * k)])
	else:
		tries.append([p.scene, p.size])
	var lamp: Vector3 = door.get("lamp", door.o)
	var away: float = -signf(lamp.x - door.o.x)
	var side_gap: float = (0.35 if door.get("cols", false) else 0.12) + 0.06
	var paint: Variant = _paint(rng, c, p)
	for t in tries:
		var size: Vector2 = t[1]
		for s in [away, -away]:
			for dy in [0.0, -0.3, 0.3, -0.55]:
				for k in 8:
					var y: float = door.o.y + p.at.y + dy
					var x: float = door.o.x + s * (door.w * 0.5 + side_gap + size.x * 0.5 + 0.1 * k)
					var r := Rect2(x - size.x * 0.5, y, size.x, size.y)
					if y >= door.o.y + 0.75 and _free(walls, r):
						walls.append(r)
						out.pieces.append({"id": p.id, "scene": t[0], "paint": paint, "collide": false,
							"xf": Transform3D(Basis.IDENTITY, Vector3(x, y, door.o.z))})
						return


## A dish or a flag on a household's floor: between two of its windows, where nothing else is.
static func _wall_piece(rng: RandomNumberGenerator, c: FrontDressingCatalog, p: Dictionary, f: int, wins: Array,
		info: Dictionary, out: Dictionary, walls: Array[Rect2]) -> void:
	var own: Array = wins.filter(func(a: Dictionary) -> bool:
		return int(a.floor) == f and a.level != "basement" and absf(a.o.z) < 0.05)
	if own.is_empty():
		return
	var size: Vector2 = p.size
	var base_y: float = (own[0].o.y as float)
	var ys: Array = [base_y + 1.35, base_y + 0.9] if p.id == "sat_dish" else [base_y + 1.9]
	var xs: Array = []
	var hw: float = float(info.get("width", 7.0)) * 0.5
	for a in own:
		xs.append(a.o.x - a.w * 0.5 - 0.45)
		xs.append(a.o.x + a.w * 0.5 + 0.45)
	for i in range(xs.size() - 1, 0, -1):   # shuffle with our own rng (Array.shuffle uses the global seed)
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = xs[i]
		xs[i] = xs[j]
		xs[j] = tmp
	for y in ys:
		for x in xs:
			if absf(x) > hw - EDGE_M - size.x * 0.5:
				continue
			var r := Rect2(x - size.x * 0.5, y - 0.1, size.x, size.y)
			if _free(walls, r):
				walls.append(r)
				out.pieces.append({"id": p.id, "scene": p.scene, "paint": _paint(rng, c, p), "collide": false,
					"xf": Transform3D(Basis.IDENTITY, Vector3(x, y, 0.0))})
				return


static func _paint(rng: RandomNumberGenerator, c: FrontDressingCatalog, p: Dictionary) -> Variant:
	var pal: Array = c.paints.get(p.get("paint", ""), [])
	return null if pal.is_empty() else pal[rng.randi_range(0, pal.size() - 1)]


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
