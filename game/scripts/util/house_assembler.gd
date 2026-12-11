class_name HouseAssembler
extends RefCounted
## Builds one rowhouse front from the Phase 3B facade kit (bld_mercer_rowhouse_*, rowhouse_kit.py):
## stacks its modules, applies the lot's wall recipe and paint, and merges everything into one mesh
## with one surface per material slot (at most six draw calls a house, against 17 to 21 for loose
## modules; 11_technical_architecture.md budgets the frame at 1,500), with LODs generated on the
## merged mesh and all collision in one StaticBody3D.
##
## Mirroring is done in the geometry, never with a negative scale: the triangles are flipped and the
## tangents rebuilt, so normal-mapped brick stays lit from the right side, and the collision is
## mirrored point by point, since physics doesn't take negative scales.

const KIT_DIR: String = "res://scenes/buildings/"
const TEX_DIR: String = "res://assets/textures/"
## Normal and shade maps (tools/texture_bake/author_normals.py) for each wall texture, by name prefix.
const NORMALS: Dictionary = {"brick_": "brick", "cast_stone": "stone", "sandstone_dark": "ashlar",
	"concrete_block": "block", "block_painted": "block"}
const LOD_NORMAL_MERGE_DEG: float = 25.0
const KIT_UPPER_H: float = 3.2   ## the height rowhouse_kit.py draws an upper floor at
const WIDTH_SUFFIX: Dictionary = {7.0: "", 8.5: "_w85", 10.0: "_w100"}
const BODY_TILE_M: float = 4.0   ## the kit's box projection for walls: 256 px per 4 m
const TUNING_PATH: String = "res://data/tuning/world_build.tres"


## spec keys: kit (String), type (String, a to e), floors (int, 2+), areaway (bool), mirrored (bool),
## ground_h, upper_h (float, m); optional ground_type and cornice_type (an altered ground floor or a
## replaced cornice from another type); and restyles per material slot: a texture name (String) or a
## paint (Color) under the slot's name, and a paint under "<slot>_tint". RowhousePicker writes these.
## Geometry and size: width (5.5, 7.0 or 8.5: which module set), stretch (x scale, so a run of fronts
## fills its lot exactly), upper_h (each upper floor's height; the kit is drawn at 3.2 m and scaled),
## attic_h (a plain band of wall between the top floor and the cornice), cornice_scale (taller or
## squatter cornice), roof (1 to 3: chimneys, bulkhead or vents behind the front; 0 for none).
static func build(spec: Dictionary) -> Node3D:
	var kit: String = spec.get("kit", "bld_mercer_rowhouse")
	var v: String = spec["type"]
	var floors: int = spec["floors"]
	var stretch: float = float(spec.get("stretch", 1.0))
	var sx: float = (-1.0 if spec.get("mirrored", false) else 1.0) * stretch
	var sfx: String = WIDTH_SUFFIX.get(snappedf(float(spec.get("width", 7.0)), 0.5), "")
	var upper_h: float = float(spec.get("upper_h", KIT_UPPER_H))
	var attic_h: float = float(spec.get("attic_h", 0.0))
	var gv: String = spec.get("ground_type", v)
	# [type, module, height it takes, vertical scale]
	var parts: Array = [[gv, "ground_areaway" if spec.get("areaway", false) else "ground", float(spec.get("ground_h", 3.5)), 1.0]]
	for i in floors - 1:
		parts.append([v, "upper", upper_h, upper_h / KIT_UPPER_H])
	if attic_h > 0.01:
		parts.append(["", "attic", attic_h, 1.0])
	parts.append([spec.get("cornice_type", v), "cornice", 0.0, float(spec.get("cornice_scale", 1.0))])

	var slots: Dictionary = {}   # slot name -> {mat, verts, normals, uvs, colors, index}
	var order: Array[String] = []
	var house := Node3D.new()
	house.name = "%s_%s" % [kit, v]
	var body := StaticBody3D.new()
	body.name = "StaticBody3D"
	var y: float = 0.0
	var w: float = float(spec.get("width", 7.0))
	for f in parts.size():
		var at := Transform3D(Basis.from_scale(Vector3(sx, parts[f][3], 1)), Vector3(0, y, 0))
		if parts[f][1] == "attic":
			_attic(w, parts[f][2], at, slots, order, body)
			y += parts[f][2]
			continue
		var module: Node3D = (load("%s%s_%s_%s%s.tscn" % [KIT_DIR, kit, parts[f][0], parts[f][1], sfx]) as PackedScene).instantiate()
		_gather(module, module, at, sx < 0.0, float(f), parts[f][1] == "cornice", slots, order)
		_collide(module, at, body)
		module.free()
		y += parts[f][2]
	var roof: int = int(spec.get("roof", 0))
	if roof > 0 and spec.get("cornice_type", v) != "m":   # a mansard has its own attic and roof
		var top_y: float = y - parts[-1][2]
		var r: Node3D = (load("%s%s_roof_%d%s.tscn" % [KIT_DIR, kit, roof, sfx]) as PackedScene).instantiate()
		var at := Transform3D(Basis.from_scale(Vector3(sx, 1, 1)), Vector3(0, top_y, 0))
		_gather(r, r, at, sx < 0.0, float(parts.size()), false, slots, order)
		_collide(r, at, body)
		r.free()

	var im := ImporterMesh.new()
	for slot in order:
		var s: Dictionary = slots[slot]
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = s.verts
		arrays[Mesh.ARRAY_NORMAL] = s.normals
		arrays[Mesh.ARRAY_TEX_UV] = s.uvs
		arrays[Mesh.ARRAY_COLOR] = s.colors
		arrays[Mesh.ARRAY_INDEX] = s.index
		var st := SurfaceTool.new()
		st.create_from_arrays(arrays)
		st.generate_tangents()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, _restyled(s.mat, slot, spec), slot)
	im.generate_lods(LOD_NORMAL_MERGE_DEG, 60.0, [])
	var mi := MeshInstance3D.new()
	mi.name = "facade"
	mi.mesh = im.get_mesh()
	house.add_child(mi)
	house.add_child(body)
	return house


## Walks a module's nodes, appending every mesh surface to its slot, transformed into house space.
static func _gather(n: Node, root: Node3D, at: Transform3D, flip: bool, floor_i: float, is_cornice: bool,
		slots: Dictionary, order: Array[String]) -> void:
	if n is MeshInstance3D:
		var mi: MeshInstance3D = n
		var xf: Transform3D = at * _to_root(mi, root)
		var nb: Basis = xf.basis.inverse().transposed()
		for i in mi.mesh.get_surface_count():
			var mat: Material = mi.get_surface_override_material(i)
			if mat == null:
				mat = mi.mesh.surface_get_material(i)
			var slot: String = mat.resource_name if mat and mat.resource_name != "" else "s%d" % i
			if not slots.has(slot):
				slots[slot] = {"mat": mat, "verts": PackedVector3Array(), "normals": PackedVector3Array(),
					"uvs": PackedVector2Array(), "colors": PackedColorArray(), "index": PackedInt32Array()}
				order.append(slot)
			if is_cornice and slot == "cornice":
				slots[slot].mat = mat   # the cornice module's own finish (painted metal or wood trim) wins
			var s: Dictionary = slots[slot]
			var a: Array = mi.mesh.surface_get_arrays(i)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var base: int = s.verts.size()
			for k in vs.size():
				s.verts.append(xf * vs[k])
				s.normals.append((nb * ns[k]).normalized())
			s.uvs.append_array(a[Mesh.ARRAY_TEX_UV])
			var cs: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			for k in vs.size():
				var c: Color = cs[k] if k < cs.size() else Color(0, 0, 0, 1)
				c.b = floor_i * 0.1   # which floor: the window shader lights stacked modules differently
				s.colors.append(c)
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for k in range(0, idx.size(), 3):
				# a mirror turns every triangle inside out: swap two corners to keep it facing out
				s.index.append(base + idx[k])
				s.index.append(base + (idx[k + 2] if flip else idx[k + 1]))
				s.index.append(base + (idx[k + 1] if flip else idx[k + 2]))
	for c in n.get_children():
		_gather(c, root, at, flip, floor_i, is_cornice, slots, order)


static func _to_root(n: Node3D, root: Node3D) -> Transform3D:
	var xf: Transform3D = Transform3D.IDENTITY
	var p: Node = n
	while p != root and p is Node3D:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


## Copies a module's colliders into the house body. Mirroring and scaling go into the shapes
## themselves (hull points moved, box sizes changed), never into a node scale, which physics rejects.
static func _collide(module: Node3D, at: Transform3D, body: StaticBody3D) -> void:
	var k: Vector3 = at.basis.get_scale().abs()
	for sb in module.find_children("*", "StaticBody3D", true, false):
		for c in (sb as Node).get_children():
			if not c is CollisionShape3D:
				continue
			var cs: CollisionShape3D = c
			var xf: Transform3D = _to_root(cs, module)
			var out := CollisionShape3D.new()
			if cs.shape is ConvexPolygonShape3D:
				var hull := ConvexPolygonShape3D.new()
				var pts := PackedVector3Array()
				for p in (cs.shape as ConvexPolygonShape3D).points:
					pts.append(at.basis * (xf.basis * p))
				hull.points = pts
				out.shape = hull
				out.position = at * xf.origin
			elif cs.shape is BoxShape3D:
				# boxes are axis-aligned in the kit: a mirror only moves them, a scale resizes them
				var box := BoxShape3D.new()
				box.size = (cs.shape as BoxShape3D).size * k
				out.shape = box
				out.position = at * xf.origin
			else:
				out.shape = cs.shape
				out.position = at * xf.origin
			body.add_child(out)


## A plain band of the front's wall between the top floor and the cornice (a taller parapet line).
static func _attic(w: float, h: float, at: Transform3D, slots: Dictionary, order: Array[String], body: StaticBody3D) -> void:
	if not slots.has("body"):
		return
	var s: Dictionary = slots["body"]
	var base: int = s.verts.size()
	var hx: float = w * 0.5
	var flip: bool = at.basis.determinant() < 0.0
	for p in [Vector3(-hx, 0, 0), Vector3(hx, 0, 0), Vector3(hx, h, 0), Vector3(-hx, h, 0)]:
		s.verts.append(at * p)
		s.normals.append(Vector3(0, 0, 1))
		s.uvs.append(Vector2(p.x / BODY_TILE_M, 1.0 - p.y / BODY_TILE_M))
		s.colors.append(Color(0, 0, 0, 1))
	var tri: Array = [0, 2, 1, 0, 3, 2] if not flip else [0, 1, 2, 0, 2, 3]
	for i in tri:
		s.index.append(base + i)
	var out := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w * at.basis.get_scale().abs().x, h, 0.3)
	out.shape = box
	out.position = at.origin + Vector3(0, h * 0.5, -0.15)
	body.add_child(out)


## The slot's material with the lot's texture and paint.
static func _restyled(mat: Material, slot: String, spec: Dictionary) -> Material:
	if mat is ShaderMaterial and ResourceLoader.exists(TUNING_PATH):
		# lit windows follow the same tuning as the whitebox walls
		var t: Resource = load(TUNING_PATH)
		mat = mat.duplicate()
		(mat as ShaderMaterial).set_shader_parameter("lit_by_hour", t.get("lit_by_hour"))
		(mat as ShaderMaterial).set_shader_parameter("lit_window_share", t.get("lit_window_share"))
	if mat == null or not (spec.has(slot) or spec.has(slot + "_tint")):
		return mat
	var d: Material = mat.duplicate()
	var want: Variant = spec.get(slot)
	var tint: Variant = want if want is Color else spec.get(slot + "_tint")
	if d is ShaderMaterial:
		if tint is Color:
			(d as ShaderMaterial).set_shader_parameter("tint", tint)
	elif d is StandardMaterial3D:
		var m: StandardMaterial3D = d
		if tint is Color:
			m.albedo_color = tint
		if want is String and want != "":
			m.albedo_texture = load(TEX_DIR + "%s.png" % want)
			var nm: String = normal_for(want)
			m.normal_enabled = nm != ""
			m.detail_enabled = nm != ""
			if nm != "":
				m.normal_texture = load(TEX_DIR + "normals/%s_normal.png" % nm)
				m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
				m.detail_albedo = load(TEX_DIR + "normals/%s_shade.png" % nm)
	return d


static func normal_for(tex: String) -> String:
	for k: String in NORMALS:
		if tex.begins_with(k):
			return NORMALS[k]
	return ""
