class_name Graffiti
extends RefCounted
## Puts every graffiti piece (tools/texture_bake/author_graffiti.py, listed in graffiti_index.json)
## on at most one wall in the city, so no two walls share a piece. Pieces go between window bays on
## street-facing fronts, mostly at hand height; pieces not marked ground_only can go up a floor.
## Seeded by the build, never by the save: the same wall has the same piece in every playthrough.
## Drawn by shaders/graffiti.gdshader: age in COLOR.r, the wall's surface id in COLOR.g, wall metres in UV2.

const INDEX_PATH: String = "res://assets/textures/graffiti_index.json"
const ATLAS_PATH: String = "res://assets/textures/%s"
const CELLS: int = 4 ## an atlas is 4x4 cells
const CELL_M: float = 2.0 ## a 128 px cell at 64 px per metre
const LIFT_M: float = 0.02 ## off the wall

var atlases: Array[String] = []
var _pieces: Array = [] ## [atlas index, Vector2 cell, ground_only], shuffled
var _quads: Dictionary = {} ## Vector2i chunk -> {atlas index: Array of [centre, right, up]}
var _rng := RandomNumberGenerator.new()
var _tuning: WorldBuildTuning


func _init(tuning: WorldBuildTuning) -> void:
	_tuning = tuning
	_rng.seed = tuning.graffiti_seed
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
	var names: Array = index.keys()
	names.sort()
	for name: String in names:
		atlases.append(name)
		for c: Dictionary in index[name].cells:
			_pieces.append([atlases.size() - 1, Vector2(c.col, c.row), bool(c.ground_only)])
	# Fisher-Yates with our own generator, so the order is the same on every build.
	for i in range(_pieces.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var t: Array = _pieces[i]
		_pieces[i] = _pieces[j]
		_pieces[j] = t


func remaining() -> int:
	return _pieces.size()


## A street-facing wall: centre of its base, outward normal, its width and height, and its district.
## Takes the next unused piece with the district's chance.
func offer(chunk: Vector2i, base: Vector3, normal: Vector3, width: float, height: float, district: String, wall_id: int) -> void:
	# Between windows, on a bay boundary (the wall shader's layout); a one-bay wall has no room.
	var bays: int = floori(width / _tuning.bay_m)
	if _pieces.is_empty() or bays < 2 or _rng.randf() >= float(_tuning.graffiti_chance.get(district, 0.0)):
		return
	var right: Vector3 = Vector3.UP.cross(normal) ## the viewer's right, so text never reads mirrored
	var along: float = _rng.randi_range(1, bays - 1) * width / bays - width * 0.5
	var piece: Array = _pieces.pop_back()
	var y: float = _tuning.curb_h + 0.25 + CELL_M * 0.5
	var floors_up: int = floori((height - _tuning.ground_floor_h) / _tuning.upper_floor_h)
	if not piece[2] and floors_up > 0 and _rng.randf() < 0.3:
		y += _tuning.ground_floor_h + (_rng.randi_range(1, floors_up) - 1) * _tuning.upper_floor_h
	var centre: Vector3 = base + right * along + normal * LIFT_M + Vector3.UP * (y - base.y)
	# Some fresh, most weathered: a piece's age shows how long the wall has gone unpainted.
	var age: float = 0.0 if _rng.randf() < _tuning.graffiti_fresh_share else _rng.randf_range(0.25, 1.0)
	var per_chunk: Dictionary = _quads.get_or_add(chunk, {})
	per_chunk.get_or_add(piece[0], []).append([centre, right, piece[1], Color(age, wall_id / 255.0, 0.0, 1.0),
		Vector2(along + width * 0.5, centre.y)])


## A piece centred on one spot (the Rail Cut's abutments), from the far end of the list and with no
## roll of the dice, so the rest of the city keeps its pieces.
func place(chunk: Vector2i, centre: Vector3, normal: Vector3, along: float, age: float, wall_id: int) -> void:
	if _pieces.is_empty():
		return
	var piece: Array = _pieces.pop_front()
	var per_chunk: Dictionary = _quads.get_or_add(chunk, {})
	per_chunk.get_or_add(piece[0], []).append([centre + normal * LIFT_M, Vector3.UP.cross(normal), piece[1],
		Color(age, wall_id / 255.0, 0.0, 1.0), Vector2(along, centre.y)])


## Adds this chunk's graffiti to mesh, one surface per atlas used; returns the atlas index of each new surface.
func build(mesh: ArrayMesh, chunk: Vector2i) -> Array[int]:
	var used: Array[int] = []
	var per_chunk: Dictionary = _quads.get(chunk, {})
	for atlas: int in per_chunk:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q: Array in per_chunk[atlas]:
			var c: Vector3 = q[0]
			var r: Vector3 = q[1] * CELL_M * 0.5
			var u: Vector3 = Vector3.UP * CELL_M * 0.5
			var uv0: Vector2 = q[2] / float(CELLS)
			var face: Vector2 = q[4] ## the piece's centre on the wall, metres along and up, as the wall shader maps it
			for k: Array in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
				st.set_color(q[3])
				st.set_uv2(face + Vector2(k[0], k[1]) * CELL_M * 0.5)
				st.set_normal(r.cross(u).normalized())
				st.set_tangent(Plane(r.normalized(), 1.0))
				# Image rows run down, so the top of the cell is v = 0.
				st.set_uv(uv0 + Vector2(k[0] + 1, 1 - k[1]) * 0.5 / float(CELLS))
				st.add_vertex(c + r * float(k[0]) + u * float(k[1]))
		st.commit(mesh)
		used.append(atlas)
	return used
