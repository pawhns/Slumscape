class_name StreetKit
extends RefCounted
## Street furniture on the sidewalks (10_art_direction.md, pass 4 set dressing): hydrants, news boxes,
## mailboxes and trash cans at street corners, more hydrants mid-block, bus benches on main streets.
## Placed from the street centre lines at the measured curb (GrimeDecals.walk_edges), clear of lamp
## posts and of each other. Each piece is a model instance (StreetKitTuning.scenes) whose own collider
## blocks walkers; none carves the navmesh (small holes along the curb gave the bake edge errors). Seeded.


var counts: Dictionary = {}
var _items: Dictionary = {} ## Vector2i chunk -> Array of {kind, xform}
var _placed: Array[Vector2] = []
var _t: StreetKitTuning
var _cs: float
var _origin: Vector2
var _occ: Occupancy ## civic furniture (tier 2): claims its own footprint + clearance bubble


func _init(lines: Array, tuning: StreetKitTuning, chunk_size: float, origin: Vector2, surface_y: Callable, lamps: LampPosts, occ: Occupancy) -> void:
	_t = tuning
	_cs = chunk_size
	_origin = origin
	_occ = occ
	var rng := RandomNumberGenerator.new()
	rng.seed = tuning.seed
	for l: Array in lines:
		var a := Vector2(l[0], l[1])
		var b := Vector2(l[2], l[3])
		var half: float = l[4]
		var d: Vector2 = (b - a).normalized()
		var right := Vector2(-d.y, d.x)
		var s0: float = half + 3.0 ## junction middles stay clear, as for the decals
		var s1: float = a.distance_to(b) - half - 3.0
		if s1 - s0 < 4.0:
			continue
		for side: float in [-1.0, 1.0]:
			var out: Vector2 = right * side
			for s: float in [s0 + tuning.corner_back_m, s1 - tuning.corner_back_m]:
				var along: float = s
				for kind: String in tuning.corner_chance:
					if kind == "newsbox" and half < tuning.newsbox_min_half_m:
						continue
					if rng.randf() < float(tuning.corner_chance[kind]):
						_try(kind, a + d * along, d, out, surface_y, lamps)
						along += 1.8 * (1.0 if s < (s0 + s1) * 0.5 else -1.0) # the next piece stands beside it
			# Street lines come in short pieces, so mid-block pieces are a count per piece from its
			# length (the expected number at the mean spacing), spread at random along it.
			for kind: String in ["hydrant", "bench"]:
				if kind == "bench" and half < tuning.bench_min_half_m:
					continue
				var step: Vector2 = tuning.hydrant_step_m if kind == "hydrant" else tuning.bench_step_m
				var want: float = (s1 - s0) / ((step.x + step.y) * 0.5)
				var n: int = floori(want) + (1 if rng.randf() < want - floorf(want) else 0)
				for k in n:
					_try(kind, a + d * rng.randf_range(s0 + 4.0, maxf(s0 + 4.0, s1 - 4.0)), d, out, surface_y, lamps)


## Model instances for this chunk ({scene, xform}), added by build_world after the nav bake.
func chunk_props(ix: int, iz: int) -> Array:
	var out: Array = []
	for it: Dictionary in _items.get(Vector2i(ix, iz), []):
		out.append({"scene": _t.scenes[it.kind], "xform": it.xform})
	return out


func _try(kind: String, on_line: Vector2, d: Vector2, out: Vector2, surface_y: Callable, lamps: LampPosts) -> void:
	if not ResourceLoader.exists(_t.scenes.get(kind, "")):
		return
	var e: Vector2 = GrimeDecals.walk_edges(on_line, out, surface_y)
	if e.x < 0.0 or e.y - e.x < _t.min_walk_m:
		return
	var p: Vector2 = on_line + out * (e.x + float(_t.curb_in_m[kind]))
	var y: float = surface_y.call(p.x, p.y, "walk")
	if is_nan(y) or lamps.post_near(p, _t.clear_m):
		return
	for q: Vector2 in _placed:
		if q.distance_to(p) < _t.clear_m:
			return
	if not _occ.fits(p, Vector2(0.3, 0.3), 0.0, _t.clear_m, kind):
		return
	_occ.claim(p, Vector2(0.3, 0.3), 0.0, _t.clear_m, kind)
	_placed.append(p)
	# Hydrant nozzles and bench seats face the road; boxes face the walk, where people use them.
	var face: Vector2 = out if kind in _t.faces_walk else -out
	var basis := Basis(Vector3.UP, atan2(face.x, face.y) + deg_to_rad(_t.model_yaw_deg))
	var k := Vector2i(floori((p.x - _origin.x) / _cs), floori((p.y - _origin.y) / _cs))
	_items.get_or_add(k, []).append({"kind": kind, "xform": Transform3D(basis, Vector3(p.x, y, p.y))})
	counts[kind] = int(counts.get(kind, 0)) + 1
