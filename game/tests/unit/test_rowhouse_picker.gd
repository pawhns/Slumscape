extends GutTest
## RowhousePicker keeps a street from reading as one house copied (2026-12-11, developer: "make sure
## there is variety in the houses so ... the whole city doesn't look the same").

const DISTRICT: String = "MERCER FLATS"
const N: int = 400


func _row(rng_seed: int) -> Array[Dictionary]:
	var wt: WorldBuildTuning = load("res://data/tuning/world_build.tres")
	var list: Array = wt.district_wall_recipes[DISTRICT]
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var recipes: Array = []
	for i in N:
		var total: float = 0.0
		for r: Dictionary in list:
			total += float(r.get("w", 1))
		var t: float = rng.randf() * total
		var pick: Dictionary = list[-1]
		for r: Dictionary in list:
			t -= float(r.get("w", 1))
			if t < 0.0:
				pick = r
				break
		recipes.append(pick)
	return RowhousePicker.pick_row(recipes, [], rng_seed, wt.default_floor_ranges[DISTRICT])


func test_same_seed_same_row() -> void:
	var a: Array[Dictionary] = _row(3)
	var b: Array[Dictionary] = _row(3)
	for i in 20:
		assert_eq(RowhousePicker.silhouette_key(a[i]), RowhousePicker.silhouette_key(b[i]))
		assert_eq(a[i]["door"], b[i]["door"])


func test_no_silhouette_repeats_next_door() -> void:
	var row: Array[Dictionary] = _row(11)
	var repeats: int = 0
	var ground_repeats: int = 0
	for i in range(1, row.size()):
		if RowhousePicker.silhouette_key(row[i]) == RowhousePicker.silhouette_key(row[i - 1]):
			repeats += 1
		if row[i].get("ground_type", row[i]["type"]) == row[i - 1].get("ground_type", row[i - 1]["type"]):
			ground_repeats += 1
	assert_eq(repeats, 0, "no two neighbours share a silhouette")
	assert_lt(float(ground_repeats) / N, 0.15, "neighbours rarely share a street-level floor")


func test_many_different_houses_and_every_type_used() -> void:
	var row: Array[Dictionary] = _row(5)
	var keys: Dictionary = {}
	var types: Dictionary = {}
	for s in row:
		keys[RowhousePicker.silhouette_key(s) + "|" + str(s.get("body"))] = true
		types[s["type"]] = true
	assert_gt(keys.size(), 60, "a district has many distinct fronts, not a handful")
	assert_eq(types.size(), 5, "all five kit types appear")


func test_floors_step_one_up_or_down_inside_the_district_range() -> void:
	var row: Array[Dictionary] = _row(9)
	for i in range(1, row.size()):
		assert_eq(absi(int(row[i]["floors"]) - int(row[i - 1]["floors"])), 1)
		assert_between(int(row[i]["floors"]), 2, 3)


func test_paint_never_matches_the_neighbour() -> void:
	var row: Array[Dictionary] = _row(13)
	for i in range(1, row.size()):
		assert_ne(row[i]["door"], row[i - 1]["door"])
		assert_ne(row[i]["window"], row[i - 1]["window"])


func test_every_pick_names_modules_that_exist_and_both_finishes() -> void:
	var row: Array[Dictionary] = _row(17)
	for s in row:
		var g: String = s.get("ground_type", s["type"])
		var gm: String = "ground_areaway" if s["areaway"] else "ground"
		for path in ["res://scenes/buildings/bld_mercer_rowhouse_%s_%s.tscn" % [g, gm],
				"res://scenes/buildings/bld_mercer_rowhouse_%s_upper.tscn" % s["type"],
				"res://scenes/buildings/bld_mercer_rowhouse_%s_cornice.tscn" % s.get("cornice_type", s["type"])]:
			assert_true(ResourceLoader.exists(path), path)
		assert_true(s.has("body") and s.has("stone"), "wall and stone always written out")
