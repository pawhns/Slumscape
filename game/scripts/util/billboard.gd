class_name Billboard
extends RefCounted
## A billboard: a 6 x 3 m poster panel (a 30-sheet, the size that sat on rooftops and lots in
## 2003) on steel, built in code like the house body (MassMesh, the house_mass atlas) so it shares
## its draw calls' material. Developer (2026-12-12): billboards from the sign brands, placed round the
## city for height. Two kinds:
##   "roof": on a flat roof, three I-beam uprights braced back to the deck, a catwalk with a rail
##           along the bottom and gooseneck lamps lighting the face at night.
##   "pole": a monopole 8 to 12 m tall carrying two panels back to back, catwalks on both sides and
##           a ladder up the pole (a VolumeArea ladder: a way up for the view, bible 13 pass 9).
##   "spectacular": a 16 x 8 m panel on a ground trestle (foot_m), for one-offs like the Seaborne
##           countdown over the casino site's hoarding.
## Faces come from billboard_atlas.png (tools/texture_bake/author_billboards.py). The Seaborne
## face's days are three digits laid on its panel, so set_days() can follow the countdown.
## Local space: the face looks down +z, y up from the foot, x centred.

const INDEX_PATH: String = "res://assets/textures/billboard_index.json"
const ATLAS_PATH: String = "res://assets/textures/billboard_atlas.png"
const SHADER: String = "res://shaders/billboard.gdshader"
const CELL: Dictionary = HouseMass.CELL
const POSTER: Vector2 = Vector2(6.1, 3.05)   ## a 30-sheet poster, 20 x 10 ft
const SPECTACULAR: Vector2 = Vector2(16.0, 8.0)   ## the one-off giant board on a site hoarding

## The panel being built (POSTER, or SPECTACULAR for kind "spectacular"); set from the node's meta.
static var PANEL: Vector2 = POSTER
const CATWALK_W: float = 0.75
const LADDER_W: float = 0.42
const RUNG_M: float = 0.3

static var _index: Dictionary
static var _mat: ShaderMaterial


## spec: kind ("roof" or "pole"), face (a face name from billboard_index.json, else picked by seed),
## back (pole only: the back panel's face, else picked), height_m (pole: the panel's foot, 8 to 12),
## foot_m (roof: the panel's foot above the deck, 2.5 to 4), seed, days (the Seaborne countdown, default 212). Returns a Node3D named "billboard" with meta
## kind, faces, panel_top_m.
static func build(spec: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1)) ^ 0xB111
	var kind: String = spec.get("kind", "roof")
	PANEL = SPECTACULAR if kind == "spectacular" else POSTER
	var root := Node3D.new()
	root.name = "billboard"
	var body := StaticBody3D.new()
	body.name = "StaticBody3D"
	root.add_child(body)
	var m := MassMesh.new()
	var faces: Array = []   # [face name, origin of the panel's bottom centre, outward normal]
	var top: float
	if kind == "pole":
		var foot: float = float(spec.get("height_m", rng.randf_range(8.0, 12.0)))
		_pole(m, body, root, foot)
		for s: float in [1.0, -1.0]:
			var o := Vector3(0, foot, s * 0.45)
			_panel(m, body, o, s)
			_catwalk(m, body, o, s)
			faces.append([_pick(spec.get("face" if s > 0.0 else "back", ""), rng), o, s])
		top = foot + PANEL.y
	else:
		var foot: float = float(spec.get("foot_m", rng.randf_range(2.5, 4.0)))   # roof: high enough to clear the cornice from the street
		var o := Vector3(0, foot, 0)
		_trestle(m, body, foot)
		_panel(m, body, o, 1.0)
		_catwalk(m, body, o, 1.0)
		faces.append([_pick(spec.get("face", ""), rng), o, 1.0])
		top = foot + PANEL.y
	var frame := MeshInstance3D.new()
	frame.name = "frame"
	frame.mesh = m.commit(HouseMass._material())
	root.add_child(frame)
	var fm := MeshInstance3D.new()
	fm.name = "faces"
	fm.material_override = material()
	root.add_child(fm)
	root.set_meta("kind", kind)
	root.set_meta("faces", faces.map(func(f: Array) -> String: return f[0]))
	root.set_meta("face_frames", faces)
	root.set_meta("panel_top_m", top)
	root.set_meta("panel", PANEL)
	set_days(root, int(spec.get("days", 212)))
	return root


## Redraws the faces, the Seaborne's with days left on its panel (0 to 999).
static func set_days(root: Node3D, days: int) -> void:
	PANEL = root.get_meta("panel", POSTER)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx: Dictionary = index()
	for f: Array in root.get_meta("face_frames"):
		var o: Vector3 = f[1]
		var s: float = f[2]
		var px: Array = _face(String(f[0])).px
		var lift: float = 0.07 * s
		_quad(st, o + Vector3(0, 0, lift), s, Rect2(-PANEL.x * 0.5, 0.0, PANEL.x, PANEL.y), px, Color(1, 0, 0))
		if String(f[0]) == "seaborne":
			# the white panel on the face, in face px (y down), as metres on the panel
			var cp: Array = idx.countdown_panel
			var k: float = PANEL.x / float(idx.face_px[0])
			var r := Rect2(-PANEL.x * 0.5 + float(cp[0]) * k, PANEL.y - (float(cp[1]) + float(cp[3])) * k,
				float(cp[2]) * k, float(cp[3]) * k)
			var text: String = "%d" % clampi(days, 0, 999)
			var dw: float = r.size.y * float(idx.digits.size[0]) / float(idx.digits.size[1])
			var x0: float = r.get_center().x - dw * text.length() * 0.5
			for i in text.length():
				var d: int = int(text[i])
				var dpx: Array = [float(idx.digits.origin[0]) + d * float(idx.digits.size[0]), float(idx.digits.origin[1]),
					float(idx.digits.size[0]), float(idx.digits.size[1])]
				var cx: float = x0 + dw * i
				if s < 0.0:   # the back face is seen from -z: its left is +x
					cx = -(x0 + dw * (i + 1))
				_quad(st, o + Vector3(0, 0, lift + 0.004 * s), s, Rect2(cx, r.position.y, dw, r.size.y), dpx, Color(1, 0, 0))
		# the lamps' lenses, glowing at night (COLOR.g)
		for lx: float in _lamps():
			var c: Vector3 = o + Vector3(lx, -0.02, s * 1.18)
			var lens: Array = [float(idx.digits.origin[0]) + 488.0, float(idx.digits.origin[1]) + 8.0, 8.0, 8.0]   # plain white past the 9
			_flat(st, c, s, Vector2(0.24, 0.12), lens)
	root.set_meta("days", days)
	(root.get_node("faces") as MeshInstance3D).mesh = st.commit()


static func index() -> Dictionary:
	if _index.is_empty():
		_index = JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
	return _index


static func face_names() -> Array:
	return (index().faces as Array).map(func(f: Dictionary) -> String: return f.name)


static func _face(name: String) -> Dictionary:
	for f: Dictionary in index().faces:
		if f.name == name:
			return f
	return index().faces[0]


static func _pick(name: String, rng: RandomNumberGenerator) -> String:
	if name != "":
		return name
	var names: Array = face_names()
	return names[rng.randi_range(0, names.size() - 1)]


## The panel: a sheet-metal box with a painted trim edge; its face (the vinyl) is drawn by set_days.
static func _panel(m: MassMesh, body: StaticBody3D, o: Vector3, s: float) -> void:
	var hx: float = PANEL.x * 0.5
	var z0: float = o.z
	var z1: float = o.z + 0.06 * s
	m.box(Vector3(-hx - 0.1, o.y - 0.1, minf(z0, z1)), Vector3(hx + 0.1, o.y + PANEL.y + 0.1, maxf(z0, z1)), CELL.flashing, [], 0.85)
	# the trim moulding round the face, standing a little proud of it
	var t0: float = o.z + 0.06 * s
	var t1: float = o.z + 0.1 * s
	var lo := minf(t0, t1)
	var hi := maxf(t0, t1)
	m.box(Vector3(-hx - 0.1, o.y - 0.1, lo), Vector3(hx + 0.1, o.y, hi), CELL.trim)
	m.box(Vector3(-hx - 0.1, o.y + PANEL.y, lo), Vector3(hx + 0.1, o.y + PANEL.y + 0.1, hi), CELL.trim)
	m.box(Vector3(-hx - 0.1, o.y, lo), Vector3(-hx, o.y + PANEL.y, hi), CELL.trim)
	m.box(Vector3(hx, o.y, lo), Vector3(hx + 0.1, o.y + PANEL.y, hi), CELL.trim)
	_collide(body, Vector3(PANEL.x + 0.2, PANEL.y + 0.2, 0.1), Vector3(0, o.y + PANEL.y * 0.5, o.z + 0.05 * s))
	# the back: channel girts across it and stiffeners up it, so the panel reads as a built thing
	# from behind and from the roofs around it (a pole's two panels share one frame between them)
	if PANEL == SPECTACULAR or absf(o.z) < 0.01:
		var b0: float = o.z
		var b1: float = o.z - 0.14 * s
		var gl := minf(b0, b1)
		var gh := maxf(b0, b1)
		for k in 4:
			var gy: float = o.y + 0.25 + (PANEL.y - 0.5) * k / 3.0
			m.box(Vector3(-hx, gy - 0.07, gl), Vector3(hx, gy + 0.07, gh), CELL.iron, [], 0.85)
		var sxn: int = int(PANEL.x / 1.5)
		for k in sxn + 1:
			var sx: float = -hx + 0.1 + (PANEL.x - 0.2) * k / sxn
			m.box(Vector3(sx - 0.04, o.y, minf(b0, o.z - 0.08 * s)), Vector3(sx + 0.04, o.y + PANEL.y, maxf(b0, o.z - 0.08 * s)), CELL.iron, [], 0.8)


## Catwalk: steel grating along the panel's foot, a guard rail on posts, the lamps' arms off its edge.
static func _catwalk(m: MassMesh, body: StaticBody3D, o: Vector3, s: float) -> void:
	var hx: float = PANEL.x * 0.5 + 0.2
	var y: float = o.y - 0.2
	var za: float = o.z + 0.1 * s
	var zb: float = o.z + (0.1 + CATWALK_W) * s
	m.box(Vector3(-hx, y - 0.05, minf(za, zb)), Vector3(hx, y, maxf(za, zb)), CELL.iron, [], 0.8)
	_collide(body, Vector3(hx * 2.0, 0.05, CATWALK_W), Vector3(0, y - 0.025, (za + zb) * 0.5))
	var rz: float = zb - 0.04 * s
	var x: float = -hx + 0.03
	while x <= hx:
		m.pipe(Vector3(x, y, rz), Vector3(x, y + 1.0, rz), 0.02, CELL.iron, false)
		x += 1.2
	m.pipe(Vector3(-hx, y + 1.0, rz), Vector3(hx, y + 1.0, rz), 0.025, CELL.iron, true)
	m.pipe(Vector3(-hx, y + 0.5, rz), Vector3(hx, y + 0.5, rz), 0.018, CELL.iron, true)
	_collide(body, Vector3(hx * 2.0, 1.05, 0.08), Vector3(0, y + 0.52, rz))
	# gooseneck lamps: an arm out and up from the rail, a hood over a lens shining back at the face
	for lx: float in _lamps():
		var a := Vector3(lx, y + 1.0, rz)
		var tip := Vector3(lx, o.y - 0.02, o.z + 1.18 * s)
		m.tube([a, Vector3(lx, y + 1.3, rz + 0.1 * s), tip + Vector3(0, 0.12, 0)], [0.022, 0.022, 0.022], CELL.iron)
		m.box(Vector3(lx - 0.16, tip.y + 0.01, minf(tip.z - 0.1, tip.z + 0.1)), Vector3(lx + 0.16, tip.y + 0.16, maxf(tip.z - 0.1, tip.z + 0.1)), CELL.sheet_metal, [], 0.9)


## Rooftop trestle: three I-beam uprights behind the panel, each braced back to a sleeper on the deck.
static func _trestle(m: MassMesh, body: StaticBody3D, foot: float) -> void:
	var top: float = foot + PANEL.y
	var n: int = 3 if PANEL.x < 10.0 else 5
	for i in n:
		var x: float = lerpf(-PANEL.x * 0.43, PANEL.x * 0.43, float(i) / (n - 1))
		_ibeam(m, Vector3(x, 0, -0.18), top)
		var reach: float = 1.0 + top * 0.45   # the brace's foot, back on the deck
		m.tube([Vector3(x, top - 0.6, -0.26), Vector3(x, 0.05, -reach)], [0.05, 0.05], CELL.iron, true)
		m.box(Vector3(x - 0.15, 0, -reach - 0.2), Vector3(x + 0.15, 0.12, 0.1), CELL.iron, ["-y"], 0.8)   # sleeper
		_collide(body, Vector3(0.2, top, 0.2), Vector3(x, top * 0.5, -0.18))
	# stringers tying the uprights, behind the panel, and X-bracing in the bays below the panel
	for y: float in [0.6, foot * 0.5 + 0.3, foot + 1.0, top - 0.4]:
		m.box(Vector3(-PANEL.x * 0.45, y - 0.05, -0.32), Vector3(PANEL.x * 0.45, y + 0.05, -0.26), CELL.iron, [], 0.9)
	for i in n - 1:
		var xa: float = lerpf(-PANEL.x * 0.43, PANEL.x * 0.43, float(i) / (n - 1))
		var xb: float = lerpf(-PANEL.x * 0.43, PANEL.x * 0.43, float(i + 1) / (n - 1))
		LandmarkKit.member(m, Vector3(xa, 0.65, -0.36), Vector3(xb, foot + 0.95, -0.36), 0.05, CELL.iron)
		LandmarkKit.member(m, Vector3(xb, 0.65, -0.36), Vector3(xa, foot + 0.95, -0.36), 0.05, CELL.iron)
	# the sign company's plate on the middle upright, and its lamp contactor box with conduit up
	m.tint = Color(0.3, 0.42, 0.34)
	m.box(Vector3(-0.3, 1.1, 0.0), Vector3(0.3, 1.5, 0.03), CELL.sheet_metal, [], 0.95)
	m.tint = Color(0.6, 0.6, 0.58)
	m.box(Vector3(PANEL.x * 0.43 - 0.22, 0.8, -0.5), Vector3(PANEL.x * 0.43 + 0.22, 1.4, -0.3), CELL.sheet_metal, [], 0.9)
	m.tint = Color.WHITE
	m.pipe(Vector3(PANEL.x * 0.43, 1.4, -0.4), Vector3(PANEL.x * 0.43, foot - 0.2, -0.4), 0.02, CELL.conduit, true)


## An I-beam standing at base, flanges across x, up to top.
static func _ibeam(m: MassMesh, base: Vector3, top: float) -> void:
	var f: float = 0.08
	m.box(Vector3(base.x - f, 0, base.z + 0.06), Vector3(base.x + f, top, base.z + 0.08), CELL.iron)
	m.box(Vector3(base.x - f, 0, base.z - 0.08), Vector3(base.x + f, top, base.z - 0.06), CELL.iron)
	m.box(Vector3(base.x - 0.01, 0, base.z - 0.06), Vector3(base.x + 0.01, top, base.z + 0.06), CELL.iron, ["-z", "+z"], 0.8)


## The monopole: a steel column on a footing, a head frame under the panels, a ladder up the pole.
static func _pole(m: MassMesh, body: StaticBody3D, root: Node3D, foot: float) -> void:
	m.box(Vector3(-0.7, 0, -0.7), Vector3(0.7, 0.3, 0.7), CELL.coping, ["-y"])          # footing
	m.box(Vector3(-0.55, 0.3, -0.55), Vector3(0.55, 0.36, 0.55), CELL.iron, [], 0.85)   # base plate
	for bx: float in [-0.45, 0.45]:
		for bz: float in [-0.45, 0.45]:
			m.pipe(Vector3(bx, 0.36, bz), Vector3(bx, 0.46, bz), 0.035, CELL.iron, true)   # anchor bolts
	m.tube([Vector3(0, 0.36, 0), Vector3(0, 1.2, 0), Vector3(0, foot - 0.25, 0)], [0.46, 0.42, 0.36], CELL.iron, false, 1.0, 12)
	m.ring_cap(Vector3(0, 0.36, 0), Vector3.UP, 0.0, 0.46, CELL.iron, 0.7)
	for cy: float in [foot * 0.5, foot - 0.6]:   # the sections' bolted flanges
		PipeKit.collar(m, Vector3(0, cy - 0.06, 0), Vector3(0, cy + 0.06, 0), 0.4, 0.47, CELL.iron, 0.85)
	m.tint = Color(0.6, 0.6, 0.58)
	m.box(Vector3(-0.2, 1.3, -0.62), Vector3(0.2, 1.9, -0.4), CELL.sheet_metal, [], 0.9)   # the meter and contactor box
	m.tint = Color.WHITE
	m.pipe(Vector3(0, 1.9, -0.47), Vector3(0, foot - 0.3, -0.47), 0.025, CELL.conduit, true)
	m.box(Vector3(-PANEL.x * 0.5, foot - 0.3, -0.45), Vector3(PANEL.x * 0.5, foot - 0.15, 0.45), CELL.iron)   # head beam
	for x: float in [-2.4, 2.4]:   # kickers from the column to the beam's ends
		m.tube([Vector3(0, foot - 2.2, 0), Vector3(x, foot - 0.3, 0)], [0.05, 0.05], CELL.iron, true)
	_collide(body, Vector3(0.8, foot, 0.8), Vector3(0, foot * 0.5, 0))
	# a caged ladder on the column's side, from head height up to the catwalk
	var lz: float = 0.62
	var y0: float = 2.6   # out of reach from the ground, as on the real thing: a jump or a box to start
	for sx: float in [-LADDER_W * 0.5, LADDER_W * 0.5]:
		m.box(Vector3(sx - 0.01, y0, lz - 0.03), Vector3(sx + 0.01, foot - 0.2, lz + 0.03), CELL.iron)
	var y: float = y0 + 0.15
	while y < foot - 0.3:
		m.pipe(Vector3(-LADDER_W * 0.5, y, lz), Vector3(LADDER_W * 0.5, y, lz), 0.012, CELL.iron, false)
		m.pipe(Vector3(0, y, 0.38), Vector3(0, y, lz - 0.02), 0.01, CELL.iron, false)   # standoff to the column
		y += RUNG_M
	var area := VolumeArea.new()
	area.kind = &"ladder"
	area.name = "billboard_ladder"
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(LADDER_W, foot - y0 + 0.6, 0.7)
	cs.shape = sh
	area.add_child(cs)
	area.position = Vector3(0, (y0 + foot) * 0.5, lz + 0.25)
	root.add_child(area)


## A face quad over rect (panel x, y up from o) with atlas px [x, y, w, h], read the right way round
## from the side it faces (s = 1: +z, s = -1: -z).
static func _quad(st: SurfaceTool, o: Vector3, s: float, r: Rect2, px: Array, c: Color) -> void:
	var a: Vector2 = Vector2(float(px[0]), float(px[1])) / _atlas_size()
	var b: Vector2 = Vector2(float(px[0]) + float(px[2]), float(px[1]) + float(px[3])) / _atlas_size()
	var p := func(x: float, y: float) -> Vector3: return o + Vector3(x, y, 0)
	var u := func(x: float) -> float: return lerpf(a.x, b.x, (x - r.position.x) / r.size.x if s > 0.0 else (r.end.x - x) / r.size.x)
	var v := func(y: float) -> float: return lerpf(a.y, b.y, (r.end.y - y) / r.size.y)
	var corners: Array = [[r.position.x, r.position.y], [r.position.x, r.end.y], [r.end.x, r.end.y], [r.end.x, r.position.y]]
	if s < 0.0:
		corners.reverse()
	var n := Vector3(0, 0, s)
	for k: int in [0, 1, 2, 0, 2, 3]:
		var cx: float = corners[k][0]
		var cy: float = corners[k][1]
		st.set_color(c)
		st.set_normal(n)
		st.set_uv(Vector2(u.call(cx), v.call(cy)))
		st.add_vertex(p.call(cx, cy))


## A lamp lens: a small flat quad facing up under its hood.
static func _flat(st: SurfaceTool, c: Vector3, s: float, size: Vector2, px: Array) -> void:
	var uv: Vector2 = (Vector2(float(px[0]), float(px[1])) + Vector2(float(px[2]), float(px[3])) * 0.5) / _atlas_size()
	var hx: float = size.x * 0.5
	var hz: float = size.y * 0.5
	var q: Array = [c + Vector3(-hx, 0, -hz), c + Vector3(-hx, 0, hz), c + Vector3(hx, 0, hz), c + Vector3(hx, 0, -hz)]
	for k: int in [0, 1, 2, 0, 2, 3]:   # (the face shader draws both sides)
		st.set_color(Color(0, 1, 0))
		st.set_normal(Vector3.DOWN)
		st.set_uv(uv)
		st.add_vertex(q[k])


## Lamp positions along the panel: one per 2 m.
static func _lamps() -> Array:
	var n: int = maxi(int(PANEL.x / 2.0) - 1, 3)
	var out: Array = []
	for i in n:
		out.append(lerpf(-PANEL.x * 0.33, PANEL.x * 0.33, float(i) / (n - 1)))
	return out


static func _atlas_size() -> Vector2:
	return Vector2(512, 640)


static func _collide(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	HouseMass._box(body, size, pos)


static func material() -> ShaderMaterial:
	if _mat:
		return _mat
	_mat = ShaderMaterial.new()
	_mat.shader = load(SHADER)
	_mat.set_shader_parameter("atlas", load(ATLAS_PATH))
	return _mat
