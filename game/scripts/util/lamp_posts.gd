class_name LampPosts
extends RefCounted
## Places street lamps along the street centre lines: on the sidewalk at the curb, alternating sides,
## the arm reaching out over the road. Builds the post into the chunk mesh and returns where each
## chunk's lights go; the chunk's StreetLamps node registers them with the LightRig at runtime.

const POST_W: float = 0.16
const ARM_M: float = 1.6
const SEAM_CLEAR_M: float = 2.0
const CURB_IN_M: float = 0.45 ## post centre, in from the curb edge

var _lamps: Dictionary = {} ## Vector2i chunk -> Array of [post base Vector3, arm direction Vector3]
var _cs: float
var _origin: Vector2
var _post_h: float
var _occ: Occupancy ## infrastructure claims its footprint first (research doc section 4, tier 1)


## surface_y as for GrimeDecals: the sidewalk top there, or NAN.
func _init(lines: Array, tuning: WorldBuildTuning, origin: Vector2, lamp_height: float, surface_y: Callable, occ: Occupancy) -> void:
	_cs = tuning.chunk_size_m
	_origin = origin
	_post_h = lamp_height + 0.15
	_occ = occ
	for l: Array in lines:
		var a := Vector2(l[0], l[1])
		var b := Vector2(l[2], l[3])
		var half: float = l[4]
		if half < tuning.mark_min_half_m:
			continue # lanes and narrow ways: no lamps of their own
		var d: Vector2 = (b - a).normalized()
		var right := Vector2(-d.y, d.x)
		var s1: float = a.distance_to(b) - half
		var side: float = 1.0
		var s: float = half + tuning.lamp_spacing_m * 0.5
		while s < s1:
			var p: Vector2 = a + d * s + right * side * (half + CURB_IN_M)
			var y: float = surface_y.call(p.x, p.y, "walk")
			if not is_nan(y) and not _near_seam(p) and _occ.fits(p, Vector2(POST_W, POST_W) * 0.5, 0.0, 0.0, "lamp"):
				_occ.claim(p, Vector2(POST_W, POST_W) * 0.5, 0.0, 0.0, "lamp")
				var k := Vector2i(floori((p.x - _origin.x) / _cs), floori((p.y - _origin.y) / _cs))
				_lamps.get_or_add(k, []).append([Vector3(p.x, y, p.y), Vector3(-right.x * side, 0.0, -right.y * side)])
			side = -side
			s += tuning.lamp_spacing_m


## Builds this chunk's posts into st and colliders; returns the bulb positions for its lights.
func build(st: SurfaceTool, ix: int, iz: int, colliders: Array, layer: int) -> Array[Vector3]:
	var bulbs: Array[Vector3] = []
	for lamp: Array in _lamps.get(Vector2i(ix, iz), []):
		var base: Vector3 = lamp[0]
		var out: Vector3 = lamp[1]
		var basis := Basis.looking_at(out, Vector3.UP)
		var post := Vector3(base.x, base.y + _post_h * 0.5, base.z)
		var steel: Color = WorldMeshBuilder.tagged(Color("2f3236"), WorldMeshBuilder.SURF_DETAIL)
		WorldMeshBuilder.add_box(st, post, Vector3(POST_W, _post_h, POST_W), basis, steel)
		var top: float = base.y + _post_h - 0.1
		WorldMeshBuilder.add_box(st, base + out * ARM_M * 0.5 + Vector3.UP * (top - base.y), Vector3(0.08, 0.08, ARM_M), basis, steel)
		var head: Vector3 = base + out * ARM_M + Vector3.UP * (top - base.y - 0.08)
		WorldMeshBuilder.add_box(st, head, Vector3(0.3, 0.12, 0.55), basis, WorldMeshBuilder.surf(WorldMeshBuilder.SURF_LAMP))
		colliders.append(WorldMeshBuilder.make_collider(post, Vector3(POST_W, _post_h, POST_W), basis, layer, 0, &"metal"))
		bulbs.append(head - Vector3.UP * 0.1)
	return bulbs


## Keeps a post and its nav obstruction inside one chunk's bake.
func _near_seam(p: Vector2) -> bool:
	var fx: float = fposmod(p.x - _origin.x, _cs)
	var fz: float = fposmod(p.y - _origin.y, _cs)
	return minf(minf(fx, _cs - fx), minf(fz, _cs - fz)) < SEAM_CLEAR_M


## True if a lamp post stands within r metres of p (xz), so street furniture can keep clear of it.
func post_near(p: Vector2, r: float) -> bool:
	var k := Vector2i(floori((p.x - _origin.x) / _cs), floori((p.y - _origin.y) / _cs))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			for l: Array in _lamps.get(k + Vector2i(dx, dz), []):
				var b: Vector3 = l[0]
				if Vector2(b.x, b.z).distance_to(p) < r:
					return true
	return false
