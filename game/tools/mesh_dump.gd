extends SceneTree
## Dumps built houses' meshes (facade surfaces, body, door, hatch lid) as triangle soups for
## tools/modelling/mesh_audit.py:
##   godot --headless -s res://tools/mesh_dump.gd -- --out=<file.json> [--lod=<n>]
## Untyped on purpose: SceneTree scripts compile before autoloads exist.

var _out: String = "/tmp/house_meshes.json"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	var specs: Array = [
		{"type": "a", "floors": 3, "width": 7.0, "dress_seed": 1, "district": "MERCER FLATS", "fire_escape": true, "roof_hatch": Rect2(1.0, -6.0, 0.8, 0.9)},
		{"type": "b", "floors": 4, "width": 8.5, "dress_seed": 2, "district": "MERCER FLATS", "side_left": "party"},
		{"type": "c", "floors": 2, "width": 10.0, "dress_seed": 3, "district": "MERCER FLATS"},
		{"type": "d", "floors": 3, "width": 7.0, "dress_seed": 4, "district": "MERCER FLATS", "areaway": true, "fire_escape": true},
		{"type": "e", "floors": 4, "width": 8.5, "dress_seed": 5, "district": "MERCER FLATS", "areaway": true, "cornice_type": "m"},
	]
	var out: Dictionary = {}
	for k in specs.size():
		var h: Node3D = HouseAssembler.build(specs[k])
		root.add_child(h)
		for mi in h.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = mi.mesh
			var xf: Transform3D = h.global_transform.affine_inverse() * mi.global_transform
			for s in mesh.get_surface_count():
				var arr: Array = mesh.surface_get_arrays(s)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				var idx = arr[Mesh.ARRAY_INDEX]
				var order: Array = []
				if idx == null or (idx as PackedInt32Array).is_empty():
					order = range(vs.size())
				else:
					order = Array(idx)
				var tris: Array = []
				var nrm: Array = []
				var cells: Array = []
				var u2 = arr[Mesh.ARRAY_TEX_UV2]
				for i in order:
					var p: Vector3 = xf * vs[i]
					tris.append_array([p.x, p.y, p.z])
					var n: Vector3 = (xf.basis * ns[i]).normalized() if ns.size() > 0 else Vector3.ZERO
					nrm.append_array([n.x, n.y, n.z])
					cells.append(roundi((u2 as PackedVector2Array)[i].x) if u2 != null and (u2 as PackedVector2Array).size() > 0 else -1)
				var name: String = "house%d_%s/%s/%d" % [k, specs[k].type, mi.name, s]
				if mesh is ArrayMesh:
					name = "house%d_%s/%s/%s" % [k, specs[k].type, mi.name, (mesh as ArrayMesh).surface_get_name(s)]
				out[name] = {"tris": tris, "normals": nrm, "cells": cells}
		h.free()
	var f := FileAccess.open(_out, FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("dumped ", out.size(), " surfaces to ", _out)
	quit()
