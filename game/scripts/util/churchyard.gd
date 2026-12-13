class_name Churchyard
extends RefCounted
## St. Brendan's churchyard (developer 2026-12-13: "make the surrounding dirt look like a beautiful
## graveyard that fits the scene", then "all of it" on the rework list). Built by StBrendans when its
## spec has yard: true. In the church's local space (StBrendans: front +z, origin the lot centre):
## the church lot, the empty yard lot behind it (L10372) and the bare strip on its right become one
## walled yard. This file is the layout: raised ground, walls and gates, which graves go where and
## how old they are; ChurchyardParts draws the pieces. Graves are layered by age: granite by the
## side paths, marble round the cross of paths, slate and mossy stone at the back and in the old
## section on the right, where stones lean, sink, fall and break.

const ATLAS: String = "res://assets/textures/churchyard_atlas.png"
const CITY_SHADER: String = "res://shaders/house_mass.gdshader"
const C: Dictionary = {"grass": 0, "grass_worn": 1, "gravel": 2, "granite": 3, "marble": 4, "slate": 5,
	"mossy": 7, "yew_dark": 8, "yew": 9, "bark": 10, "flowers": 11, "iron": 12, "soil": 13, "coping": 14, "rubble": 15}
## granite, marble, slate, mossy, iron, coping, rubble: what weathers (house_mass.gdshaderinc)
const WEATHER_CELLS: int = (1 << 3) | (1 << 4) | (1 << 5) | (1 << 7) | (1 << 12) | (1 << 14) | (1 << 15)
const STONES_RANGE_M: float = 150.0
## The yard in local x, z: the church lot and the lot behind it, then the old section to XE.
const X0: float = -10.9
const X1: float = 10.9
const XE: float = 17.5
const Z_FRONT: float = 10.0
const Z_STREET: float = 10.15    # the forecourt's edge at the sidewalk
const Z_BACK: float = -29.2      # on the back street's building line
const WALL_T: float = 0.4
const FORECOURT_X: float = 7.0
const BACK_PATH_Z: float = -11.6
const CROSS_Z: float = -20.8
const RAIL_Z: float = 8.3        # the inner railing, behind the forecourt
const GATE_Z: float = 1.9        # the carriage gate's piers either side of CROSS_Z
const LOW_Y: float = 0.06        # paths and the church's apron
const RISE_M: float = 0.32       # 180 years of burials: the grass stands this much above them
const PLOT: Rect2 = Rect2(11.3, -8.6, 2.3, 5.2)
const TREE: Vector2 = Vector2(15.6, 4.6)
const YEWS: Array = [Vector2(-9.2, 6.9), Vector2(9.2, 6.9), Vector2(-9.0, -27.6), Vector2(-5.2, -27.6), Vector2(-2.2, -27.6), Vector2(3.2, -27.6)]
## What lies low, and its cell; the first that holds a point wins.
const LOWS: Array = [
	[Rect2(-7.0, 8.5, 14.0, 1.65), "coping"],       # the granite forecourt
	[Rect2(-7.4, -12.3, 1.4, 20.8), "gravel"], [Rect2(6.0, -12.3, 1.4, 20.8), "gravel"],
	[Rect2(-7.4, -12.3, 14.8, 1.4), "gravel"],
	[Rect2(-0.7, -20.1, 1.4, 7.8), "gravel"], [Rect2(-0.7, -28.6, 1.4, 7.1), "gravel"],
	[Rect2(-10.5, -21.5, 21.4, 1.4), "gravel"],
	[Rect2(10.9, -22.3, 6.6, 3.0), "gravel"],       # the hearse's way in
	[Rect2(5.0, -5.95, 1.0, 1.25), "gravel"],       # to the basement door
	[Rect2(13.7, -28.3, 1.2, 6.0), "grass_worn"], [Rect2(13.7, -19.3, 1.2, 27.0), "grass_worn"],
	[Rect2(-6.0, -7.7, 12.0, 16.2), "grass"], [Rect2(-4.2, -10.9, 8.4, 3.2), "grass"],
]
const CHURCH: Array = [Rect2(-5.0, -6.9, 10.0, 9.4), Rect2(-3.0, 2.5, 6.0, 6.0), Rect2(-3.4, -9.75, 6.8, 2.85)]
## Headstones by age: their stone, their shapes, how far they lean (rad).
const OLD: Dictionary = {"cells": ["slate", "mossy", "mossy"], "kinds": ["round", "round", "gothic", "shouldered", "ledger"], "lean": 0.08}
const MIDDLE: Dictionary = {"cells": ["marble", "marble", "marble", "granite"], "kinds": ["round", "gothic", "cross", "obelisk", "obelisk", "kerbed"], "lean": 0.05}
const LATE: Dictionary = {"cells": ["granite"], "kinds": ["round", "shouldered", "shouldered", "cross", "kerbed", "ledger"], "lean": 0.025}

static var _mat: ShaderMaterial
static var _noise: FastNoiseLite


## The city's own shader, not the landmark haze: the haze washed the yard white from above.
static func material() -> ShaderMaterial:
	if _mat:
		return _mat
	_mat = HouseMass._material().duplicate() as ShaderMaterial
	_mat.shader = load(CITY_SHADER)
	_mat.set_shader_parameter("atlas", load(ATLAS))
	_mat.set_shader_parameter("brick_cells", false)
	_mat.set_shader_parameter("stone_weather", true)
	_mat.set_shader_parameter("weather_cells", WEATHER_CELLS)
	return _mat


static func build(spec: Dictionary = {}) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1847))
	var root := Node3D.new()
	root.name = "churchyard"
	var body := StaticBody3D.new()
	body.name = "StaticBody3D"
	root.add_child(body)
	var g := MassMesh.new()
	var s := MassMesh.new()
	var marks: Array = []   # [x, z, r]: what darkens the grass round it and gathers tufts
	_walls(g, s, body, rng)
	_inner_railing(s, body)
	_graves(s, body, rng, marks)
	_old_section(s, body, rng, marks)
	ChurchyardParts.calvary(s, body, Vector3(0, LOW_Y, CROSS_Z))
	ChurchyardParts.vault(s, body, Vector3(7.2, LOW_Y, -26.6))
	for q: Vector2 in YEWS:
		ChurchyardParts.yew(s, body, at(q.x, q.y), rng)
		marks.append([q.x, q.y, 2.2])
	ChurchyardParts.sycamore(s, body, at(TREE.x, TREE.y), rng)
	marks.append([TREE.x, TREE.y, 3.5])
	LandmarkKit.weather(s, 0, 0.0, 0.6)
	_ground(g, root, marks)
	for pair: Array in [["yard", g, 0.0], ["yard_stones", s, STONES_RANGE_M]]:
		var mi := MeshInstance3D.new()
		mi.name = pair[0]
		mi.mesh = (pair[1] as MassMesh).commit(material())
		mi.visibility_range_end = pair[2]
		root.add_child(mi)
	root.add_child(ChurchyardTufts.build(rng, marks))
	root.add_child(ChurchyardParts.alley_gate(Vector3(-12.25, 0.0, 9.9)))
	return root


static func rect_dist(r: Rect2, x: float, z: float) -> float:
	var dx: float = maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var dz: float = maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return sqrt(dx * dx + dz * dz)


## Metres to the nearest path, forecourt or apron (0 inside one).
static func low_dist(x: float, z: float) -> float:
	var d: float = INF
	for l: Array in LOWS:
		d = minf(d, rect_dist(l[0], x, z))
	return d


## The yard's ground: old churchyards stand above the street, so the grass rises off every path
## within a metre. It runs down to the sidewalk in the last 0.35 m, under the walls and through the
## two openings, so nobody meets a step.
static func ground_y(x: float, z: float) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 1847
		_noise.frequency = 0.3
	var k: float = smoothstep(0.0, 1.0, low_dist(x, z))
	var y: float = LOW_Y + k * (RISE_M + 0.03 * _noise.get_noise_2d(x, z))
	var edge: float = minf(minf(x - X0, XE - x), minf(z - Z_BACK, Z_STREET - z))
	return y * clampf(edge / 0.35, 0.0, 1.0)


static func at(x: float, z: float) -> Vector3:
	return Vector3(x, ground_y(x, z), z)


## Grid lines between a and b: every given edge, and every metre that no edge is close to.
static func _lines(a: float, b: float, edges: Array) -> PackedFloat32Array:
	var out: Array = [a, b]
	for e: float in edges:
		if e > a and e < b and not out.any(func(o: float) -> bool: return absf(o - e) < 0.02):
			out.append(e)
	for i in range(ceili(a), floori(b) + 1):
		if not out.any(func(o: float) -> bool: return absf(o - i) < 0.3):
			out.append(float(i))
	out.sort()
	return PackedFloat32Array(out)


## The ground as one height grid: each cell is grass, gravel or paving by the rectangle it lies in,
## so surfaces meet on grid lines with nothing overlaid. The same triangles collide.
static func _ground(m: MassMesh, root: Node3D, marks: Array) -> void:
	var ex: Array = [X0 + 0.35, XE - 0.35]
	var ez: Array = [Z_BACK + 0.35, Z_STREET - 0.35]
	for l: Array in LOWS:
		var r: Rect2 = l[0]
		ex.append_array([r.position.x, r.end.x])
		ez.append_array([r.position.y, r.end.y])
	var xs: PackedFloat32Array = _lines(X0, XE, ex)
	var zs: PackedFloat32Array = _lines(Z_BACK, Z_STREET, ez)
	var pos: Array = []
	var nrm: Array = []
	var shade: Array = []
	for z: float in zs:
		for x: float in xs:
			pos.append(at(x, z))
			nrm.append(Vector3(ground_y(x - 0.1, z) - ground_y(x + 0.1, z), 0.2, ground_y(x, z - 0.1) - ground_y(x, z + 0.1)).normalized())
			shade.append(_shade(x, z, marks))
	var soft := PackedVector3Array()
	var hard := PackedVector3Array()   # gravel and paving, which crunch underfoot
	for j in zs.size() - 1:
		for i in xs.size() - 1:
			var c := Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5)
			var cell: String = "grass"
			for l: Array in LOWS:
				if (l[0] as Rect2).has_point(c):
					cell = l[1]
					break
			var grassy: bool = cell.begins_with("grass")
			var yellow: Array = []
			var k: Array = []
			for n: int in [0, 1, xs.size() + 1, xs.size()]:
				k.append(j * xs.size() + i + n)
				yellow.append(1.0 - clampf(_path_dist(pos[k.back()].x, pos[k.back()].z) / 0.4, 0.0, 1.0) if cell == "grass" else 0.0)
			# the grass tile turns by quarters every 2 m, so a lawn of one 1 m tile does not read as a grid
			var turn: int = absi(hash(Vector2i(floori(c.x * 0.5), floori(c.y * 0.5)))) % 4 if grassy else 0
			for t: int in [0, 1, 2, 0, 2, 3]:
				var p: Vector3 = pos[k[t]]
				var uv := Vector2(p.x, -p.z)
				for q in turn:
					uv = Vector2(-uv.y, uv.x)
				var s: float = shade[k[t]] * (1.0 if grassy else 0.92)
				m.verts.append(p)
				m.normals.append(nrm[k[t]])
				m.uvs.append(uv)
				m.uv2s.append(Vector2(C[cell], 0.0))
				m.colors.append(Color(s, s, s).lerp(Color(s * 1.25, s * 1.1, s * 0.75), yellow[t]))
				(soft if grassy else hard).append(p)
	for part: Array in [["ground", soft, &""], ["paths", hard, &"gravel"]]:
		var body := StaticBody3D.new()
		body.name = part[0]
		if part[2] != &"":
			Surfaces.tag(body, part[2])
		var cs := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(part[1])
		cs.shape = sh
		body.add_child(cs)
		root.add_child(body)


static func _path_dist(x: float, z: float) -> float:
	var d: float = INF
	for l: Array in LOWS:
		if l[1] == "gravel" or l[1] == "grass_worn":
			d = minf(d, rect_dist(l[0], x, z))
	return d


## Baked shade: darker under the walls and the church, round each stone, under the trees.
static func _shade(x: float, z: float, marks: Array) -> float:
	var d: float = minf(minf(x - X0, XE - x), minf(z - Z_BACK, Z_STREET - z)) - WALL_T
	for r: Rect2 in CHURCH:
		d = minf(d, rect_dist(r, x, z))
	var s: float = lerpf(0.72, 1.0, clampf(d / 1.2, 0.0, 1.0))
	for k: Array in marks:
		var dd: float = Vector2(x - k[0], z - k[1]).length_squared()
		if dd < k[2] * k[2]:
			s *= lerpf(0.7, 1.0, sqrt(dd) / k[2])
	return maxf(s, 0.5)


## Rubble walls round the yard: low with iron railings along the street, head-high at the back and
## on the left, chest-high round the old section with a carriage gate on the side street.
static func _walls(m: MassMesh, s: MassMesh, body: StaticBody3D, rng: RandomNumberGenerator) -> void:
	var t: float = WALL_T
	var zb: float = StBrendans.TZ1 - 6.0   # railed back to here on the left, then walled
	ChurchyardParts.wall(m, body, Vector3(X0, 0, Z_FRONT - t * 0.5), Vector3(-FORECOURT_X, 0.55, Z_FRONT + t * 0.5), rng)
	ChurchyardParts.railing(s, Vector3(X0, 0.63, Z_FRONT), Vector3(-FORECOURT_X, 0.63, Z_FRONT))
	ChurchyardParts.wall(m, body, Vector3(FORECOURT_X, 0, Z_FRONT - t * 0.5), Vector3(XE, 0.55, Z_FRONT + t * 0.5), rng)
	ChurchyardParts.railing(s, Vector3(FORECOURT_X, 0.63, Z_FRONT), Vector3(XE, 0.63, Z_FRONT))
	for x: float in [X0, -FORECOURT_X, FORECOURT_X, X1 + 1.3, XE - t * 0.5]:
		ChurchyardParts.pier(m, body, Vector3(x, 0, Z_FRONT))
	ChurchyardParts.wall(m, body, Vector3(X0, 0, zb), Vector3(X0 + t, 0.55, Z_FRONT - t * 0.5), rng)
	ChurchyardParts.railing(s, Vector3(X0 + t * 0.5, 0.63, Z_FRONT - 0.3), Vector3(X0 + t * 0.5, 0.63, zb))
	ChurchyardParts.pier(m, body, Vector3(X0 + t * 0.5, 0, zb))
	ChurchyardParts.wall(m, body, Vector3(X0, 0, Z_BACK), Vector3(X0 + t, 1.7, zb), rng)
	# one stretch of the back wall fell and was rebuilt in dressed stone
	ChurchyardParts.wall(m, body, Vector3(X0, 0, Z_BACK), Vector3(XE, 1.7, Z_BACK + t), rng, 8)
	# the side street: walls, and the carriage gate for the hearse on the cross path
	ChurchyardParts.wall(m, body, Vector3(XE - t, 0, Z_BACK + t), Vector3(XE, 1.15, CROSS_Z - GATE_Z), rng)
	ChurchyardParts.wall(m, body, Vector3(XE - t, 0, CROSS_Z + GATE_Z), Vector3(XE, 1.15, Z_FRONT - t * 0.5), rng, -1, TREE.y)
	for k: float in [-1.0, 1.0]:
		ChurchyardParts.pier(m, body, Vector3(XE - t * 0.5, 0, CROSS_Z + k * GATE_Z), 2.0)
		ChurchyardParts.gate_leaf(s, Vector3(XE - t - 0.08, 0.08, CROSS_Z + k * (GATE_Z + 0.2)), Vector3(0, 0, k), 1.6, 1.75)
	# the old boundary's foot, flush with the grass where the side wall was taken down
	var z: float = Z_BACK + t
	while z < RAIL_Z - 0.6:
		var l: float = rng.randf_range(0.6, 1.0)
		if absf(z + l * 0.5 - CROSS_Z) > 2.1:
			var y: float = ground_y(X1 - 0.2, z + l * 0.5)
			m.box(Vector3(X1 - 0.36, y - 0.15, z), Vector3(X1 - 0.04, y + rng.randf_range(0.03, 0.06), z + l - 0.04), C.mossy, ["-y"], 0.9)
		z += l


## The line between the open forecourt and the graves: railings on a low kerb, with gates standing
## open into the yard on both side paths. On the right it runs on to the old section's wall.
static func _inner_railing(s: MassMesh, body: StaticBody3D) -> void:
	for k: float in [-1.0, 1.0]:
		ChurchyardParts.fence(s, body, k * 3.85, k * 5.6, RAIL_Z, 0.2)
		ChurchyardParts.fence(s, body, k * 7.8, X0 + WALL_T if k < 0.0 else XE - WALL_T, RAIL_Z, 0.45)
		for x: float in [5.6, 7.8]:
			ChurchyardParts.pier(s, body, Vector3(k * x, 0, RAIL_Z), 1.55)
			ChurchyardParts.gate_leaf(s, Vector3(k * (5.95 if x < 6.0 else 7.45), 0.1, RAIL_Z - 0.1), Vector3(0, 0, -1), 0.78, 1.4)


## The main yard, youngest to oldest from the street: granite by the side paths with one fresh
## grave, marble round the near beds, slate and mossy stone along the back. Some plots stand empty.
static func _graves(m: MassMesh, body: StaticBody3D, rng: RandomNumberGenerator, marks: Array) -> void:
	for s: float in [-1.0, 1.0]:
		var z: float = StBrendans.TZ1 - 3.6
		var fresh: bool = s > 0.0
		while z > BACK_PATH_Z + 1.6:
			if fresh and z < 0.0:
				ChurchyardParts.fresh(m, at(s * 10.0, z), Vector3(-s, 0, 0))
				fresh = false
			elif rng.randf() > 0.12:
				_place(m, body, Vector2(s * 10.0, z), Vector3(-s, 0, 0), LATE, rng, marks)
			z -= rng.randf_range(1.35, 1.8)
	for side: float in [-10.3, 0.9]:   # the beds left and right of the middle path
		for row: Array in [[BACK_PATH_Z - 3.2, Vector3.BACK, MIDDLE], [CROSS_Z + 3.2, Vector3.FORWARD, MIDDLE], [CROSS_Z - 3.2, Vector3.BACK, OLD]]:
			var x: float = side + 0.6
			while x < side + 8.9:
				var by_vault: bool = row[2] == OLD and x > 5.2
				if not by_vault and rng.randf() > 0.12:
					_place(m, body, Vector2(x, row[0]), row[1], row[2], rng, marks)
				x += rng.randf_range(1.05, 1.55)


static func _place(m: MassMesh, body: StaticBody3D, q: Vector2, face: Vector3, age: Dictionary, rng: RandomNumberGenerator,
		marks: Array, state: String = "upright") -> void:
	ChurchyardParts.grave(m, body, at(q.x, q.y), face, rng, age, state)
	marks.append([q.x, q.y, 0.9])


## The old section: two rows of slate and mossy stone, facing the worn track between them, left to
## lean. About half stand, a fifth lean hard, the rest are sunk, down or broken. One family's plot
## keeps its iron railing.
static func _old_section(m: MassMesh, body: StaticBody3D, rng: RandomNumberGenerator, marks: Array) -> void:
	for row: Array in [[11.7, Vector3.RIGHT], [16.7, Vector3.LEFT]]:
		var east: bool = row[0] > 14.0
		var z: float = 7.0
		while z > Z_BACK + 1.0:
			var clear: bool = absf(z - CROSS_Z) > (4.4 if east else 2.4)   # the gate's open leaves lie along the wall
			if east:
				clear = clear and absf(z - TREE.y) > 1.9
			else:
				clear = clear and (z < PLOT.position.y - 0.6 or z > PLOT.end.y + 0.6)
			if clear and rng.randf() > 0.08:
				var r: float = rng.randf()
				var state: String = "upright" if r < 0.55 else "leaning" if r < 0.75 else "sunk" if r < 0.85 else "fallen" if r < 0.95 else "broken"
				_place(m, body, Vector2(row[0], z), row[1], OLD, rng, marks, state)
			z -= rng.randf_range(1.3, 1.9)
	var y: float = ground_y(PLOT.get_center().x, PLOT.get_center().y)
	var cs: Array = [Vector3(PLOT.position.x, y, PLOT.position.y), Vector3(PLOT.end.x, y, PLOT.position.y), Vector3(PLOT.end.x, y, PLOT.end.y), Vector3(PLOT.position.x, y, PLOT.end.y)]
	for i in 4:
		var a: Vector3 = cs[i]
		var b: Vector3 = cs[(i + 1) % 4]
		ChurchyardParts.railing(m, a, b, 0.75, 0.2)
		HouseMass._box(body, (b - a).abs() + Vector3(0.08, 0.8, 0.08), (a + b) * 0.5 + Vector3.UP * 0.4)
	for k: Array in [[-7.6, "round"], [-6.0, "obelisk"], [-4.4, "gothic"]]:
		ChurchyardParts.grave(m, body, at(11.9, k[0]), Vector3.RIGHT, rng, {"cells": ["marble"], "kinds": [k[1]], "lean": 0.05})
		marks.append([11.9, k[0], 0.9])
