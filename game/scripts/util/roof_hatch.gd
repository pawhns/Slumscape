class_name RoofHatch
extends RefCounted
## The roof deck, with a hatch when the spec asks for one ("roof_hatch": a Rect2 in house x and z,
## position the corner with the smallest x and z). Walk-ups have a scuttle over the top stair landing
## (bible 18, rooftop entries): a hole through the deck, a curb of tar-papered timber round it and a
## sheet-metal lid. The lid is its own node, "roof_hatch_lid", pivoted on its back edge so the
## interior side can swing it open; it carries its own collider. Meta "roof_hatch" on the house is
## the rect actually cut (clamped inside the parapets).

const CELL: Dictionary = HouseMass.CELL
const CURB_H: float = 0.3
const CURB_W: float = 0.08


## Draws the deck on m and adds its colliders to body. Returns the cut rect, or an empty one.
static func build(m: MassMesh, house: Node3D, body: StaticBody3D, spec: Dictionary, hx: float, depth: float,
		top_y: float, wall: float) -> Rect2:
	var deck_y: float = top_y - 0.01   # a hair under the deck the roof clutter modules stand on
	var cut := Rect2()
	if spec.has("roof_hatch"):
		# a Callable(house, depth) -> Rect2 places it from the house as built so far (the interior's
		# stair hall, RowhouseInterior.hatch_rect)
		var v: Variant = spec["roof_hatch"]
		var want: Rect2 = (v as Callable).call(house, depth) if v is Callable else v
		var inner := Rect2(-hx + wall + CURB_W, -depth + wall + CURB_W, hx * 2.0 - (wall + CURB_W) * 2.0, depth - 0.3 - wall - CURB_W * 2.0)
		cut = want.intersection(inner)
	# deck: u along x, v along -z, so a hole (x, z) maps to v = -z
	var holes: Array = []
	if cut.has_area():
		holes.append(Rect2(cut.position.x, -cut.end.y, cut.size.x, cut.size.y))
	m.wall(Vector3(0, deck_y, 0), Vector3.RIGHT, Vector3.FORWARD, Vector3.UP, -hx, hx, 0.3, depth, CELL.roof_paper, holes)
	var slab: Rect2 = Rect2(-hx, -depth, hx * 2.0, depth - 0.3)
	if not cut.has_area():
		_box(body, Vector3(slab.position.x, top_y - 0.2, slab.position.y), Vector3(slab.end.x, top_y, slab.end.y))
		return cut
	# the slab's collider in four pieces round the hole
	_box(body, Vector3(slab.position.x, top_y - 0.2, slab.position.y), Vector3(slab.end.x, top_y, cut.position.y))
	_box(body, Vector3(slab.position.x, top_y - 0.2, cut.end.y), Vector3(slab.end.x, top_y, slab.end.y))
	_box(body, Vector3(slab.position.x, top_y - 0.2, cut.position.y), Vector3(cut.position.x, top_y, cut.end.y))
	_box(body, Vector3(cut.end.x, top_y - 0.2, cut.position.y), Vector3(slab.end.x, top_y, cut.end.y))
	# curb: four timber sides, tar-papered outside, the hole's sides lined inside down through the slab
	var lo := Vector3(cut.position.x - CURB_W, deck_y, cut.position.y - CURB_W)
	var hi := Vector3(cut.end.x + CURB_W, top_y + CURB_H, cut.end.y + CURB_W)
	m.box(lo, Vector3(hi.x, hi.y, cut.position.y), CELL.tar, ["-y"])
	m.box(Vector3(lo.x, lo.y, cut.end.y), hi, CELL.tar, ["-y"])
	m.box(Vector3(lo.x, lo.y, cut.position.y), Vector3(cut.position.x, hi.y, cut.end.y), CELL.tar, ["-y", "-z", "+z"])
	m.box(Vector3(cut.end.x, lo.y, cut.position.y), Vector3(hi.x, hi.y, cut.end.y), CELL.tar, ["-y", "-z", "+z"])
	m.rect(Vector3(0, 0, cut.position.y), Vector3.RIGHT, Vector3.UP, Vector3.BACK, cut.position.x, cut.end.x, top_y - 0.22, deck_y, CELL.trim, 0.6)
	m.rect(Vector3(0, 0, cut.end.y), Vector3.LEFT, Vector3.UP, Vector3.FORWARD, -cut.end.x, -cut.position.x, top_y - 0.22, deck_y, CELL.trim, 0.6)
	m.rect(Vector3(cut.position.x, 0, 0), Vector3.FORWARD, Vector3.UP, Vector3.RIGHT, -cut.end.y, -cut.position.y, top_y - 0.22, deck_y, CELL.trim, 0.6)
	m.rect(Vector3(cut.end.x, 0, 0), Vector3.BACK, Vector3.UP, Vector3.LEFT, cut.position.y, cut.end.y, top_y - 0.22, deck_y, CELL.trim, 0.6)
	for b: Array in [[lo, Vector3(hi.x, hi.y, cut.position.y)], [Vector3(lo.x, lo.y, cut.end.y), hi],
			[Vector3(lo.x, lo.y, cut.position.y), Vector3(cut.position.x, hi.y, cut.end.y)],
			[Vector3(cut.end.x, lo.y, cut.position.y), Vector3(hi.x, hi.y, cut.end.y)]]:
		_box(body, b[0], b[1])
	_lid(house, cut, top_y + CURB_H)
	house.set_meta("roof_hatch", cut)
	return cut


## The lid: a sheet-metal box over the curb, pivoted on its back (most negative z) edge.
static func _lid(house: Node3D, cut: Rect2, y: float) -> void:
	var pivot := AnimatableBody3D.new()
	pivot.name = "roof_hatch_lid"
	pivot.sync_to_physics = false
	pivot.position = Vector3(cut.get_center().x, y, cut.position.y - CURB_W - 0.03)
	var size := Vector3(cut.size.x + CURB_W * 2.0 + 0.06, 0.06, cut.size.y + CURB_W * 2.0 + 0.06)
	var lm := MassMesh.new()
	lm.box(Vector3(-size.x * 0.5, 0.0, 0.0), Vector3(size.x * 0.5, size.y, size.z), CELL.sheet_metal)
	lm.box(Vector3(-size.x * 0.5, -0.05, 0.0), Vector3(size.x * 0.5, 0.0, 0.02), CELL.sheet_metal, ["+y"], 0.8)
	lm.box(Vector3(-size.x * 0.5, -0.05, size.z - 0.02), Vector3(size.x * 0.5, 0.0, size.z), CELL.sheet_metal, ["+y"], 0.8)
	var mi := MeshInstance3D.new()
	mi.mesh = lm.commit(HouseMass._material())
	pivot.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = Vector3(0, size.y * 0.5, size.z * 0.5)
	pivot.add_child(cs)
	house.add_child(pivot)


static func _box(body: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = (b - a).abs()
	cs.shape = sh
	cs.position = (a + b) * 0.5
	body.add_child(cs)
