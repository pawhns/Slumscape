class_name GrimeDecals
extends RefCounted
## Scatters the grime decal kit (10_art_direction.md, Grime decal kit) along the street centre
## lines: oil down the middle of each lane, stains on the sidewalk, litter in the gutter and
## along the building line. Each decal is a flat quad cut from the decal_grime_atlas (a row per
## kind, four variants each, see tools/texture_bake/author_decals.py), handed to the chunk that
## holds its centre. Seeded, so every build scatters the same.

enum Cell { STAIN, SPOTS, OIL, LITTER, FLYER, NEWSPAPER, CARDBOARD, CUP, BUTTS } ## atlas rows
const VARIANTS: int = 4 ## atlas columns
const ROWS: int = 9 ## atlas rows (Cell.size())
const LIFT_M: float = 0.008 ## over the surface; the material also skips the depth write
const WALK_SCAN_M: float = 24.0 ## how far out from a street line to look for the sidewalk
const WALK_SCAN_STEP_M: float = 0.25

## Litter kinds: which atlas cell each draws from, and where it lands. "gutter" kinds (wrappers,
## cups, butts) settle against the curb face and are also dropped anywhere on the sidewalk;
## "building" kinds (flyers, newspaper, cardboard) blow against the front and catch in doorways.
const KIND_INFO: Dictionary = {
	"wrapper": {"cell": Cell.LITTER, "place": "gutter"},
	"cup": {"cell": Cell.CUP, "place": "gutter"},
	"butts": {"cell": Cell.BUTTS, "place": "gutter"},
	"flyer": {"cell": Cell.FLYER, "place": "building"},
	"newspaper": {"cell": Cell.NEWSPAPER, "place": "building"},
	"cardboard": {"cell": Cell.CARDBOARD, "place": "building"},
}

var _quads: Dictionary = {} ## Vector2i chunk -> Array of [centre Vector3, across Vector3, along Vector3, atlas cell Vector2]
var _cs: float
var _origin: Vector2


## surface_y(x, z) gives the top of the road or sidewalk there (by want: "road" or "walk"), or NAN
## where that surface isn't, so nothing floats over a driveway, plaza edge or the water.
func _init(lines: Array, tuning: WorldBuildTuning, origin: Vector2, surface_y: Callable) -> void:
	_cs = tuning.chunk_size_m
	_origin = origin
	var rng := RandomNumberGenerator.new()
	rng.seed = tuning.decal_seed
	for l: Array in lines:
		var a := Vector2(l[0], l[1])
		var b := Vector2(l[2], l[3])
		var half: float = l[4]
		var d: Vector2 = (b - a).normalized()
		var right := Vector2(-d.y, d.x)
		var s1: float = a.distance_to(b) - half - 3.0 ## junction middles stay clean
		for side: float in [-1.0, 1.0]:
			var s: float = half + 3.0 + rng.randf_range(0.0, tuning.oil_step_m.y)
			while s < s1:
				_place(a + d * s + right * side * half * 0.5, d, Cell.OIL, tuning.oil_size_m, "road", surface_y, rng)
				s += rng.randf_range(tuning.oil_step_m.x, tuning.oil_step_m.y)
			# Gutter litter: wrappers, cups and butts washed against the curb. The scan finds the sidewalk
			# 0.3 m past the curb face and the road is only road 0.3 m short of it, and a piece reaches 0.25 m from its centre, so step back 0.95 m or more.
			s = half + 3.0 + rng.randf_range(0.0, tuning.gutter_step_m.y)
			while s < s1:
				var e: Vector2 = walk_edges(a + d * s, right * side, surface_y)
				if e.x > 0.0:
					var near_corner: bool = s < half + 3.0 + tuning.corner_zone_m or s > s1 - tuning.corner_zone_m
					for k in _pile(tuning, rng):
						var kind: String = _pick_litter_kind(near_corner, tuning, rng, "gutter")
						var g: Vector2 = a + d * (s + rng.randf_range(-0.5, 0.5)) + right * side * (e.x - rng.randf_range(0.95, 1.25))
						_place(g, d, KIND_INFO[kind].cell, tuning.litter_size_m, "road", surface_y, rng)
				s += rng.randf_range(tuning.gutter_step_m.x, tuning.gutter_step_m.y)
			# The sidewalk: stains anywhere, paper and cardboard blown against the building line.
			s = half + 3.0 + rng.randf_range(0.0, tuning.walk_step_m.y)
			while s < s1:
				var e: Vector2 = walk_edges(a + d * s, right * side, surface_y)
				if e.x > 0.0:
					if rng.randf() < tuning.litter_share:
						var near_corner: bool = s < half + 3.0 + tuning.corner_zone_m or s > s1 - tuning.corner_zone_m
						for k in _pile(tuning, rng):
							var kind: String = _pick_litter_kind(near_corner, tuning, rng, "walk")
							var off: float = rng.randf_range(e.x + 0.3, e.y - 0.3)
							if KIND_INFO[kind].place == "building":
								off = e.y - rng.randf_range(0.25, 0.9)
							_place(a + d * (s + rng.randf_range(-0.6, 0.6)) + right * side * off, d, KIND_INFO[kind].cell, tuning.litter_size_m, "walk", surface_y, rng)
					else:
						var cell: int = Cell.STAIN if rng.randf() < 0.6 else Cell.SPOTS
						_place(a + d * s + right * side * rng.randf_range(e.x + 0.6, e.y - 0.6), d, cell, tuning.stain_size_m, "walk", surface_y, rng)
				s += rng.randf_range(tuning.walk_step_m.x, tuning.walk_step_m.y)


## Where the sidewalk starts (curb) and ends (building line or yard) out from a street line, in
## metres along `out`; (-1, -1) where there is no sidewalk. Measured, not computed from the drawn
## width: roads are capped and the rest of a wide street is sidewalk (10_art_direction.md, The streets).
static func walk_edges(p: Vector2, out: Vector2, surface_y: Callable) -> Vector2:
	var curb: float = -1.0
	var r: float = 0.0
	while r < WALK_SCAN_M:
		var on: bool = not is_nan(surface_y.call(p.x + out.x * r, p.y + out.y * r, "walk"))
		if on and curb < 0.0:
			curb = r
		elif not on and curb >= 0.0:
			return Vector2(curb, r) if r - curb > 1.0 else Vector2(-1.0, -1.0)
		r += WALK_SCAN_STEP_M
	return Vector2(-1.0, -1.0)


## How many pieces land together: mostly one, sometimes a little pile the wind made.
func _pile(tuning: WorldBuildTuning, rng: RandomNumberGenerator) -> Array:
	return range(rng.randi_range(2, 3) if rng.randf() < tuning.litter_pile_share else 1)


## Adds this chunk's decals to st (a surface of its own, for the decal material).
func build(st: SurfaceTool, ix: int, iz: int) -> bool:
	var quads: Array = _quads.get(Vector2i(ix, iz), [])
	for q: Array in quads:
		var c: Vector3 = q[0]
		var u: Vector3 = q[1]
		var v: Vector3 = q[2]
		var uv0: Vector2 = Vector2(q[3].x / float(VARIANTS), q[3].y / float(ROWS))
		var corners: Array = [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]
		for k: Array in corners:
			st.set_normal(Vector3.UP)
			st.set_uv(uv0 + Vector2((k[0] + 1) * 0.5 / float(VARIANTS), (k[1] + 1) * 0.5 / float(ROWS)))
			st.add_vertex(c + u * float(k[0]) + v * float(k[1]))
	return not quads.is_empty()


func _place(p: Vector2, d: Vector2, cell: int, size: Vector2, want: String, surface_y: Callable, rng: RandomNumberGenerator) -> void:
	var y: float = surface_y.call(p.x, p.y, want)
	if is_nan(y):
		return
	var scale: float = rng.randf_range(0.8, 1.2)
	# Oil runs with the lane; the rest lands at any angle.
	var heading: Vector2 = d if cell == Cell.OIL else d.rotated(rng.randf() * TAU)
	if rng.randf() < 0.5:
		heading = -heading
	var along := Vector3(heading.x, 0.0, heading.y) * size.y * 0.5 * scale
	var across := Vector3(heading.y, 0.0, -heading.x) * size.x * 0.5 * scale # keeps the quad facing up
	var k := Vector2i(floori((p.x - _origin.x) / _cs), floori((p.y - _origin.y) / _cs))
	if not _quads.has(k):
		_quads[k] = []
	_quads[k].append([Vector3(p.x, y + LIFT_M, p.y), across, along, Vector2(rng.randi_range(0, VARIANTS - 1), cell)])


## Weighted pick among KIND_INFO's litter kinds; near a corner, cup and cigarette butts (the kinds
## that collect where people stand and stub out) get boosted (10_art_direction.md, Grime decal kit).
func _pick_litter_kind(near_corner: bool, tuning: WorldBuildTuning, rng: RandomNumberGenerator, where: String) -> String:
	var weights: Dictionary = {}
	var total: float = 0.0
	for k: String in KIND_INFO:
		if where == "gutter" and KIND_INFO[k].place != "gutter":
			continue
		var w: float = tuning.litter_kind_weights.get(k, 1.0)
		if near_corner and (k == "cup" or k == "butts"):
			w *= tuning.litter_corner_boost
		weights[k] = w
		total += w
	var r: float = rng.randf() * total
	for k: String in weights:
		r -= weights[k]
		if r <= 0.0:
			return k
	return "wrapper"


## How many decals of each atlas row were placed, for the build log.
func counts() -> Dictionary:
	var c: Dictionary = {}
	for k: Vector2i in _quads:
		for q: Array in _quads[k]:
			var name: String = Cell.keys()[int(q[3].y)]
			c[name] = int(c.get(name, 0)) + 1
	return c
