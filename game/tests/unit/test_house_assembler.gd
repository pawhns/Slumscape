extends GutTest
## HouseAssembler merges a facade-kit house into one mesh per material, with LODs, and mirrors it
## in the geometry rather than with a negative scale (quality pass on the facade kit, 2026-12-11).

const SPEC: Dictionary = {"kit": "bld_mercer_rowhouse", "type": "a", "floors": 3, "areaway": true}


func _build(mirrored: bool) -> Node3D:
	var spec: Dictionary = SPEC.duplicate()
	spec["mirrored"] = mirrored
	spec["mass_seed"] = 7   # same body both ways, so the pipe colliders match
	var h: Node3D = HouseAssembler.build(spec)
	add_child_autofree(h)
	return h


func _mesh(h: Node3D) -> ArrayMesh:
	return (h.get_node("facade") as MeshInstance3D).mesh as ArrayMesh


func test_one_surface_per_material_slot() -> void:
	var m: ArrayMesh = _mesh(_build(false))
	assert_between(m.get_surface_count(), 4, 7, "a house is at most seven draw calls (glass is its own)")


func test_merged_mesh_has_lods() -> void:
	var m: ArrayMesh = _mesh(_build(false))
	var lods: int = 0
	for i in m.get_surface_count():
		var d: Dictionary = RenderingServer.mesh_get_surface(m.get_rid(), i)
		lods = maxi(lods, (d.get("lods", []) as Array).size())
	assert_gt(lods, 0, "LODs generated on the merged mesh")


## Share of triangles whose winding agrees with their stored normal.
func _facing(m: ArrayMesh) -> float:
	var agree: int = 0
	var total: int = 0
	for i in m.get_surface_count():
		var a: Array = m.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for k in range(0, idx.size(), 3):
			var g: Vector3 = (v[idx[k + 1]] - v[idx[k]]).cross(v[idx[k + 2]] - v[idx[k]])
			if g.length() < 1e-8:
				continue
			total += 1
			if g.dot(n[idx[k]] + n[idx[k + 1]] + n[idx[k + 2]]) > 0.0:
				agree += 1
	return float(agree) / float(maxi(total, 1))


func test_mirror_keeps_triangles_facing_out() -> void:
	var plain: float = _facing(_mesh(_build(false)))
	var flipped: float = _facing(_mesh(_build(true)))
	# Godot winds front faces clockwise, so a consistent mesh scores near 0 (or 1 the other way round)
	assert_gt(maxf(plain, 1.0 - plain), 0.95, "the kit's triangles are wound consistently")
	assert_almost_eq(flipped, plain, 0.01, "mirroring flips the winding with the geometry")


func test_mirrored_collision_has_no_negative_scale() -> void:
	var plain: Array = _build(false).find_children("*", "CollisionShape3D", true, false)
	var flipped: Array = _build(true).find_children("*", "CollisionShape3D", true, false)
	assert_eq(flipped.size(), plain.size())
	for c in flipped:
		assert_gt((c as CollisionShape3D).transform.basis.determinant(), 0.0)


func test_areaway_stair_steps_down_in_risers_of_20_cm() -> void:
	var tops: Array[float] = []
	for c in _build(false).find_children("*", "CollisionShape3D", true, false):
		var cs: CollisionShape3D = c
		if cs.shape is BoxShape3D and cs.position.y < 0.05:
			tops.append(snappedf(cs.position.y + (cs.shape as BoxShape3D).size.y * 0.5, 0.01))
	for i in 11:
		assert_has(tops, snappedf(-0.2 * i, 0.01), "a walkable top at %.1f m (landing, treads, pit floor)" % (-0.2 * i))


func _height(h: Node3D) -> float:
	return (h.get_node("facade") as MeshInstance3D).mesh.get_aabb().size.y


func test_upper_floor_height_and_attic_change_the_house_height() -> void:
	var low: Dictionary = {"type": "a", "floors": 3, "upper_h": 3.0}
	var high: Dictionary = {"type": "a", "floors": 3, "upper_h": 3.4, "attic_h": 0.5}
	var a: Node3D = HouseAssembler.build(low)
	var b: Node3D = HouseAssembler.build(high)
	add_child_autofree(a)
	add_child_autofree(b)
	assert_almost_eq(_height(b) - _height(a), 2 * 0.4 + 0.5, 0.02)


func test_standard_and_wide_fronts_and_stretch() -> void:
	for w in [7.0, 8.5, 10.0]:
		var h: Node3D = HouseAssembler.build({"type": "d", "floors": 2, "width": w, "stretch": 1.05})
		add_child_autofree(h)
		var size: Vector3 = (h.get_node("facade") as MeshInstance3D).mesh.get_aabb().size
		assert_almost_eq(size.x, w * 1.05, 0.05, "%.1f m front, stretched 5%%" % w)
