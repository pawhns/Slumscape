class_name RowhousePicker
extends RefCounted
## Picks a facade-kit house for every front along a row, for HouseAssembler.build(), so no street
## looks like the next: the district's wall recipe decides what a front is built of, the type follows
## from that, a type never repeats within RowhouseVariety.min_type_gap houses, neighbours never share
## a silhouette (type, ground, cornice, floors, areaway), and door, trim and cornice paint are each
## picked apart from the neighbour's. Same seed, same row.

const TUNING_PATH: String = "res://data/tuning/rowhouse_variety.tres"


## recipes: one district wall recipe per front (WorldBuildTuning.district_wall_recipes entries).
## floors: one floor count per front from the lot, or empty to walk them one up or down inside
## floor_range (the district's WorldBuildTuning.default_floor_ranges; zero uses the variety tuning).
## widths: each front's width in metres (split_run gives a mixed set that fills a lot); empty
## means every front is 7 m.
static func pick_row(recipes: Array, floors: Array, rng_seed: int, floor_range: Vector2i = Vector2i.ZERO,
		widths: Array = [], tuning: RowhouseVariety = null) -> Array[Dictionary]:
	var t: RowhouseVariety = tuning if tuning else load(TUNING_PATH) as RowhouseVariety
	var lo: int = floor_range.x if floor_range != Vector2i.ZERO else t.min_floors
	var hi: int = floor_range.y if floor_range != Vector2i.ZERO else t.max_floors
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var out: Array[Dictionary] = []
	var fl: int = rng.randi_range(lo, hi)
	for i in recipes.size():
		var recipe: Dictionary = recipes[i]
		if i < floors.size():
			fl = int(floors[i])
		elif i > 0:
			fl = _walk_floor(rng, fl, lo, hi)
		var width: float = float(widths[i]) if i < widths.size() else 7.0
		var spec: Dictionary = {}
		# never the same silhouette next door, and the street-level floor differs too where it can
		var fallback: Dictionary = {}
		for attempt in 12:
			spec = _pick_one(rng, t, recipe, fl, out, width)
			if out.is_empty():
				break
			var prev: Dictionary = out[-1]
			if _silhouette(spec) == _silhouette(prev):
				continue
			if fallback.is_empty():
				fallback = spec
			if spec.get("ground_type", spec["type"]) != prev.get("ground_type", prev["type"]):
				break
			spec = {}
		if spec.is_empty():
			spec = fallback if not fallback.is_empty() else _pick_one(rng, t, recipe, fl, out, width)
		_paint(rng, t, spec, out[-1] if not out.is_empty() else {})
		out.append(spec)
	return out


static func _walk_floor(rng: RandomNumberGenerator, prev: int, lo: int, hi: int) -> int:
	if hi <= lo:
		return lo
	if prev <= lo:
		return prev + 1
	if prev >= hi:
		return prev - 1
	return prev + (1 if rng.randf() < 0.5 else -1)


static func _pick_one(rng: RandomNumberGenerator, t: RowhouseVariety, recipe: Dictionary, fl: int,
		row: Array[Dictionary], width: float) -> Dictionary:
	var body: String = recipe.get("body", "brick_red")
	var module_w: float = _module_width(t, width)
	var at_width: Array = t.width_types.get(module_w, ["a", "b", "c", "d", "e"])
	var allowed: Array = _types_for(t, body).filter(func(x: String) -> bool: return at_width.has(x))
	if allowed.is_empty():
		allowed = at_width.filter(func(x: String) -> bool: return x != "c")
	var recent: Array = []
	for k in range(maxi(0, row.size() - t.min_type_gap), row.size()):
		recent.append(row[k]["type"])
	var fresh: Array = allowed.filter(func(x: String) -> bool: return not recent.has(x))
	var v: String = _weighted(rng, t.type_weights, fresh if not fresh.is_empty() else allowed)
	var spec: Dictionary = {"kit": "bld_mercer_rowhouse", "type": v, "floors": fl,
		"mirrored": rng.randf() < t.mirror_chance, "width": module_w, "stretch": width / module_w,
		"upper_h": snappedf(rng.randf_range(t.upper_h_range.x, t.upper_h_range.y), 0.05),
		"cornice_scale": snappedf(rng.randf_range(t.cornice_scale_range.x, t.cornice_scale_range.y), 0.05)}
	var own: Array = t.type_textures.get(v, ["brick_red", "cast_stone"])
	spec["body"] = own[0] if v == "b" else body   # a brownstone keeps its own stone
	var base: String = recipe.get("base", "")
	spec["stone"] = base if v != "b" and t.stone_bases.has(base) else own[1]
	if t.alterable_types.has(v) and rng.randf() < t.altered_ground_chance:
		spec["ground_type"] = "d"
	if t.flat_types.has(v):
		if rng.randf() < t.mansard_chance:
			spec["cornice_type"] = "m"
		elif rng.randf() < t.cornice_swap_chance:
			var others: Array = t.flat_types.filter(func(x: String) -> bool: return x != v and at_width.has(x))
			if not others.is_empty():
				spec["cornice_type"] = others[rng.randi_range(0, others.size() - 1)]
		if rng.randf() < t.attic_chance:
			spec["attic_h"] = snappedf(rng.randf_range(t.attic_range.x, t.attic_range.y), 0.05)
	var ground: String = spec.get("ground_type", v)
	spec["areaway"] = t.areaway_types.has(ground) and not t.no_areaway_widths.has(module_w) \
		and rng.randf() < t.areaway_chance
	spec["roof"] = 0
	if rng.randf() < t.roof_chance:
		spec["roof"] = 3 if t.masonry_free_types.has(v) else int(_weighted_key(rng, t.roof_weights))
	return spec


## The kit width a front is built from: the nearest one, so the stretch stays small.
static func _module_width(t: RowhouseVariety, width: float) -> float:
	var best: float = 7.0
	for k in t.width_weights:
		if absf(float(k) - width) < absf(best - width):
			best = float(k)
	return best


static func _weighted_key(rng: RandomNumberGenerator, weights: Dictionary) -> Variant:
	var total: float = 0.0
	for k in weights:
		total += float(weights[k])
	var r: float = rng.randf() * total
	for k in weights:
		r -= float(weights[k])
		if r < 0.0:
			return k
	return weights.keys()[-1]


## Splits a row run of length_m into fronts of the kit widths, mixed by width_weights, each
## stretched by the same small factor so they fill the run exactly. Same seed, same split.
static func split_run(length_m: float, rng_seed: int, tuning: RowhouseVariety = null) -> Array[float]:
	var t: RowhouseVariety = tuning if tuning else load(TUNING_PATH) as RowhouseVariety
	var out: Array[float] = []
	# a lot too short for one full front still gets one house; nothing else may go under min_front_m
	if length_m < t.min_front_m * 2.0:
		out.append(length_m)
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var best: Array[float] = []
	var best_err: float = INF
	var n_max: int = floori(length_m / t.min_front_m)
	var n0: int = clampi(roundi(length_m / 7.5), 1, n_max)
	for attempt in 40:
		var n: int = clampi(n0 + [0, 0, 0, -1, 1][attempt % 5], 1, n_max)
		var ws: Array[float] = []
		for i in n:
			ws.append(float(_weighted_key(rng, t.width_weights)))
		var fit: Array[float] = _fit(ws, length_m, t.min_front_m)
		var err: float = 0.0
		for i in n:
			err = maxf(err, absf(fit[i] / ws[i] - 1.0))
		if err < best_err:
			best_err = err
			best = fit
		if err <= t.max_stretch * 0.5:
			break
	return best


## Scales module widths to fill length_m exactly. Fronts that would shrink under min_m are held at
## min_m and the wider ones give up the difference (always possible while n * min_m <= length_m).
static func _fit(ws: Array[float], length_m: float, min_m: float) -> Array[float]:
	var held: Array[bool] = []
	held.resize(ws.size())
	held.fill(false)
	var out: Array[float] = []
	for pass_i in ws.size() + 1:
		var free_sum: float = 0.0
		var held_sum: float = 0.0
		for i in ws.size():
			if held[i]:
				held_sum += min_m
			else:
				free_sum += ws[i]
		var k: float = (length_m - held_sum) / free_sum if free_sum > 0.0 else 1.0
		out.clear()
		var changed: bool = false
		for i in ws.size():
			var w: float = min_m if held[i] else ws[i] * k
			if not held[i] and w < min_m - 0.0001:
				held[i] = true
				changed = true
			out.append(w)
		if not changed:
			break
	return out


static func _types_for(t: RowhouseVariety, body: String) -> Array:
	var out: Array = []
	var matched: bool = false
	for prefix: String in t.body_types:
		if prefix != "other" and body.begins_with(prefix):
			out.append_array(t.body_types[prefix])
			matched = true
	if not matched:
		out.append_array(t.body_types.get("other", ["d"]))
	for prefix: String in t.brownstone_on:
		if body.begins_with(prefix) and not out.has("b"):
			out.append("b")
	return out


static func _weighted(rng: RandomNumberGenerator, weights: Dictionary, among: Array) -> String:
	var total: float = 0.0
	for v: String in among:
		total += float(weights.get(v, 1.0))
	var r: float = rng.randf() * total
	for v: String in among:
		r -= float(weights.get(v, 1.0))
		if r < 0.0:
			return v
	return among[-1]


## Door, trim and cornice paint, each different from the neighbour's, and the wall's own shade.
static func _paint(rng: RandomNumberGenerator, t: RowhouseVariety, spec: Dictionary, prev: Dictionary) -> void:
	spec["door"] = _apart(rng, t.door_paints, prev.get("door"))
	spec["window"] = _apart(rng, t.trim_paints, prev.get("window"))
	spec["cornice"] = _apart(rng, t.cornice_paints, prev.get("cornice"))
	var s: float = 1.0 + rng.randf_range(-t.body_value_jitter, t.body_value_jitter)
	spec["body_tint"] = Color(s, s, s)


static func _apart(rng: RandomNumberGenerator, list: Array[Color], avoid: Variant) -> Color:
	var c: Color = list[rng.randi_range(0, list.size() - 1)]
	if avoid != null and c == avoid and list.size() > 1:
		c = list[(list.find(c) + 1 + rng.randi_range(0, list.size() - 2)) % list.size()]
	return c


## What a passer-by sees as "the same house": paint aside.
static func silhouette_key(spec: Dictionary) -> String:
	return _silhouette(spec)


static func _silhouette(spec: Dictionary) -> String:
	return "%s/%s/%s/%d/%s/%.1f" % [spec.get("ground_type", spec["type"]), spec["type"],
		spec.get("cornice_type", spec["type"]), spec["floors"], spec.get("areaway", false), spec.get("width", 7.0)]
