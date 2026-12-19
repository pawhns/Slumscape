extends GutTest
## DiningSet: a kitchen's table and chairs keep out of doorways and the run, leave a walk line
## between the doorways, and give up in a kitchen too small for them.

const SPEC: Dictionary = {
	"table": {"scene": "", "size": Vector3(0.914, 0.762, 0.762)},
	"chair": {"scene": "", "size": Vector3(0.436, 0.873, 0.479), "back": 0.263, "tuck": 0.1},
	"min_chairs": 1, "max_chairs": 4}


func _rect_of(pl: Dictionary) -> Rect2:
	var s: Vector3 = SPEC[pl.piece]["size"]
	var f: Vector2 = pl.front
	var half := Vector2(s.x, s.z) * 0.5 if absf(f.y) > 0.5 else Vector2(s.z, s.x) * 0.5
	return Rect2(Vector2(pl.u, pl.d) - half, half * 2.0)


func test_three_metre_kitchen_with_a_run_gets_a_table_and_chairs_clear_of_it() -> void:
	var r := Rect2(0, 0, 3.4, 3.2)
	var run := Rect2(0.05, 0.05, 3.0, 0.65)   # counters along the d = 0 wall
	var aisle := DiningSet.ahead(run, Vector2(0, 1), 0.85)
	var door := Rect2(2.6, 2.7, 1.0, 1.0)     # a doorway on the far wall, its clearance
	var taken: Array[Rect2] = [door, run]
	var solid: Array[Rect2] = [run]
	var doors: Array[Vector2] = [Vector2(3.1, 3.1), Vector2(0.15, 1.2)]
	var out: Array = DiningSet.place(r, 0.1, SPEC, taken, solid, doors, 7, [aisle])
	assert_gt(out.size(), 1, "a table and at least one chair")
	assert_eq(out[0].piece, "table")
	var t_rect: Rect2 = _rect_of(out[0])
	assert_false(t_rect.intersects(aisle.grow(-0.001)), "the table keeps out of the floor in front of the run")
	assert_false(t_rect.intersects(door.grow(-0.001)), "and out of the doorway")
	assert_true(r.grow(-0.1).encloses(t_rect))
	for pl: Dictionary in out.slice(1):
		assert_eq(pl.piece, "chair")
		var to_table: Vector2 = Vector2(out[0].u, out[0].d) - Vector2(pl.u, pl.d)
		assert_gt((pl.front as Vector2).dot(to_table.normalized()), 0.9, "each chair faces the table")
		assert_false(_rect_of(pl).grow(-0.03).intersects(run), "no chair in the counters")
	var blocks: Array[Rect2] = [run]
	for pl: Dictionary in out:
		blocks.append(_rect_of(pl))
	assert_true(DiningSet.connected(r, 0.05, blocks, doors), "a walk line between the doorways stays open")


func test_same_seed_same_layout_and_seeds_differ() -> void:
	var r := Rect2(0, 0, 3.6, 3.6)
	var taken: Array[Rect2] = []
	var solid: Array[Rect2] = []
	var doors: Array[Vector2] = []
	var a: Array = DiningSet.place(r, 0.1, SPEC, taken.duplicate(), solid, doors, 1)
	var b: Array = DiningSet.place(r, 0.1, SPEC, taken.duplicate(), solid, doors, 1)
	var c: Array = DiningSet.place(r, 0.1, SPEC, taken.duplicate(), solid, doors, 2)
	assert_eq(str(a), str(b))
	assert_ne(str(a), str(c), "chairs pulled out and turned by the flat's own seed")
	assert_eq(a.size(), 5, "a free-standing table in an empty kitchen seats four")


func test_split_plan_front_kitchen_is_too_shallow() -> void:
	var r := Rect2(0, 0, 2.9, 1.5)
	var run := Rect2(0.05, 0.05, 2.2, 0.65)
	var taken: Array[Rect2] = [run]
	var solid: Array[Rect2] = [run]
	var doors: Array[Vector2] = []
	assert_eq(DiningSet.place(r, 0.1, SPEC, taken, solid, doors, 3, [DiningSet.ahead(run, Vector2(0, 1), 0.85)]).size(), 0)


func test_walk_line_blocked_by_a_wall_to_wall_block() -> void:
	var r := Rect2(0, 0, 3.0, 3.0)
	var doors: Array[Vector2] = [Vector2(1.5, 0.2), Vector2(1.5, 2.8)]
	var open_blocks: Array[Rect2] = [Rect2(0.05, 1.2, 1.5, 0.6)]
	var shut_blocks: Array[Rect2] = [Rect2(0.05, 1.2, 2.9, 0.6)]
	assert_true(DiningSet.connected(r, 0.05, open_blocks, doors))
	assert_false(DiningSet.connected(r, 0.05, shut_blocks, doors))


func test_household_colours_differ_floor_to_floor_and_armchair_from_sofa() -> void:
	# taken modulo a short list, the bare string hash gave every floor of a building the same pick
	var t := HouseInteriorTuning.new()
	var same_floor: int = 0
	var arm_match: int = 0
	var dinettes: Dictionary = {}
	var n: int = 0
	for b: int in 12:
		var prev: Color = Color(-1, 0, 0)
		for fl: int in 4:
			var u := StringName("b_%d.0_9.5_a_f%d" % [b, fl])
			var c: Color = WalkupKit.household_fabric(u, t, Color.RED)
			same_floor += 1 if c == prev else 0
			arm_match += 1 if c == WalkupKit.household_fabric(u, t, Color.RED, "armchair") else 0
			dinettes[WalkupKit.household_dinette(u, t).to_html()] = true
			prev = c
			n += 1
	assert_lt(same_floor, 18, "about one floor in seven repeats the one below, not all of them")
	assert_lt(arm_match, 20, "the armchair matches the sofa only sometimes")
	assert_eq(dinettes.size(), t.dinette_colors.size(), "every dinette colour turns up")
