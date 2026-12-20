class_name StBrendansParts
extends RefCounted
## St. Brendan's pieces outside its stonework (StBrendans): the silhouette mesh past 300 m, the two
## ground floods on the tower, the front steps and lanterns, the parish board, the dated stones, and the colliders.

const PLAQUES: String = "res://assets/textures/church_plaques_sign.png"


## About 600 triangles: tower, parapet and pinnacles, nave and chancel with their roofs, the cross.
static func silhouette(m: MassMesh) -> void:
	var c: Dictionary = StBrendans.C
	m.box(Vector3(-StBrendans.TW, 0, StBrendans.TZ0), Vector3(StBrendans.TW, StBrendans.TOWER_TOP, StBrendans.TZ1), c.rubble_sooty, ["-y", "+y"])
	m.box(Vector3(-StBrendans.TW - 0.2, StBrendans.TOWER_TOP, StBrendans.TZ0 - 0.2), Vector3(StBrendans.TW + 0.2, StBrendans.TOWER_TOP + 1.05, StBrendans.TZ1 + 0.2), c.ashlar, ["-y"])
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * (StBrendans.TW - 0.45) - 0.45, 0, StBrendans.TZ1), Vector3(s * (StBrendans.TW - 0.45) + 0.45, 8.2, StBrendans.TZ1 + 0.8), c.ashlar, ["-y"])
		for z: float in [StBrendans.TZ0, StBrendans.TZ1]:
			var p := Vector3(s * StBrendans.TW, StBrendans.TOWER_TOP + 1.2, z)
			m.box(p + Vector3(-0.5, -1.2, -0.5), p + Vector3(0.5, 2.8, 0.5), c.ashlar, ["-y"])
			m.tube([p + Vector3.UP * 2.8, p + Vector3.UP * (StBrendans.HEIGHT_M - p.y)], [0.4, 0.0], c.ashlar, false, 1.0, 4)
	for b: Array in [[StBrendans.NAVE_X, StBrendans.NAVE_EAVES, StBrendans.NAVE_Z0, StBrendans.TZ0], [StBrendans.CH_X, StBrendans.CH_EAVES, StBrendans.CH_Z0, StBrendans.NAVE_Z0]]:
		var hx: float = b[0]
		var ey: float = b[1]
		m.box(Vector3(-hx, 0, b[2]), Vector3(hx, ey, b[3]), c.rubble, ["-y", "+y"])
		var ridge: float = ey + hx * StBrendans.SLOPE
		for s: float in [-1.0, 1.0]:
			m.quad(Vector3(s * hx, ey, b[2]), Vector3(s * hx, ey, b[3]), Vector3(0, ridge, b[3]), Vector3(0, ridge, b[2]),
				Vector3(s * StBrendans.SLOPE, 1, 0).normalized(), c.slate)
		for z: float in [b[2], b[3]]:
			m._tri(Vector3(-hx, ey, z), Vector3(hx, ey, z), Vector3(0, ridge, z), Vector3(0, 0, signf(z - (b[2] + b[3]) * 0.5)), c.rubble, 1.0)
	m.box(Vector3(-0.08, 15.1, StBrendans.NAVE_Z0 - 0.18), Vector3(0.08, 16.6, StBrendans.NAVE_Z0 - 0.02), c.ashlar, ["-y"])


## Two ground floods before the steps, lighting the tower's face at night (LandmarkFloods turns them
## on while the LightRig lights the streets), and their lenses.
static func floods(root: Node3D) -> void:
	var lights := LandmarkFloods.new()
	lights.name = "floods"
	var m := MassMesh.new()
	var pts: Array = []
	var ns: Array = []
	for s: float in [-1.0, 1.0]:
		var p := Vector3(s * 4.1, 0.35, StBrendans.TZ1 + 0.9)
		var aim := Vector3(s * 0.6, 17.0, StBrendans.TZ1)
		var n: Vector3 = (aim - p).normalized()
		m.box(p + Vector3(-0.2, -0.35, -0.2), p + Vector3(0.2, -0.2, 0.2), StBrendans.C.iron, ["-y"], 0.8)
		LandmarkKit.flood(m, p, n, 0.4, StBrendans.C.iron)
		pts.append(p)
		ns.append(n)
		var l := SpotLight3D.new()
		l.position = p + n * 0.3
		lights.add_child(l)
		l.look_at_from_position(l.position, aim, Vector3.UP if absf(n.y) < 0.95 else Vector3.BACK)
		l.light_color = Color(1.0, 0.86, 0.66)
		l.light_energy = 20.0
		l.spot_range = 34.0
		l.spot_angle = 20.0
		l.spot_attenuation = 0.6
		l.shadow_enabled = false
		l.distance_fade_enabled = true
		l.distance_fade_begin = 160.0
		l.distance_fade_length = 40.0
	var mi := MeshInstance3D.new()
	mi.name = "flood_housings"
	mi.mesh = m.commit(StBrendans.material())
	mi.visibility_range_end = StBrendans.LOD_NEAR_M
	root.add_child(mi)
	root.add_child(lights)
	LandmarkKit.lamps(root, pts, ns, 0.32, LandmarkKit.HALIDE, "flood_lenses")


## The parish board (church_sign.png, 2.0 x 1.0 m at 128 px/m) on two oak posts left of the steps.
static func sign_board(root: Node3D) -> void:
	var at := Vector3(-5.6, 0.0, StBrendans.TZ1 + 1.3)
	var m := MassMesh.new()
	for s: float in [-1.0, 1.0]:
		m.box(at + Vector3(s * 0.95 - 0.06, 0.0, -0.06), at + Vector3(s * 0.95 + 0.06, 2.35, 0.06), StBrendans.C.oak, ["-y"], 0.85)
	m.box(at + Vector3(-1.08, 1.02, -0.05), at + Vector3(1.08, 2.18, 0.04), StBrendans.C.oak, [], 0.7)
	m.box(at + Vector3(-1.15, 2.18, -0.12), at + Vector3(1.15, 2.26, 0.12), StBrendans.C.lead, [], 0.8)
	var mi := MeshInstance3D.new()
	mi.name = "board"
	mi.mesh = m.commit(StBrendans.material())
	mi.visibility_range_end = StBrendans.LOD_NEAR_M
	root.add_child(mi)
	var face := MeshInstance3D.new()
	face.name = "board_face"
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 1.0)
	face.mesh = q
	face.position = at + Vector3(0.0, 1.6, 0.045)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(StBrendans.SIGN)
	_flat(mat)
	face.material_override = mat
	face.visibility_range_end = StBrendans.LOD_NEAR_M
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(face)


static func colliders(root: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "StaticBody3D"
	root.add_child(body)
	var box := func(lo: Vector3, hi: Vector3) -> void: HouseMass._box(body, hi - lo, (lo + hi) * 0.5)
	box.call(Vector3(-StBrendans.TW, 0, StBrendans.TZ0), Vector3(StBrendans.TW, StBrendans.TOWER_TOP + 1.05, StBrendans.TZ1))
	box.call(Vector3(-StBrendans.NAVE_X, 0, StBrendans.NAVE_Z0), Vector3(StBrendans.NAVE_X, StBrendans.NAVE_EAVES, StBrendans.TZ0))
	box.call(Vector3(-StBrendans.CH_X, 0, StBrendans.CH_Z0), Vector3(StBrendans.CH_X, StBrendans.CH_EAVES, StBrendans.NAVE_Z0))
	for i in 5:   # the steps, as the treads the player climbs
		box.call(Vector3(-2.1, 0, StBrendans.TZ1), Vector3(2.1, 0.17 * (i + 1), StBrendans.TZ1 + 1.5 - 0.3 * i))
	for s: float in [-1.0, 1.0]:
		box.call(Vector3(s * (StBrendans.TW - 0.45) - 0.45, 0, StBrendans.TZ1), Vector3(s * (StBrendans.TW - 0.45) + 0.45, 3.0, StBrendans.TZ1 + 1.0))
		box.call(Vector3(s * 3.45 - 0.16, 0, StBrendans.TZ1 + 1.09), Vector3(s * 3.45 + 0.16, 3.5, StBrendans.TZ1 + 1.41))


## The dated stones (developer 2026-12-13, "part of the town since it was founded"): a date stone
## over the portal, the foundation stone low on the nave's west wall beside the tower, and the
## parish war memorial in bronze on the tower's north side. One texture, church_plaques_sign.png,
## in three bands.
static func plaques(root: Node3D) -> void:
	var tex: Texture2D = load(PLAQUES)
	# [name, centre, size (m), facing yaw, texture band top, band height (of 1)]
	for p: Array in [["date_stone", Vector3(0.0, 6.35, StBrendans.TZ1 + 0.03), Vector2(1.2, 0.38), 0.0, 0.0, 40.0 / 128.0],
			["foundation_stone", Vector3(4.0, 0.62, StBrendans.TZ0 + 0.03), Vector2(0.95, 0.3), 0.0, 40.0 / 128.0, 40.0 / 128.0],
			["war_memorial", Vector3(-StBrendans.TW - 0.03, 1.55, 5.4), Vector2(0.9, 0.34), -PI * 0.5, 80.0 / 128.0, 48.0 / 128.0]]:
		var mi := MeshInstance3D.new()
		mi.name = p[0]
		var q := QuadMesh.new()
		q.size = p[2]
		mi.mesh = q
		mi.position = p[1]
		mi.rotation.y = p[3]
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tex
		_flat(mat)
		mat.uv1_scale = Vector3(1.0, p[5], 1.0)
		mat.uv1_offset = Vector3(0.0, p[4], 0.0)
		mi.material_override = mat
		mi.visibility_range_end = 60.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)


## Before the tower: five granite steps between the buttresses with iron rails, two lantern posts.
static func front(m: MassMesh, lod: int, lamps: Array, lamp_n: Array) -> void:
	for i in 5:
		m.box(Vector3(-2.1, 0.0, StBrendans.TZ1), Vector3(2.1, 0.17 * (i + 1), StBrendans.TZ1 + 1.5 - 0.3 * i), StBrendans.C.steps, ["-y"], 1.0 - 0.03 * (i % 2))
		# worn: a darker, polished hollow down the middle of each tread where 150 years walked
		var tz: float = StBrendans.TZ1 + 1.5 - 0.3 * i
		m.rect(Vector3(0, 0.17 * (i + 1) + 0.004, 0), Vector3.RIGHT, Vector3.FORWARD, Vector3.UP, -0.75, 0.75, -tz + 0.04, -tz + 0.27, StBrendans.C.steps, 0.82)
	if lod == 0:
		for s: float in [-1.0, 1.0]:
			LandmarkKit.rail(m, Vector3(s * 1.85, StBrendans.THRESHOLD, StBrendans.TZ1 + 0.15), Vector3(s * 1.85, 0.0, StBrendans.TZ1 + 1.55), 0.95, 1.0, 0.025, StBrendans.C.iron)
	for s: float in [-1.0, 1.0]:
		var b := Vector3(s * 3.45, 0.0, StBrendans.TZ1 + 1.25)
		m.box(b + Vector3(-0.16, 0, -0.16), b + Vector3(0.16, 0.45, 0.16), StBrendans.C.iron, ["-y"], 0.8)
		m.tube([b + Vector3.UP * 0.45, b + Vector3.UP * 2.9, b + Vector3.UP * 3.0], [0.06, 0.05, 0.09], StBrendans.C.iron, false, 1.0, 6)
		m.box(b + Vector3(-0.2, 3.0, -0.2), b + Vector3(0.2, 3.05, 0.2), StBrendans.C.iron, [], 0.8)
		m.box(b + Vector3(-0.17, 3.05, -0.17), b + Vector3(0.17, 3.5, 0.17), StBrendans.C.quarry_glass, ["-y", "+y"], 0.6)
		m.tube([b + Vector3.UP * 3.5, b + Vector3.UP * 3.78], [0.27, 0.0], StBrendans.C.iron, false, 1.0, 4)
		for n: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
			lamps.append(b + Vector3.UP * 3.27 + n * 0.17)
			lamp_n.append(n)


## The props' material settings (Clean PS2 rendering rules): nearest with mipmaps so the lettering
## doesn't shimmer from across the street, Lambert, no specular, no metal.
static func _flat(mat: StandardMaterial3D) -> void:
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.metallic_specular = 0.0
	mat.metallic = 0.0
	mat.roughness = 1.0
