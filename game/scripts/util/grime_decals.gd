class_name GrimeDecals
extends RefCounted
## Scatters the grime decal kit (10_art_direction.md, Grime decal kit) along the street centre
## lines: oil down the middle of each lane, stains on the sidewalk, litter in the gutter. Each
## decal is a flat quad cut from the decal_grime_atlas (a row per kind, four variants each, see
## tools/texture_bake/author_decals.py),
## handed to the chunk that holds its centre. Seeded, so every build scatters the same.

enum Cell { STAIN, SPOTS, OIL, LITTER } ## atlas rows
const VARIANTS: int = 4 ## atlas columns
const LIFT_M: float = 0.008 ## over the surface; the material also skips the depth write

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
			s = half + 3.0 + rng.randf_range(0.0, tuning.walk_step_m.y)
			while s < s1:
				if rng.randf() < tuning.litter_share:
					_place(a + d * s + right * side * (half - 0.4), d, Cell.LITTER, tuning.litter_size_m, "road", surface_y, rng)
				else:
					var off: float = half + rng.randf_range(0.6, tuning.sidewalk_m - 0.6)
					var cell: int = Cell.STAIN if rng.randf() < 0.6 else Cell.SPOTS
					_place(a + d * s + right * side * off, d, cell, tuning.stain_size_m, "walk", surface_y, rng)
				s += rng.randf_range(tuning.walk_step_m.x, tuning.walk_step_m.y)


## Adds this chunk's decals to st (a surface of its own, for the decal material).
func build(st: SurfaceTool, ix: int, iz: int) -> bool:
	var quads: Array = _quads.get(Vector2i(ix, iz), [])
	for q: Array in quads:
		var c: Vector3 = q[0]
		var u: Vector3 = q[1]
		var v: Vector3 = q[2]
		var uv0: Vector2 = q[3] / float(VARIANTS)
		var corners: Array = [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]
		for k: Array in corners:
			st.set_normal(Vector3.UP)
			st.set_uv(uv0 + Vector2(k[0] + 1, k[1] + 1) * 0.5 / float(VARIANTS))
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
