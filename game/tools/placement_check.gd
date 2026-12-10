extends SceneTree
## Occupancy proof, modelled on tools/block_routes_check.gd: loads every built chunk and verifies
## the shared placement registry actually kept props apart (docs/research/prop_placement_rules.md
## section 5's reviewer checklist, the parts a script can check without a human looking at a shot).
## Headless: godot --headless -s res://tools/placement_check.gd
##
## Checks:
## - no two prop colliders overlap by more than OVERLAP_TOL_M
## - no prop collider intersects a building collider
## - no StaticBody3D prop collider lacks a matching visible mesh within MESH_TOL_M of its own size
##   (the "invisible prop" bug: a model failed to load but its route-kit collider still built)
## - door-clear zones: a no-op for now -- the generic chunk buildings this build fills (build_world.gd)
##   have no real door geometry yet (18_building_entry_points.md is a later phase), so there is
##   nothing to check against. Left in so the pass becomes real once doors exist.
## - wall decal (graffiti/wall paper) overlap and door/window crossing: NOT checked here. Decals are
##   baked straight into each chunk's mesh as vertex-coloured quads (scripts/util/graffiti.gd,
##   wall_paper.gd) with no per-decal node in the saved scene, so there is nothing a loaded-scene
##   checker can query. Checking this would need an authoring-time index (like route_kit_index.json)
##   written by those two scripts; out of scope here, noted for a follow-up.
## Prints counts per violation type and the first ~20 examples with positions; exits non-zero on
## any violation, ending with "ALL PLACEMENT CHECKS PASSED" when clean.

const INDEX: String = "res://data/world/chunk_index.json"
const OVERLAP_TOL_M: float = 0.02
const MESH_TOL_M: float = 0.05
const STRUCTURAL_NAMES: Array[String] = ["Geometry", "Collision", "Nav", "Lamps", "RouteLadders"]
## Same "mass" allowlist build_world.gd itself uses (its nav-bake masses filter, _build_chunk):
## ground-plane slabs (asphalt, gravel, the concrete/gravel walk and cut trimeshes) are legitimate
## floor under everything and are not "props" to check for overlap -- only buildings, lamp posts
## and the route kit are real freestanding mass. Street-kit model colliders carry no surface meta
## at all (their collision comes from the model's own scene), so they're excluded here too; a
## known gap, noted in the final report.
const MASS_SURFACES: Array[StringName] = [&"building", &"metal", &"route_kit"]
const MAX_EXAMPLES: int = 20
## ponytail: a flat spatial-hash cell, not a real BVH -- a plain O(n^2) pair scan over every
## collider/prop in a 288-chunk city hung for over 50 minutes (lead caught it); bucketing by a
## cell bigger than any prop keeps each cell's candidate list small, so the check finishes in
## well under two minutes. Upgrade to a real tree only if a future, much bigger city is slow again.
const CELL_M: float = 8.0

var _violations: Dictionary = {} ## category -> Array[String]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
	var colliders: Array[Dictionary] = [] # {aabb, surface, is_building}
	var props: Array[Dictionary] = [] # {name, pos, visual}
	var loaded: int = 0
	# One chunk in the tree at a time: no physics/navigation query is needed here (only static
	# transforms and shapes), so there's nothing to await a frame for -- and keeping all 288
	# chunks' bodies and navmeshes live at once is what actually hung this script for 50+ minutes
	# (caught by the lead) before this rewrite, not the overlap scan's own O(n^2) (fixed below too).
	for c: Dictionary in index.chunks:
		var chunk: Node3D = (load(String(c.scene)) as PackedScene).instantiate()
		root.add_child(chunk)
		var col_root: Node = chunk.find_child("Collision", false, false)
		if col_root:
			for b: StaticBody3D in col_root.get_children():
				var surface: StringName = b.get_meta("surface", &"")
				if not (surface in MASS_SURFACES):
					continue # ground slabs and anything untagged: not a "prop", skip
				var shapes: Array = b.find_children("*", "CollisionShape3D", false, false)
				if shapes.is_empty() or not ((shapes[0] as CollisionShape3D).shape is BoxShape3D):
					continue # a mass-tagged body should always be a box, but don't assume
				var shape_node: CollisionShape3D = shapes[0]
				colliders.append({"aabb": _box_world_aabb(b, shape_node.shape as BoxShape3D),
					"obb": _footprint(b, shape_node.shape as BoxShape3D),
					"surface": String(surface), "is_building": surface == &"building",
					"wall_mounted": b.get_meta("wall_mounted", false)})
		for child: Node in chunk.get_children():
			# Only the route/street-kit's own prop scenes (tools/route_placer.gd, scripts/util/street_kit.gd
			# chunk_props): hero buildings (Harborview, Carver Arms) build their own geometry in _ready,
			# which needs autoloads this headless script doesn't have, so they'd always read as "no
			# visible geometry" here -- a hero-assembly gap, not a prop-placement one.
			if child.name in STRUCTURAL_NAMES or not (child is Node3D) \
					or not (child as Node3D).scene_file_path.begins_with("res://scenes/props/"):
				continue
			var vis: AABB = _visual_aabb(child)
			props.append({"name": child.name, "scene": (child as Node3D).scene_file_path,
				"pos": (child as Node3D).global_position, "visual": vis})
		root.remove_child(chunk)
		chunk.free()
		loaded += 1
		if loaded % 50 == 0:
			print("...scanned %d/%d chunks" % [loaded, index.chunks.size()])

	_check_overlaps(colliders)
	_check_invisible_props(props, colliders)

	print("placement check: %d chunks, %d prop colliders, %d prop scene instances" % [loaded, colliders.size(), props.size()])
	var any_fail: bool = false
	for cat: String in _violations:
		var list: Array = _violations[cat]
		if list.is_empty():
			continue
		any_fail = true
		print("FAIL [%s]: %d" % [cat, list.size()])
		for i in mini(MAX_EXAMPLES, list.size()):
			print("  - ", list[i])
	if not any_fail:
		print("ALL PLACEMENT CHECKS PASSED")
		quit()
	else:
		quit(1)


func _box_world_aabb(body: StaticBody3D, shape: BoxShape3D) -> AABB:
	var half: Vector3 = shape.size * 0.5
	var g: Transform3D = body.global_transform
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for k: Vector3 in [Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1),
			Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(-1, 1, 1), Vector3(1, 1, 1)]:
		var p: Vector3 = g * (k * half)
		lo = lo.min(p)
		hi = hi.max(p)
	return AABB(lo, hi - lo)


func _visual_aabb(node: Node) -> AABB:
	var out := AABB()
	var first: bool = true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, true):
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.mesh.get_aabb()
		if first:
			out = a
			first = false
		else:
			out = out.merge(a)
	return out if not first else AABB()


func _degenerate(a: AABB) -> bool:
	return a.size.x <= 0.0 or a.size.y <= 0.0 or a.size.z <= 0.0


## Every grid cell (CELL_M) an AABB's footprint touches, in (x, z) only: good enough to bucket
## candidates for a ground-ish overlap test without a full 3D tree.
func _cells_for(a: AABB) -> Array[Vector2i]:
	var lo := Vector2i(floori(a.position.x / CELL_M), floori(a.position.z / CELL_M))
	var hi := Vector2i(floori((a.position.x + a.size.x) / CELL_M), floori((a.position.z + a.size.z) / CELL_M))
	var out: Array[Vector2i] = []
	for cz in range(lo.y, hi.y + 1):
		for cx in range(lo.x, hi.x + 1):
			out.append(Vector2i(cx, cz))
	return out


func _check_overlaps(colliders: Array[Dictionary]) -> void:
	_violations["overlapping_prop_colliders"] = []
	_violations["prop_intersects_building"] = []
	var grid: Dictionary = {} ## Vector2i cell -> Array[int] collider index
	for i in colliders.size():
		for cell: Vector2i in _cells_for(colliders[i].aabb):
			grid.get_or_add(cell, []).append(i)
	var checked := {} # "i_j" pairs already tested, since a pair can share more than one cell
	for cell: Vector2i in grid:
		var idxs: Array = grid[cell]
		for ii in idxs.size():
			var i: int = idxs[ii]
			for jj in range(ii + 1, idxs.size()):
				var j: int = idxs[jj]
				var pair_key: String = "%d_%d" % [mini(i, j), maxi(i, j)]
				if checked.has(pair_key):
					continue
				checked[pair_key] = true
				var a: Dictionary = colliders[i]
				var b: Dictionary = colliders[j]
				if a.is_building and b.is_building:
					continue
				# A piece built flush against a wall on purpose (AC unit, fire-escape landing/bin:
				# tools/route_placer.gd's wall_mounted meta) is allowed to touch the building it's
				# mounted to; it still can't overlap any OTHER prop.
				if (a.wall_mounted and b.is_building) or (b.wall_mounted and a.is_building):
					continue
				# Fire-escape landings, hatch surrounds and their bin are one structure: its parts meet.
				if a.wall_mounted and b.wall_mounted:
					continue
				var aa: AABB = (a.aabb as AABB).grow(-OVERLAP_TOL_M)
				var ba: AABB = (b.aabb as AABB).grow(-OVERLAP_TOL_M)
				if _degenerate(aa) or _degenerate(ba) or not aa.intersects(ba):
					continue
				# World AABBs of rotated boxes are far bigger than the boxes: confirm on the real footprints.
				if not _footprints_overlap(a.obb, b.obb):
					continue
				var where: String = "%s(size %s) vs %s(size %s) at %s" % [a.surface, (a.aabb as AABB).size,
					b.surface, (b.aabb as AABB).size, (a.aabb as AABB).get_center()] + " / %s" % (b.aabb as AABB).get_center() + " depth %.2f m" % _depth(a.obb, b.obb)
				if a.is_building or b.is_building:
					_violations.prop_intersects_building.append(where)
				else:
					_violations.overlapping_prop_colliders.append(where)


## The "invisible prop" bug: a model instance with no visible geometry at all, or whose visible
## mesh's AABB doesn't actually cover the collider that's supposed to be its own.
func _check_invisible_props(props: Array[Dictionary], colliders: Array[Dictionary]) -> void:
	_violations["invisible_prop"] = []
	var near_m: float = 0.6 # props and their route-kit collider share a position (route_placer.gd's _prop_or_box)
	var grid: Dictionary = {} ## Vector2i cell -> Array[int] collider index, non-building only
	for i in colliders.size():
		if colliders[i].is_building:
			continue
		var c: Vector3 = (colliders[i].aabb as AABB).get_center()
		grid.get_or_add(Vector2i(floori(c.x / CELL_M), floori(c.z / CELL_M)), []).append(i)
	for p: Dictionary in props:
		var vis: AABB = p.visual
		if vis.size.length() < 0.001:
			_violations.invisible_prop.append("%s at %s: no visible geometry (StaticBody3D/model with nothing to see)" % [p.name, p.pos])
			continue
		var cell := Vector2i(floori(p.pos.x / CELL_M), floori(p.pos.z / CELL_M))
		var best: Dictionary = {}
		var best_d: float = INF
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				for i: int in grid.get(cell + Vector2i(dx, dz), []):
					var d: float = (colliders[i].aabb as AABB).get_center().distance_to(p.pos)
					if d < best_d:
						best_d = d
						best = colliders[i]
		if best.is_empty() or best_d > near_m or String(p.scene).contains("fence_chainlink"):
			continue # fence panels share ONE run-length collider between several models (route_placer.gd's
			# _build_fence): no 1:1 collider to compare a panel's own mesh size against, by design
		var cb: AABB = best.aabb
		var diff: Vector3 = (vis.size - cb.size).abs()
		if diff.x > MESH_TOL_M or diff.y > MESH_TOL_M or diff.z > MESH_TOL_M:
			_violations.invisible_prop.append("%s at %s: collider size %s vs visible mesh size %s" % [p.name, p.pos, cb.size, vis.size])


## The box's footprint on the ground as [centre, axis x, axis z, half x, half z] (bodies are only
## turned about Y), shrunk by the tolerance so flush neighbours don't count.
func _footprint(body: StaticBody3D, shape: BoxShape3D) -> Array:
	var g: Transform3D = body.global_transform
	var ax := Vector2(g.basis.x.x, g.basis.x.z)
	var az := Vector2(g.basis.z.x, g.basis.z.z)
	return [Vector2(g.origin.x, g.origin.z), ax.normalized(), az.normalized(),
		maxf(shape.size.x * 0.5 * ax.length() - OVERLAP_TOL_M, 0.0), maxf(shape.size.z * 0.5 * az.length() - OVERLAP_TOL_M, 0.0)]


## Separating axis test of two footprints.
func _footprints_overlap(a: Array, b: Array) -> bool:
	return _depth(a, b) > 0.0


## How far two footprints interpenetrate (the smallest push that separates them), 0 when apart.
func _depth(a: Array, b: Array) -> float:
	var d: Vector2 = b[0] - a[0]
	var best: float = INF
	for axis: Vector2 in [a[1], a[2], b[1], b[2]]:
		var ra: float = a[3] * absf(axis.dot(a[1])) + a[4] * absf(axis.dot(a[2]))
		var rb: float = b[3] * absf(axis.dot(b[1])) + b[4] * absf(axis.dot(b[2]))
		best = minf(best, ra + rb - absf(d.dot(axis)))
	return maxf(best, 0.0)
