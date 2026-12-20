extends GutTest
## BedsideFit stands a bedroom's nightstands beside the bed's head, backs on the headboard's wall, a
## hand's gap from the bed, facing the bed's way; one or a pair, never in a doorway's clearance, never
## cutting the walk line, and none beside a bed that is not against a wall.

const BEDROOM: String = "res://data/interiors/room_templates/bedroom.tres"
const INSET: float = 0.1


func _spec() -> Dictionary:
	var tpl: RoomTemplate = load(BEDROOM)
	for fp: Dictionary in tpl.furniture:
		if fp.has("bedside"):
			return fp["bedside"]
	return {}


## A 3.6 x 4.0 m bedroom, the bed's head on the far wall (d = 4), centred across, facing -d.
func _room() -> Rect2:
	return Rect2(0, 0, 3.6, 4.0)


func _bed(u: float = 1.8) -> Dictionary:
	return {"rect": Rect2(u - 0.74, 4.0 - INSET - 1.97, 1.48, 1.97), "front": Vector2(0, -1)}


func test_template_lists_two_types_that_exist() -> void:
	var v: Array = _spec()["variants"]
	assert_eq(v.size(), 2)
	for e: Dictionary in v:
		assert_true(ResourceLoader.exists(String(e.scene)), String(e.scene))


func test_a_pair_flanks_the_bed_on_its_head_wall() -> void:
	var out: Array = BedsideFit.place(_room(), INSET, _bed(), _spec(), 0, true, [] as Array[Rect2], [] as Array[Rect2], [] as Array[Vector2])
	assert_eq(out.size(), 2)
	var b: Rect2 = _bed().rect
	for p: Dictionary in out:
		var r: Rect2 = p.rect
		assert_almost_eq(r.end.y, 4.0 - INSET, 0.001, "back on the head wall")
		assert_eq(p.front, Vector2(0, -1), "faces the bed's way")
		assert_false(r.intersects(b), "clear of the bed")
		var gap: float = (b.position.x - r.end.x) if r.get_center().x < b.get_center().x else (r.position.x - b.end.x)
		assert_almost_eq(gap, float(_spec()["gap"]), 0.001, "a hand's gap from the bed")


func test_one_when_the_household_keeps_one() -> void:
	var out: Array = BedsideFit.place(_room(), INSET, _bed(), _spec(), 1, false, [] as Array[Rect2], [] as Array[Rect2], [] as Array[Vector2])
	assert_eq(out.size(), 1)
	assert_eq(String(out[0].scene).get_file(), "furn_nightstand_b.tscn")


func test_a_bed_in_the_corner_gets_one_on_its_open_side() -> void:
	var bed: Dictionary = _bed(INSET + 0.74 + 0.1)   # 0.1 m from the side wall: no room there
	var out: Array = BedsideFit.place(_room(), INSET, bed, _spec(), 0, true, [] as Array[Rect2], [] as Array[Rect2], [] as Array[Vector2])
	assert_eq(out.size(), 1)
	assert_eq(int(out[0].side), 1)


func test_keeps_out_of_a_doorway_clearance() -> void:
	var door: Array[Rect2] = [Rect2(2.6, 3.0, 1.0, 1.0)]   # a doorway in the far right corner
	var out: Array = BedsideFit.place(_room(), INSET, _bed(), _spec(), 0, true, door, [] as Array[Rect2], [] as Array[Vector2])
	assert_eq(out.size(), 1)
	assert_eq(int(out[0].side), -1)


func test_none_beside_a_bed_standing_in_the_room() -> void:
	var bed: Dictionary = {"rect": Rect2(1.06, 1.0, 1.48, 1.97), "front": Vector2(0, -1)}
	var out: Array = BedsideFit.place(_room(), INSET, bed, _spec(), 0, true, [] as Array[Rect2], [] as Array[Rect2], [] as Array[Vector2])
	assert_eq(out.size(), 0)


func test_keeps_the_walk_line() -> void:
	# a narrow room: doorways at both ends of the right-hand strip, the bed against the left wall's head
	var r := Rect2(0, 0, 2.6, 4.0)
	var bed: Dictionary = {"rect": Rect2(INSET, 4.0 - INSET - 1.97, 1.48, 1.97), "front": Vector2(0, -1)}
	var solid: Array[Rect2] = [bed.rect]
	var doors: Array[Vector2] = [Vector2(2.2, 0.0), Vector2(2.2, 4.0)]
	var out: Array = BedsideFit.place(r, INSET, bed, _spec(), 0, true, [] as Array[Rect2], solid, doors)
	assert_eq(out.size(), 0, "the only free side is the way between the doorways")
