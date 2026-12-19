extends GutTest
## RadiatorFit puts a room's radiator under a window, centred, the longest length that fits under it;
## it keeps out of what is taken (doorways, fire-escape windows), and with no window free it goes
## against an outside wall.

const LIVING: String = "res://data/interiors/room_templates/living_room.tres"


func _spec() -> Dictionary:
	var tpl: RoomTemplate = load(LIVING)
	for fp: Dictionary in tpl.furniture:
		if fp.has("radiator"):
			return fp["radiator"]
	return {}


## A 4 x 4 m room at the street front (d = 0 is the front wall, the flat runs on back to d = 12).
func _room() -> Rect2:
	return Rect2(0, 0, 4, 4)


func _bounds() -> Rect2:
	return Rect2(0, 0, 4, 12)


func _window(u: float, w: float, sill: float = 0.85) -> Dictionary:
	return {"rect": Rect2(u - w * 0.5, 0.0, w, 0.6), "sill": sill}


func test_template_lists_three_lengths_longest_first() -> void:
	var v: Array = _spec()["variants"]
	assert_eq(v.size(), 4)
	for i in range(1, v.size()):
		assert_gt((v[i - 1].size as Vector3).x, (v[i].size as Vector3).x)
	for e: Dictionary in v:
		assert_true(ResourceLoader.exists(String(e.scene)), String(e.scene))


func test_centred_under_a_wide_window_with_the_long_one() -> void:
	var p: Dictionary = RadiatorFit.place(_room(), _bounds(), 0.05, _spec(), [_window(1.5, 1.1)], [] as Array[Rect2])
	assert_eq(p.fit, &"window")
	assert_string_ends_with(String(p.scene), "_s14.tscn")
	assert_almost_eq(p.u, 1.5, 0.001)
	assert_eq(p.front, Vector2(0, 1), "faces into the room")
	assert_almost_eq(p.d, 0.05 + 0.05 + 0.1, 0.001, "half the partition, the gap, half its depth")


func test_a_narrow_window_gets_a_short_one() -> void:
	var p: Dictionary = RadiatorFit.place(_room(), _bounds(), 0.05, _spec(), [_window(1.5, 0.6)], [] as Array[Rect2])
	assert_string_ends_with(String(p.scene), "_s08.tscn")


func test_a_low_sill_takes_none_under_it() -> void:
	var p: Dictionary = RadiatorFit.place(_room(), _bounds(), 0.05, _spec(), [_window(1.5, 1.1, 0.6)], [] as Array[Rect2])
	assert_ne(p.get("fit", &""), &"window", "0.66 m does not stand under a 0.6 m sill")


func test_keeps_out_of_a_doorway_clearance() -> void:
	var door := Rect2(1.0, 0.0, 1.2, 0.9)
	var taken: Array[Rect2] = [door]
	var p: Dictionary = RadiatorFit.place(_room(), _bounds(), 0.05, _spec(), [_window(1.5, 1.1)], taken)
	assert_false(p.is_empty())
	assert_false((p.rect as Rect2).intersects(door))


func test_no_window_goes_on_an_outside_wall() -> void:
	var p: Dictionary = RadiatorFit.place(_room(), _bounds(), 0.05, _spec(), [], [] as Array[Rect2])
	assert_eq(p.fit, &"outer_wall")
	assert_string_ends_with(String(p.scene), "_s08.tscn")


func test_a_window_in_another_room_is_ignored() -> void:
	var w := {"rect": Rect2(1.0, 11.4, 1.1, 0.6), "sill": 0.85}   # the back bedroom's
	var p: Dictionary = RadiatorFit.place(_room(), _bounds(), 0.05, _spec(), [w], [] as Array[Rect2])
	assert_ne(p.fit, &"window")


func test_a_plain_wall_radiator_stands_away_from_the_door() -> void:
	# no window; the doorway at the front wall's left end: the radiator goes to the far end of a wall
	var door := Rect2(0.1, 0.0, 0.9, 0.9)
	var taken: Array[Rect2] = [door]
	var p: Dictionary = RadiatorFit.place(_room(), _bounds(), 0.05, _spec(), [], taken, Callable(), [Vector2(0.55, 0.0)])
	assert_eq(p.fit, &"outer_wall")
	assert_gt(RadiatorFit._far_from(p.rect, [Vector2(0.55, 0.0)]), 2.5, "the far side of the room, not beside the door")


func test_the_smallest_one_fits_where_the_eight_does_not() -> void:
	# a 0.6 m stretch of wall is all that is free
	var r := Rect2(0, 0, 4, 4)
	var taken: Array[Rect2] = [Rect2(0, 0.3, 4, 3.7), Rect2(0, 0, 1.6, 0.3), Rect2(2.2, 0, 1.8, 0.3)]
	var p: Dictionary = RadiatorFit.place(r, _bounds(), 0.05, _spec(), [], taken)
	assert_false(p.is_empty())
	assert_string_ends_with(String(p.scene), "_s05.tscn")
