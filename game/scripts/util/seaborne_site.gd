class_name SeaborneSite
extends RefCounted
## The Seaborne Casino and Residences site in the container port (01_world.md: the countdown, Grand
## Opening in 212 Days): a hammerhead tower crane over the dig, the tallest thing on the east side
## of the city, and the giant countdown board over the site's hoarding facing the road (developer
## 2026-12-12: tall landmarks to steer by, billboards for height). The board's day count follows
## the sim through Billboard.set_days. Local space: the road is at +z, origin at the lot's centre.

const CELL: Dictionary = HouseMass.CELL
const MAST_H: float = 58.0
const JIB_M: float = 50.0
const COUNTER_JIB_M: float = 16.0
const MAST_W: float = 2.2
const YELLOW: Color = Color(1.25, 1.0, 0.32)


## spec: slew (jib heading in degrees, default by seed), days, front_m (the hoarding's distance in
## front of the origin, default 38), tilt_deg (the hoarding line's turn about its middle), segments
## ([[x0, x1], ...] of hoarding along the line, default a gate at -4..6), seed. Returns "seaborne_site" with children crane, board.
static func build(spec: Dictionary = {}) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 212))
	var root := Node3D.new()
	root.name = "seaborne_site"
	var body := StaticBody3D.new()
	body.name = "StaticBody3D"
	root.add_child(body)
	var crane := _crane(body, deg_to_rad(float(spec.get("slew", rng.randf_range(0.0, 360.0)))), rng)
	root.add_child(crane)
	var front: float = float(spec.get("front_m", 38.0))
	# The hoarding follows the street, not the lot: tilt_deg turns its line about its middle so it
	# runs along the building line (tools/area_audit.gd found the square line crossing the road).
	var line := Node3D.new()
	line.name = "hoarding_line"
	line.position = Vector3(0, 0, front)
	line.rotation.y = deg_to_rad(float(spec.get("tilt_deg", 0.0)))
	root.add_child(line)
	var line_body := StaticBody3D.new()
	line_body.name = "StaticBody3D"
	line.add_child(line_body)
	var board: Node3D = Billboard.build({"kind": "spectacular", "face": "seaborne", "foot_m": 4.0,
		"days": int(spec.get("days", 212)), "seed": 3})
	board.name = "board"
	root.add_child(board)
	board.transform = Transform3D(line.transform.basis, line.transform * Vector3(-12.0, 0, -1.5))
	# the hoarding: painted plywood on posts along the road, a gate in it for the trucks
	var m := MassMesh.new()
	m.tint = Color(0.36, 0.42, 0.62)
	var segs: Array = []   # spec segments: [[x0, x1], ...] along the line, the gaps where a street meets it
	for sg: Array in spec.get("segments", [[-60.0, -4.0], [6.0, 60.0]]):
		segs.append(Vector2(float(sg[0]), float(sg[1])))
	for seg: Vector2 in segs:
		m.box(Vector3(seg.x, 0, -0.05), Vector3(seg.y, 2.44, 0.05), CELL.trim)
		HouseMass._box(line_body, Vector3(seg.y - seg.x, 2.44, 0.1), Vector3((seg.x + seg.y) * 0.5, 1.22, 0.0))
	m.tint = Color.WHITE
	var x: float = -60.0
	while x <= 60.0:
		if segs.any(func(sg: Vector2) -> bool: return x >= sg.x - 0.01 and x <= sg.y + 0.01):
			m.box(Vector3(x - 0.05, 0, -0.15), Vector3(x + 0.05, 2.5, -0.05), CELL.trim, [], 0.8)
		x += 2.44
	var mi := MeshInstance3D.new()
	mi.name = "hoarding"
	mi.mesh = m.commit(HouseMass._material())
	line.add_child(mi)
	root.set_meta("height_m", MAST_H + 9.0)
	return root


## The hammerhead tower crane, slewed to heading yaw.
static func _crane(body: StaticBody3D, yaw: float, rng: RandomNumberGenerator) -> Node3D:
	var node := Node3D.new()
	node.name = "crane"
	var m := MassMesh.new()
	m.box(Vector3(-3.0, 0, -3.0), Vector3(3.0, 1.0, 3.0), CELL.coping, ["-y"])   # the foundation
	HouseMass._box(body, Vector3(MAST_W, MAST_H, MAST_W), Vector3(0, MAST_H * 0.5, 0))
	m.tint = YELLOW
	LandmarkKit.lattice(m, Vector3(0, 1.0, 0), Vector3(0, MAST_H, 0), MAST_W, MAST_W, Vector3.BACK, 0.18, 2.4, CELL.flashing)
	# the climbing ladder inside the mast, and a rest platform with a rail at every section joint
	m.tint = YELLOW
	LandmarkKit.ladder(m, Vector3(0, 1.0, -MAST_W * 0.5 + 0.1), MAST_H - 1.0, Vector3.BACK, 0.45, false)
	var py: float = 12.0
	while py < MAST_H - 4.0:
		m.box(Vector3(-MAST_W * 0.5 + 0.1, py - 0.05, -MAST_W * 0.5 + 0.1), Vector3(MAST_W * 0.5 - 0.1, py, -MAST_W * 0.5 + 0.9), CELL.flashing, ["-y"], 1.0)
		LandmarkKit.member(m, Vector3(-MAST_W * 0.5 + 0.1, py - 0.08, -MAST_W * 0.5 + 0.9), Vector3(MAST_W * 0.5 - 0.1, py - 0.08, -MAST_W * 0.5 + 0.9), 0.1, CELL.flashing)
		py += 12.0
	# the ballast blocks round the foot, and the site's two floods on the mast aimed at the dig
	m.tint = Color.WHITE
	for k in 4:
		var a: float = TAU * k / 4.0
		var c := Vector3(cos(a), 0, sin(a)) * 2.4
		m.box(c + Vector3(-0.6, 1.0, -0.6), c + Vector3(0.6, 2.0, 0.6), CELL.coping, ["-y"], 0.9)
	m.tint = Color(0.4, 0.4, 0.4)
	var fpts: Array = []
	var fn: Array = []
	for sx: float in [-1.0, 1.0]:
		var fp := Vector3(sx * (MAST_W * 0.5 + 0.3), 30.0, MAST_W * 0.5 + 0.3)
		var aim: Vector3 = Vector3(sx * 0.4, -0.7, 1.0).normalized()
		LandmarkKit.flood(m, fp, aim, 0.5)
		fpts.append(fp)
		fn.append(aim)
	m.tint = Color.WHITE
	LandmarkKit.lamps(node, fpts, fn, 0.55, LandmarkKit.HALIDE, "floods")
	LandmarkKit.weather(m, 0, 0.0, 3.0)
	var base := MeshInstance3D.new()
	base.name = "mast"
	base.mesh = m.commit(LandmarkKit.material())
	node.add_child(base)
	# everything above the slewing ring turns with the jib: built along +z, then the node is slewed
	var upper := Node3D.new()
	upper.name = "slewing"
	upper.rotation.y = yaw
	node.add_child(upper)
	m = MassMesh.new()
	m.tint = YELLOW
	var dir := Vector3.BACK
	var side: Vector3 = Vector3.RIGHT
	var top := Vector3(0, MAST_H, 0)
	m.box(Vector3(-1.4, MAST_H, -1.4), Vector3(1.4, MAST_H + 1.0, 1.4), CELL.flashing, [], 0.9)   # slewing unit
	var jy: float = MAST_H + 1.6
	LandmarkKit.lattice(m, Vector3(0, jy, 0) - dir * 1.2, Vector3(0, jy, 0) + dir * JIB_M, 1.5, 1.5, Vector3.UP, 0.14, 2.5, CELL.flashing)
	LandmarkKit.lattice(m, Vector3(0, jy, 0) + dir * 1.2, Vector3(0, jy, 0) - dir * COUNTER_JIB_M, 1.8, 1.0, Vector3.UP, 0.16, 2.5, CELL.flashing)
	# the cat head over the slew, and its pendant ties out to the jib and back to the counter-jib
	var head := Vector3(0, jy + 9.0, 0)
	for s: float in [-0.6, 0.6]:
		LandmarkKit.member(m, Vector3(0, jy + 0.8, 0) + side * s + dir * 0.8, head, 0.25, CELL.flashing)
		LandmarkKit.member(m, Vector3(0, jy + 0.8, 0) + side * s - dir * 0.8, head, 0.25, CELL.flashing)
	m.tint = Color(0.5, 0.5, 0.5)
	LandmarkKit.member(m, head, Vector3(0, jy + 0.75, 0) + dir * JIB_M * 0.62, 0.06, CELL.iron)
	LandmarkKit.member(m, head, Vector3(0, jy + 0.5, 0) - dir * (COUNTER_JIB_M - 1.0), 0.06, CELL.iron)
	# counterweights: concrete slabs stacked at the counter-jib's end
	for k in 4:
		# each slab 0.6 m thick across the counter-jib, hung below its deck (axis-aligned boxes, so
		# their footprint is the slab's bounding box at this heading)
		var c: Vector3 = Vector3(0, jy - 2.4, 0) - dir * (COUNTER_JIB_M - 2.0 - k * 0.7)
		var a: Vector3 = c - side * 1.4 - dir * 0.3
		var b: Vector3 = c + side * 1.4 + dir * 0.3
		m.box(Vector3(minf(a.x, b.x), c.y, minf(a.z, b.z)), Vector3(maxf(a.x, b.x), c.y + 2.0, maxf(a.z, b.z)), CELL.coping, [], 0.9)
	# the cab beside the slew, glazed on its front, its jib side and its floor's front edge
	m.tint = Color(1.15, 1.15, 1.1)
	var cab: Vector3 = Vector3(0, MAST_H + 1.0, 0) + side * 2.0 + dir * 0.6
	m.box(cab + Vector3(-1.0, 0, -1.0), cab + Vector3(1.0, 2.4, 1.0), CELL.flashing)
	m.box(cab + Vector3(-1.1, 2.4, -1.1), cab + Vector3(1.1, 2.55, 1.1), CELL.flashing, [], 0.8)   # roof lip
	m.tint = Color.WHITE
	m.rect(cab + Vector3(0, 0, 1.0), Vector3.RIGHT, Vector3.UP, Vector3.BACK, -0.85, 0.85, 0.5, 2.2, CELL.glass, 1.0, 920.0, 0.01)
	m.rect(cab + Vector3(1.0, 0, 0), Vector3.FORWARD, Vector3.UP, Vector3.RIGHT, -0.85, 0.85, 0.9, 2.2, CELL.glass, 1.0, 920.0, 0.01)
	m.rect(cab + Vector3(-1.0, 0, 0), Vector3.BACK, Vector3.UP, Vector3.LEFT, -0.85, 0.3, 0.9, 2.2, CELL.glass, 1.0, 920.0, 0.01)
	# walkways: a rail down each side of the counter-jib's deck and a catwalk along the jib's foot
	m.tint = Color(0.6, 0.6, 0.6)
	for sx: float in [-1.0, 1.0]:
		LandmarkKit.rail(m, Vector3(0, jy - 0.5, 0) + side * sx * 0.95 - dir * 1.4, Vector3(0, jy - 0.5, 0) + side * sx * 0.95 - dir * (COUNTER_JIB_M - 0.5), 1.0, 2.0, 0.02)
	m.box(Vector3(-0.35, jy - 0.8, 1.2), Vector3(0.35, jy - 0.74, JIB_M - 0.5), CELL.iron, [], 0.8)
	# the slewing ring's platform round the top of the mast, railed
	m.box(Vector3(-2.2, MAST_H - 0.1, -2.2), Vector3(2.2, MAST_H, 2.2), CELL.iron, [], 0.8)
	for e: Array in [[Vector3(-2.2, MAST_H, -2.2), Vector3(2.2, MAST_H, -2.2)], [Vector3(2.2, MAST_H, -2.2), Vector3(2.2, MAST_H, 2.2)],
			[Vector3(-2.2, MAST_H, -2.2), Vector3(-2.2, MAST_H, 2.2)]]:
		LandmarkKit.rail(m, e[0], e[1], 1.0, 1.5, 0.02)
	# a name plate on the counter-jib's rail, the builder's name the city reads from below
	m.tint = Color(0.25, 0.32, 0.55)
	for sx: float in [-1.0, 1.0]:
		var x0: float = minf(sx * 1.0, sx * 1.06)
		m.box(Vector3(x0, jy - 0.5, -(COUNTER_JIB_M - 2.0)), Vector3(x0 + 0.06, jy + 0.6, -3.0), CELL.flashing, [], 0.95)
	m.tint = Color.WHITE
	# trolley out on the jib, ropes down to the hook block
	var r: float = rng.randf_range(14.0, JIB_M - 4.0)
	var tr: Vector3 = Vector3(0, jy - 0.9, 0) + dir * r
	m.tint = YELLOW
	m.box(tr - Vector3(0.9, 0.5, 0.9), tr + Vector3(0.9, 0.0, 0.9), CELL.flashing)
	var hook_y: float = rng.randf_range(12.0, 40.0)
	m.tint = Color(0.45, 0.45, 0.45)
	for o: float in [-0.3, 0.3]:
		LandmarkKit.member(m, tr + side * o, Vector3(tr.x, hook_y + 1.2, tr.z) + side * o, 0.05, CELL.iron)
	m.tint = YELLOW
	m.box(Vector3(tr.x - 0.5, hook_y, tr.z - 0.35), Vector3(tr.x + 0.5, hook_y + 1.2, tr.z + 0.35), CELL.flashing)
	m.tint = Color.WHITE
	m.pipe(Vector3(tr.x, hook_y, tr.z), Vector3(tr.x, hook_y - 0.6, tr.z), 0.08, CELL.iron, true)
	var mi := MeshInstance3D.new()
	mi.name = "jib"
	mi.mesh = m.commit(LandmarkKit.material())
	upper.add_child(mi)
	LandmarkKit.beacons(upper, [head + Vector3.UP * 0.6, Vector3(0, jy + 1.0, 0) + dir * JIB_M,
		Vector3(0, jy + 1.0, 0) + dir * JIB_M * 0.5, Vector3(0, jy + 0.8, 0) - dir * COUNTER_JIB_M], 0.9)
	return node
