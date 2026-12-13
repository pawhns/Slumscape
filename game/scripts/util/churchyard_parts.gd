class_name ChurchyardParts
extends RefCounted
## The pieces of St. Brendan's churchyard (Churchyard lays them out): walls, piers, railings and
## gates, headstones in six shapes and five states of repair, the fresh grave, the calvary, the
## family vault, yews and the old sycamore.

const C: Dictionary = Churchyard.C
const UP := Vector3.UP
const SEG_M: float = 1.8
const CHAINLINK: String = "res://scenes/props/prop_fence_chainlink_a.tscn"


## Turns everything added to m since index start about a point: old stones settle.
static func turn(m: MassMesh, start: int, about: Vector3, b: Basis, shift: Vector3 = Vector3.ZERO) -> void:
	for i in range(start, m.verts.size()):
		m.verts[i] = about + shift + b * (m.verts[i] - about)
		m.normals[i] = b * m.normals[i]


## A rubble wall with a stone coping, in 1.8 m lengths that have settled a few centimetres apart.
## patch: the length rebuilt in dressed stone. heave_z: where a tree's roots have tilted the coping.
static func wall(m: MassMesh, body: StaticBody3D, lo: Vector3, hi: Vector3, rng: RandomNumberGenerator, patch: int = -1,
		heave_z: float = INF) -> void:
	var along_x: bool = hi.x - lo.x > hi.z - lo.z
	var d: Vector3 = Vector3.RIGHT if along_x else Vector3.BACK
	var length: float = (hi - lo).dot(d)
	var n: int = maxi(roundi(length / SEG_M), 1)
	for i in n:
		var a: Vector3 = lo + d * (length * i / n)
		var b: Vector3 = hi - d * (length * (n - 1 - i) / n)
		b.y += rng.randf_range(-0.03, 0.03)
		m.box(a, b, C.coping if i == patch else C.rubble, ["-y"], 1.08 if i == patch else 1.0)
		var start: int = m.verts.size()
		m.box(Vector3(a.x, b.y, a.z) - Vector3(0.05, 0, 0.05), b + Vector3(0.05, 0.08, 0.05), C.coping, [], 0.95)
		if absf((a.z + b.z) * 0.5 - heave_z) < SEG_M * 0.5:
			turn(m, start, Vector3((a.x + b.x) * 0.5, b.y, (a.z + b.z) * 0.5), Basis(Vector3.RIGHT, 0.07) * Basis(Vector3.BACK, 0.1), UP * 0.05)
	HouseMass._box(body, hi - lo + UP * 0.08, (lo + hi) * 0.5 + UP * 0.04)


static func pier(m: MassMesh, body: StaticBody3D, at: Vector3, h: float = 1.5) -> void:
	m.box(at + Vector3(-0.3, 0, -0.3), at + Vector3(0.3, h, 0.3), C.coping, ["-y"], 1.0)
	m.box(at + Vector3(-0.36, h, -0.36), at + Vector3(0.36, h + 0.1, 0.36), C.coping, [], 0.9)
	m.tube([at + UP * (h + 0.1), at + UP * (h + 0.25), at + UP * (h + 0.42)], [0.12, 0.17, 0.0], C.coping, false, 1.0, 6)
	HouseMass._box(body, Vector3(0.6, h + 0.1, 0.6), at + UP * (h + 0.1) * 0.5)


## Iron railings from a to b: two flat rails, bars every gap m with spear tips.
static func railing(m: MassMesh, a: Vector3, b: Vector3, h: float = 1.02, gap: float = 0.14) -> void:
	var d: Vector3 = b - a
	var n: int = maxi(int(d.length() / gap), 1)
	for i in n + 1:
		var p: Vector3 = a + d * (float(i) / n)
		m.tube([p, p + UP * (h - 0.1), p + UP * h], [0.012, 0.012, 0.0], C.iron, false, 1.0, 4)
	for y: float in [0.08, h - 0.2]:
		LandmarkKit.member(m, a + UP * y, b + UP * y, 0.035, C.iron)


## Railings on a low stone kerb along x at z.
static func fence(m: MassMesh, body: StaticBody3D, xa: float, xb: float, z: float, kerb: float) -> void:
	var lo := Vector3(minf(xa, xb), 0, z - 0.15)
	var hi := Vector3(maxf(xa, xb), kerb, z + 0.15)
	m.box(lo, hi, C.coping, ["-y"], 0.95)
	railing(m, Vector3(lo.x, kerb, z), Vector3(hi.x, kerb, z))
	HouseMass._box(body, hi - lo + UP * 1.0, (lo + hi) * 0.5 + UP * 0.5)


## One iron gate leaf hung at hinge and lying along dir (a unit vector, horizontal).
static func gate_leaf(m: MassMesh, hinge: Vector3, dir: Vector3, w: float, h: float) -> void:
	var rail_h: float = h - 0.2
	for x: float in [0.0, w]:
		LandmarkKit.member(m, hinge + dir * x, hinge + dir * x + UP * h, 0.05, C.iron)
	for y: float in [0.06, rail_h * 0.45, rail_h]:
		LandmarkKit.member(m, hinge + UP * y, hinge + dir * w + UP * y, 0.035, C.iron)
	LandmarkKit.member(m, hinge + UP * 0.06, hinge + dir * w + UP * rail_h * 0.45, 0.025, C.iron)
	var n: int = maxi(roundi(w / 0.14), 2)
	for i in range(1, n):
		var p: Vector3 = hinge + dir * (w * i / n)
		m.tube([p + UP * 0.06, p + UP * (h - 0.08), p + UP * (h + 0.02)], [0.012, 0.012, 0.0], C.iron, false, 1.0, 4)


## A slab's outline in its face: round or pointed or shouldered, its foot at y0.
static func _outline(kind: String, w: float, h: float, y0: float = 0.0) -> Array:
	if kind == "gothic":
		return ChurchKit.arch_outline(0.0, w, y0, y0 + h - w * 0.866, 3)
	if kind == "shouldered":
		return [Vector2(-w * 0.5, y0), Vector2(-w * 0.5, y0 + h - 0.12), Vector2(-w * 0.3, y0 + h - 0.12), Vector2(-w * 0.3, y0 + h),
			Vector2(w * 0.3, y0 + h), Vector2(w * 0.3, y0 + h - 0.12), Vector2(w * 0.5, y0 + h - 0.12), Vector2(w * 0.5, y0)]
	var out: Array = [Vector2(-w * 0.5, y0)]
	for k in 7:
		var a: float = PI - PI * k / 6.0
		out.append(Vector2(cos(a) * w * 0.5, y0 + h - w * 0.5 + sin(a) * w * 0.5))
	out.append(Vector2(w * 0.5, y0))
	return out


## A slab standing on the face's plane: outline front and back, and its edge all round.
static func _slab(m: MassMesh, f: Dictionary, outline: Array, t: float, cell: int) -> void:
	var n: Vector3 = f.n
	var back: Dictionary = ChurchKit.face((f.o as Vector3) - n * t, -(f.r as Vector3), -n)
	ChurchKit.poly(m, f, outline, [], 0.0, cell, 1.0)
	ChurchKit.poly(m, back, outline.map(func(q: Vector2) -> Vector2: return Vector2(-q.x, q.y)), [], 0.0, cell, 0.85)
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var e: Vector2 = (b - a).normalized()   # the outline runs clockwise seen from the front: out is to its left
		m.quad(ChurchKit.p(f, a.x, a.y), ChurchKit.p(f, b.x, b.y), ChurchKit.p(f, b.x, b.y, -t), ChurchKit.p(f, a.x, a.y, -t),
			(f.r as Vector3) * -e.y + UP * e.x, cell, 0.9)


## One grave: its stone at `at` (on the ground), the inscription toward `face`, its plot in front.
## state: upright, leaning, sunk, fallen (on its back) or broken (a stub, the top lying before it).
static func grave(m: MassMesh, body: StaticBody3D, at: Vector3, face: Vector3, rng: RandomNumberGenerator, age: Dictionary,
		state: String = "upright") -> void:
	var kind: String = age.kinds[rng.randi() % (age.kinds as Array).size()]
	var cell: int = C[age.cells[rng.randi() % (age.cells as Array).size()]]
	var w: float = rng.randf_range(0.5, 0.72)
	var h: float = rng.randf_range(0.7, 1.05)
	var rt: Vector3 = face.cross(UP)   # the viewer's right as they read it
	var f: Dictionary = ChurchKit.face(at, rt, face)
	var start: int = m.verts.size()
	var flat := Basis(UP, rng.randf_range(-0.25, 0.25)) * Basis(rt, PI * 0.5 - rng.randf_range(0.0, 0.08))
	if state == "fallen" or state == "broken":
		if not kind in ["round", "gothic", "shouldered"]:
			kind = "round"
		if state == "fallen":
			_slab(m, f, _outline(kind, w, h), 0.09, cell)
			turn(m, start, at, flat, UP * 0.07)
			return
		_slab(m, f, [Vector2(-w * 0.5, -0.2), Vector2(-w * 0.5, 0.44), Vector2(-w * 0.1, 0.3), Vector2(w * 0.2, 0.36), Vector2(w * 0.5, 0.24), Vector2(w * 0.5, -0.2)], 0.09, cell)
		start = m.verts.size()
		_slab(m, f, _outline(kind, w, h * 0.65), 0.09, cell)
		turn(m, start, at, flat, face * (h * 0.65 + 0.25) + UP * 0.07)
		return
	# the bases run 0.3 m into the ground: it falls away toward the path
	m.box(at - (rt * (w * 0.5 + 0.06) + face * 0.12).abs() - UP * 0.3, at + (rt * (w * 0.5 + 0.06) + face * 0.12).abs() + UP * 0.1, cell, ["-y"], 0.9)
	var c: Vector3 = at + face * 1.05
	match kind:
		"cross":   # on a stepped base
			m.box(at - _ext(rt * 0.22, face * 0.12), at + _ext(rt * 0.22, face * 0.12) + UP * 0.3, cell, ["-y"], 0.95)
			m.box(at - _ext(rt * 0.06, face * 0.06), at + _ext(rt * 0.06, face * 0.06) + UP * (h + 0.5), cell, ["-y"], 1.0)
			m.box(at - _ext(rt * 0.3, face * 0.06) + UP * (0.3 + h * 0.72), at + _ext(rt * 0.3, face * 0.06) + UP * (0.42 + h * 0.72), cell, [], 1.0)
		"obelisk":   # for a family that had money once
			m.box(at - _ext(rt * 0.32, face * 0.32) - UP * 0.3, at + _ext(rt * 0.32, face * 0.32) + UP * 0.6, cell, ["-y"], 0.95)
			m.tube([at + UP * 0.6, at + UP * (1.2 + h), at + UP * (1.4 + h)], [0.26, 0.14, 0.0], cell, false, 1.0, 4)
		"ledger":   # a slab over the whole grave
			m.box(c - _ext(rt * 0.45, face * 0.95) - UP * 0.3, c + _ext(rt * 0.45, face * 0.95) + UP * 0.16, cell, ["-y"], 1.0)
		"kerbed":   # a kerb round marble chips, a small stone
			for side: float in [-1.0, 1.0]:
				m.box(c + rt * side * 0.45 - _ext(rt * 0.06, face * 0.95) - UP * 0.3, c + rt * side * 0.45 + _ext(rt * 0.06, face * 0.95) + UP * 0.12, cell, ["-y"], 0.95)
			m.box(c + face * 0.92 - _ext(rt * 0.45, face * 0.04) - UP * 0.3, c + face * 0.92 + _ext(rt * 0.45, face * 0.04) + UP * 0.12, cell, ["-y"], 0.95)
			m.box(c - _ext(rt * 0.39, face * 0.9), c + _ext(rt * 0.39, face * 0.9) + UP * 0.07, C.gravel, ["-y"], 1.1)
			_slab(m, f, _outline("gothic", 0.45, 0.6, 0.05), 0.07, cell)
		_:
			_slab(m, f, _outline(kind, w, h, 0.05), 0.09, cell)
	var lean: float = age.lean
	if kind != "ledger" and kind != "kerbed":
		var b := Basis(rt, rng.randf_range(-lean, lean)) * Basis(face, rng.randf_range(-lean, lean) * 0.6)
		if state == "leaning":
			b = Basis(rt, rng.randf_range(0.09, 0.15) * (1.0 if rng.randf() > 0.35 else -1.0)) * Basis(face, rng.randf_range(-0.12, 0.12))
		turn(m, start, at, b, UP * (-0.3 if state == "sunk" else 0.0))
		var top: float = (h + 0.15) * (2.0 if kind == "obelisk" else 1.0) - (0.3 if state == "sunk" else 0.0)
		HouseMass._box(body, (rt * (w + 0.12) + face * 0.24).abs() + UP * top, at + UP * top * 0.5)


static func _ext(a: Vector3, b: Vector3) -> Vector3:
	return (a + b).abs()


static func fresh(m: MassMesh, at: Vector3, face: Vector3) -> void:
	var rt: Vector3 = face.cross(UP)
	var c: Vector3 = at + face * 1.05
	m.box(c - _ext(rt * 0.45, face * 0.95) - UP * 0.3, c + _ext(rt * 0.45, face * 0.95) + UP * 0.14, C.soil, ["-y"], 1.0)
	m.box(c - _ext(rt * 0.34, face * 0.75), c + _ext(rt * 0.34, face * 0.75) + UP * 0.24, C.soil, ["-y"], 1.08)
	m.box(c - _ext(rt * 0.3, face * 0.3) + UP * 0.24, c + _ext(rt * 0.3, face * 0.3) + UP * 0.32, C.flowers, ["-y"], 1.1)
	m.box(at - _ext(rt * 0.04, face * 0.02), at + _ext(rt * 0.04, face * 0.02) + UP * 0.9, C.bark, ["-y"], 0.8)   # the wooden marker
	m.box(at - _ext(rt * 0.22, face * 0.02) + UP * 0.62, at + _ext(rt * 0.22, face * 0.02) + UP * 0.7, C.bark, [], 0.8)


## The calvary at the cross of paths: a stone cross on three steps, the yard's centrepiece.
static func calvary(m: MassMesh, body: StaticBody3D, at: Vector3) -> void:
	for i in 3:
		var r: float = 1.4 - i * 0.4
		m.box(at + Vector3(-r, i * 0.2, -r), at + Vector3(r, (i + 1) * 0.2, r), C.coping, ["-y"], 1.0 - i * 0.04)
	m.box(at + Vector3(-0.14, 0.6, -0.14), at + Vector3(0.14, 4.2, 0.14), C.granite, ["-y"], 1.0)
	m.box(at + Vector3(-0.85, 3.1, -0.14), at + Vector3(0.85, 3.38, 0.14), C.granite, [], 1.0)
	HouseMass._box(body, Vector3(2.8, 0.6, 2.8), at + UP * 0.3)


## A small family vault: mossy walls, a pitched slate roof, an iron door facing the middle path.
static func vault(m: MassMesh, body: StaticBody3D, at: Vector3) -> void:
	var hw: float = 1.3
	var d: float = 1.6
	m.box(at + Vector3(-hw, 0, -d), at + Vector3(hw, 2.4, d), C.mossy, ["-y"], 0.95)
	for z: float in [-d, d]:
		ChurchKit.poly(m, ChurchKit.face(at + Vector3(0, 0, z), Vector3.RIGHT * signf(z), Vector3.BACK * signf(z)),
			[Vector2(-hw, 2.4), Vector2(hw, 2.4), Vector2(0, 3.5)], [], 0.0, C.mossy)
	for s: float in [-1.0, 1.0]:
		m.quad(at + Vector3(s * (hw + 0.15), 2.3, -d - 0.15), at + Vector3(s * (hw + 0.15), 2.3, d + 0.15),
			at + Vector3(0, 3.55, d + 0.15), at + Vector3(0, 3.55, -d - 0.15), Vector3(s * 1.1, hw, 0).normalized(), C.slate, 1.0)
	var f := ChurchKit.face(at + Vector3(-hw, 0, 0), Vector3.BACK, Vector3.LEFT)
	m.slab(f.o, f.r, UP, f.n, -0.5, 0.5, 0.0, 1.9, 0.0, 0.04, C.iron, 0.8)
	ChurchKit.strip(m, f, ChurchKit.arc(0.0, 1.0, 1.9, 0.18, 3), 0.18, 0.0, 0.08, C.coping)
	HouseMass._box(body, Vector3(hw * 2, 2.4, d * 2), at + UP * 1.2)


## An Irish yew: a dark column of foliage on a short trunk, a little different each time.
static func yew(m: MassMesh, body: StaticBody3D, at: Vector3, rng: RandomNumberGenerator) -> void:
	var h: float = rng.randf_range(3.6, 5.2)
	var r: float = rng.randf_range(0.85, 1.05)
	m.tube([at, at + UP * 0.7], [0.18, 0.16], C.bark, false, 1.0, 6)
	m.tube([at + UP * 0.5, at + UP * 0.9, at + UP * h * 0.45, at + UP * h * 0.8, at + UP * h],
		[r * 0.7, r, r * 1.05, r * 0.75, 0.0], C.yew, false, 1.0, 8)
	HouseMass._box(body, Vector3(1.5, 3.0, 1.5), at + UP * 1.5)


## The old sycamore in the corner by the side street: a leaning trunk with its roots up, four
## limbs and a broad crown in clumps of leaf, lighter than the yews.
static func sycamore(m: MassMesh, body: StaticBody3D, at: Vector3, rng: RandomNumberGenerator) -> void:
	var fork: Vector3 = at + Vector3(-0.45, 3.4, 0.25)
	m.tint = Color(0.95, 0.92, 0.8)   # mottled pale, as sycamore bark peels: the mossy stone cell reads as it
	m.tube([at - UP * 0.2, at + UP * 0.35, at + Vector3(-0.12, 1.5, 0.08), fork, fork + Vector3(-0.2, 1.6, 0.1)], [0.62, 0.46, 0.42, 0.38, 0.22], C.mossy, false, 1.0, 8)
	for k in 5:
		var a: float = TAU * k / 5.0 + rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		m.tube([at + d * 0.25 + UP * 0.35, at + d * 0.7 + UP * 0.1, at + d * rng.randf_range(1.1, 1.5) - UP * 0.12], [0.2, 0.14, 0.04], C.mossy, false, 0.9, 5)
	var tips: Array = [fork + Vector3(-0.3, 3.2, 0.1)]
	for k in 4:
		var a: float = TAU * k / 4.0 + 0.5 + rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var tip: Vector3 = fork + d * rng.randf_range(2.2, 2.9) + UP * rng.randf_range(1.5, 2.3)
		m.tube([fork - UP * 0.1, fork.lerp(tip, 0.5) + UP * 0.3, tip], [0.22, 0.15, 0.07], C.mossy, false, 0.95, 6)
		tips.append(tip)
	m.tint = Color(0.92, 1.0, 0.8)
	for i in tips.size():
		_leaf_clump(m, tips[i], rng.randf_range(1.9, 2.2) if i == 0 else rng.randf_range(1.5, 1.9), rng)
		for j in 2:
			_leaf_clump(m, (tips[i] as Vector3) + Vector3(rng.randf_range(-1.3, 1.3), rng.randf_range(-0.3, 0.9), rng.randf_range(-1.3, 1.3)), rng.randf_range(0.8, 1.2), rng)
	m.tint = Color.WHITE
	HouseMass._box(body, Vector3(0.9, 3.0, 0.9), at + UP * 1.5)


## A lump of foliage: a rough ball, flatter than it is wide, its rings pushed about.
static func _leaf_clump(m: MassMesh, c: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	var pts: Array = []
	var radii: Array = []
	for k in 6:
		var a: float = PI * k / 5.0
		pts.append(c + Vector3(rng.randf_range(-0.12, 0.12) * r, -cos(a) * r * 0.72, rng.randf_range(-0.12, 0.12) * r))
		radii.append(sin(a) * r * rng.randf_range(0.88, 1.08) if k > 0 and k < 5 else 0.0)
	m.tube(pts, radii, C.grass, false, 1.0, 8)


## The alley between the yard wall and the house on its left (L10580): a rusty chain-link gate
## standing half open. Something to see, nothing to bump: it has no collider.
static func alley_gate(hinge: Vector3) -> Node3D:
	var gate: Node3D = (load(CHAINLINK) as PackedScene).instantiate()
	gate.name = "alley_gate"
	var hit: Node = gate.get_node("StaticBody3D")
	gate.remove_child(hit)
	hit.free()
	for mi: MeshInstance3D in gate.find_children("*", "MeshInstance3D", true, false):
		var mat: StandardMaterial3D = (mi.get_surface_override_material(0) as StandardMaterial3D).duplicate()
		mat.albedo_color = Color(0.72, 0.46, 0.3)
		mi.set_surface_override_material(0, mat)
		mi.position = Vector3.ZERO   # the model's meshes sit 1.79 m off its origin (docs/PROGRESS.md 2026-12-13)
	var b: Basis = Basis(UP, deg_to_rad(55.0)) * Basis.from_scale(Vector3(0.42, 0.95, 1.0))   # a 2.5 m panel as a 1.05 m leaf
	gate.transform = Transform3D(b, hinge + b * Vector3(1.25, 0, 0))
	return gate
