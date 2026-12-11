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
	var widths: Array[float] = []
	var run: float = 0.0
	while widths.size() < N:   # runs of about 16 fronts, as a block face
		for w in RowhousePicker.split_run(112.0, rng_seed + widths.size()):
			if widths.size() < N:
				widths.append(w)
	return RowhousePicker.pick_row(recipes, [], rng_seed, wt.default_floor_ranges[DISTRICT], widths)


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
		var sfx: String = HouseAssembler.WIDTH_SUFFIX[s["width"]]
		var paths: Array = ["res://scenes/buildings/bld_mercer_rowhouse_%s_%s%s.tscn" % [g, gm, sfx],
				"res://scenes/buildings/bld_mercer_rowhouse_%s_upper%s.tscn" % [s["type"], sfx],
				"res://scenes/buildings/bld_mercer_rowhouse_%s_cornice%s.tscn" % [s.get("cornice_type", s["type"]), sfx]]
		if s["roof"] > 0:
			paths.append("res://scenes/buildings/bld_mercer_rowhouse_roof_%d%s.tscn" % [s["roof"], sfx])
		for path in paths:
			assert_true(ResourceLoader.exists(path), path)
		assert_true(s.has("body") and s.has("stone"), "wall and stone always written out")


func test_split_run_fills_the_lot_with_mixed_widths() -> void:
	var t: RowhouseVariety = load(RowhousePicker.TUNING_PATH)
	var seen: Dictionary = {}
	for run in [21.0, 49.0, 112.0, 77.5]:
		var ws: Array[float] = RowhousePicker.split_run(run, int(run))
		var sum: float = 0.0
		for w in ws:
			sum += w
			var k: float = RowhousePicker._module_width(t, w)
			seen[k] = true
			assert_almost_eq(w / k, 1.0, t.max_stretch + 0.02, "a front is its kit width, stretched a little")
			assert_gte(w, t.min_front_m - 0.001, "every front is wide enough for an interior")
		assert_almost_eq(sum, run, 0.001, "the fronts fill the run exactly")
	assert_eq(seen.size(), 3, "7, 8.5 and 10 m fronts all appear")


func test_split_run_never_goes_under_the_interior_width() -> void:
	var t: RowhouseVariety = load(RowhousePicker.TUNING_PATH)
	for run in [6.0, 9.0, 13.9, 14.0, 15.3, 22.0, 30.1, 64.0, 140.0]:
		for sd in 8:
			var ws: Array[float] = RowhousePicker.split_run(run, sd * 31 + int(run))
			var sum: float = 0.0
			for w in ws:
				sum += w
				if run >= t.min_front_m:
					assert_gte(w, t.min_front_m - 0.001, "%.1f m run: no front under %.1f m" % [run, t.min_front_m])
			assert_almost_eq(sum, run, 0.001, "the fronts fill the run exactly")


func test_heights_vary_inside_their_ranges() -> void:
	var t: RowhouseVariety = load(RowhousePicker.TUNING_PATH)
	var row: Array[Dictionary] = _row(21)
	var heights: Dictionary = {}
	var mansards: int = 0
	var roofs: int = 0
	for s in row:
		assert_between(float(s["upper_h"]), t.upper_h_range.x - 0.001, t.upper_h_range.y + 0.001)
		assert_between(float(s["cornice_scale"]), t.cornice_scale_range.x - 0.001, t.cornice_scale_range.y + 0.001)
		heights[snappedf(3.5 + float(s["upper_h"]) * (s["floors"] - 1) + float(s.get("attic_h", 0.0)), 0.1)] = true
		mansards += 1 if s.get("cornice_type") == "m" else 0
		roofs += 1 if s["roof"] > 0 else 0
		if s["type"] == "e":
			assert_true(s["roof"] in [0, 3], "no brick chimney on a frame house")
	assert_gt(heights.size(), 20, "eave heights spread out, not two or three levels")
	assert_gt(mansards, N / 20, "some mansards")
	assert_gt(roofs, N / 2, "most roofs carry something")
