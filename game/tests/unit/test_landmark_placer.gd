extends GutTest
## LandmarkPlacer (tools/landmark_placer.gd): billboards go beside the named roads, face the
## street, keep their spacing, and taller fronts win (developer 2026-12-12: billboards for height).

const LandmarkPlacer = preload("res://tools/landmark_placer.gd")

const PLAN: Dictionary = {
	"roads": [{"name": "Test Avenue", "px": [100.0, 100.0], "heading_deg": 0.0, "half_px": 200.0}],
	"reach_m": 26.0, "roof_count": 3, "pole_count": 2, "spacing_m": 150.0, "pole_spacing_m": 90.0,
	"roof_setback_m": 3.0, "roof_foot_m": [2.5, 4.0], "pole_height_m": [8.0, 12.0], "pole_min_area_m2": 60.0,
}


func _ground(_x: float, _z: float) -> float:
	return 0.15


func test_roofs_face_the_road_keep_spacing_and_prefer_height() -> void:
	var p := LandmarkPlacer.new(PLAN, 1.0)   # the road runs along z = 100 from x -100 to 300
	# fronts at z = 90 facing +z (toward the road), every 40 m, heights rising with x
	for i in 8:
		p.offer_roof("L%d" % i, 0, Vector3(i * 40.0, 0, 90.0), Vector3.BACK, 7.5, 10.0 + i)
	p.offer_roof("Lback", 0, Vector3(20.0, 0, 90.0), Vector3.FORWARD, 7.5, 30.0)   # turned away: refused
	p.offer_roof("Lfar", 0, Vector3(20.0, 0, 40.0), Vector3.BACK, 7.5, 30.0)       # 60 m off: refused
	var out: Array = p.choose(_ground, ["a", "b", "c"])
	var roofs: Array = out.filter(func(e: Dictionary) -> bool: return e.spec.kind == "roof")
	assert_eq(roofs.size(), 2, "280 m of road holds two boards 150 m apart")
	assert_eq(roofs[0].site, "L7/0", "the tallest front first")
	for e: Dictionary in roofs:
		assert_almost_eq(float(e.yaw), 0.0, 0.001, "the face looks down +z, at the road")
		assert_almost_eq(float(e.pos[1]), 10.0 + float(String(e.site).substr(1, 1)), 0.001, "on the roof")
		assert_almost_eq(float(e.pos[2]), 87.0, 0.001, "set back 3 m from the front wall")
	assert_gte(absf(float(roofs[0].pos[0]) - float(roofs[1].pos[0])), 150.0)


func test_poles_stand_beside_the_road_clear_of_the_boards_and_face_the_traffic() -> void:
	var p := LandmarkPlacer.new(PLAN, 1.0)
	p.offer_roof("R", 0, Vector3(0.0, 0, 90.0), Vector3.BACK, 7.5, 12.0)
	p.offer_pole("Pnear", Vector2(30.0, 110.0), 200.0)     # 30 m from the roof board: too close
	p.offer_pole("Pgood", Vector2(160.0, 115.0), 200.0)
	p.offer_pole("Psmall", Vector2(250.0, 110.0), 20.0)    # too small a lot
	var out: Array = p.choose(_ground, ["a", "b", "c"])
	var poles: Array = out.filter(func(e: Dictionary) -> bool: return e.spec.kind == "pole")
	assert_eq(poles.size(), 1)
	assert_eq(poles[0].site, "Pgood")
	assert_almost_eq(absf(sin(float(poles[0].yaw))), 1.0, 0.001, "faces look along the road (x)")
	var h: float = float(poles[0].spec.height_m)
	assert_between(h, 8.0, 12.0)


func test_city_landmarks_builds_every_kind_from_entries() -> void:
	var cl := CityLandmarks.new()
	add_child_autofree(cl)
	var kinds: Array = ["gantry_crane", "seaborne_site", "carver_mill", "carver_trust", "st_brendans"]
	for k: String in kinds:
		var n: Node3D = cl.build_entry({"kind": k, "pos": [10.0, 0.15, 20.0], "yaw": 0.5, "spec": {},
			"pad_m": 10.0, "lot": {"length_m": 60.0, "width_m": 30.0}})
		assert_not_null(n, k)
		assert_almost_eq(n.rotation.y, 0.5, 0.001)
		assert_not_null(n.get_node_or_null("pad"), "%s gets ground where no chunk is built" % k)
		n.free()
	var b: Node3D = cl.build_entry({"kind": "billboard", "pos": [0.0, 12.0, 0.0], "yaw": 0.0,
		"spec": {"kind": "roof", "face": "seaborne", "seed": 1}})
	assert_eq((b.get_node("frame") as GeometryInstance3D).visibility_range_end, CityLandmarks.BILLBOARD_RANGE_M)
	cl.set_seaborne_days(90)
	assert_eq(int(b.get_meta("days")), 90, "the countdown follows the sim on every Seaborne face")
	b.free()
