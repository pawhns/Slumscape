class_name WallPaper
extends RefCounted
## Puts every poster/flyer/notice piece (tools/texture_bake/author_posters.py, listed in
## paper_index.json) on at most one wall in the city, same no-repeat rule as Graffiti. Pieces go
## at hand height (1.0-1.9 m) on street-facing fronts, clustered in twos and threes with a little
## overlap and a small crooked tilt, like someone taped them up over time. Seeded by the build.
## Drawn by shaders/graffiti.gdshader (shared with Graffiti, lower wall_show/relief: paper sits
## flat on the wall, it doesn't take the wall's colour the way paint does).

const INDEX_PATH: String = "res://assets/textures/paper_index.json"
const ATLAS_PATH: String = "res://assets/textures/%s"
const CELLS: int = 4 ## an atlas is 4x4 cells
const LIFT_M: float = 0.012 ## off the wall, just inside graffiti's lift so paper can sit over old paint
const HAND_LOW_M: float = 1.0
const HAND_HIGH_M: float = 1.9

var atlases: Array[String] = []
var _pieces: Array = [] ## [atlas index, Vector2 cell, width_m, height_m, faded], shuffled
var _quads: Dictionary = {} ## Vector2i chunk -> {atlas index: Array of [centre, right, up, cell, color, face, roll]}
var _rng := RandomNumberGenerator.new()
var _tuning: WorldBuildTuning


func _init(tuning: WorldBuildTuning) -> void:
	_tuning = tuning
	_rng.seed = tuning.paper_seed
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
	var names: Array = index.keys()
	names.sort()
	for name: String in names:
		atlases.append(name)
		for c: Dictionary in index[name].cells:
			_pieces.append([atlases.size() - 1, Vector2(c.col, c.row), float(c.width_m), float(c.height_m), bool(c.faded)])
	# Fisher-Yates with our own generator, so the order is the same on every build.
	for i in range(_pieces.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var t: Array = _pieces[i]
		_pieces[i] = _pieces[j]
		_pieces[j] = t


func remaining() -> int:
	return _pieces.size()


## A street-facing wall: centre of its base, outward normal, its width and height, and its district.
## Starts a handful of clusters along the frontage, each taking two or three pieces that overlap
## a little and start on a bay boundary (the wall shader's layout), where no window or door sits,
## since both are centred in their bay.
func offer(chunk: Vector2i, base: Vector3, normal: Vector3, width: float, height: float, district: String, wall_id: int) -> void:
	var bays: int = floori(width / _tuning.bay_m)
	if _pieces.is_empty() or bays < 2 or _rng.randf() >= float(_tuning.paper_chance.get(district, 0.0)):
		return
	var right: Vector3 = Vector3.UP.cross(normal) ## the viewer's right, so text never reads mirrored
	var expected: float = width * _tuning.paper_density_per_m
	var cluster_count: int = floori(expected) + (1 if _rng.randf() < expected - floori(expected) else 0)
	for _c in cluster_count:
		if _pieces.is_empty():
			return
		var along0: float = _rng.randi_range(1, bays - 1) * width / bays - width * 0.5
		var y0: float = _rng.randf_range(HAND_LOW_M, HAND_HIGH_M)
		var size: int = _tuning.paper_cluster_sizes[_rng.randi() % _tuning.paper_cluster_sizes.size()]
		for k in size:
			if _pieces.is_empty():
				return
			var piece: Array = _pieces.pop_back()
			var w: float = piece[2]
			var h: float = piece[3]
			var along: float = along0 + (_rng.randf_range(-1.0, 1.0) * _tuning.paper_overlap_m * (k + 1))
			var y: float = clampf(y0 + _rng.randf_range(-0.15, 0.15) * (k + 1), HAND_LOW_M, HAND_HIGH_M)
			var centre: Vector3 = base + right * along + normal * (LIFT_M + k * 0.002) + Vector3.UP * (y - base.y)
			var roll: float = _rng.randf_range(-0.12, 0.12) ## a crooked taped-up tilt
			var age: float = 1.0 if piece[4] else _rng.randf_range(0.0, 0.2)
			var per_chunk: Dictionary = _quads.get_or_add(chunk, {})
			per_chunk.get_or_add(piece[0], []).append([centre, right, piece[1], w, h,
				Color(age, wall_id / 255.0, 0.0, 1.0), Vector2(along + width * 0.5, centre.y), roll])


## Adds this chunk's wall paper to mesh, one surface per atlas used; returns the atlas index of each new surface.
func build(mesh: ArrayMesh, chunk: Vector2i) -> Array[int]:
	var used: Array[int] = []
	var per_chunk: Dictionary = _quads.get(chunk, {})
	for atlas: int in per_chunk:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q: Array in per_chunk[atlas]:
			var c: Vector3 = q[0]
			var roll: float = q[7]
			var r: Vector3 = q[1] * q[3] * 0.5
			var u: Vector3 = Vector3.UP * q[4] * 0.5
			# Rolling both around the wall's own outward normal (right x up) gives the crooked
			# taped-up look without tilting the paper off the wall.
			var face_normal: Vector3 = q[1].cross(Vector3.UP).normalized()
			if roll != 0.0:
				r = r.rotated(face_normal, roll)
				u = u.rotated(face_normal, roll)
			var uv0: Vector2 = q[2] / float(CELLS)
			var face: Vector2 = q[6]
			for k: Array in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
				st.set_color(q[5])
				st.set_uv2(face + Vector2(k[0], k[1]) * 0.5 * Vector2(q[3], q[4]))
				st.set_normal(r.cross(u).normalized())
				st.set_tangent(Plane(r.normalized(), 1.0))
				# Image rows run down, so the top of the cell is v = 0.
				st.set_uv(uv0 + Vector2(k[0] + 1, 1 - k[1]) * 0.5 / float(CELLS))
				st.add_vertex(c + r * float(k[0]) + u * float(k[1]))
		st.commit(mesh)
		used.append(atlas)
	return used
