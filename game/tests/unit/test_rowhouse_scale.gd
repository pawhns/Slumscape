extends GutTest
## The facade kit against the player (03_player_and_controls.md: capsule 1.8 m, eye 1.65 m) and the
## interiors (InteriorAssembler: 3.0 m floor to floor, 2.9 m walls). The developer asked that the
## player never tower over a floor or look tiny beside it (2026-12-11); the numbers are real US
## rowhouse sizes: doors 2.03 m and up, sills 0.6 to 1.0 m above the floor, ceilings at least 2.9 m.

const PLAYER_H: float = 1.8
const TYPES: Array[String] = ["a", "b", "c", "d", "e"]
const SUFFIXES: Array[String] = ["", "_w85", "_w100"]


func _modules(part: String) -> Array:
	var db: Dictionary = HouseAssembler.anchor_db()
	var out: Array = []
	for v in TYPES:
		for sfx in SUFFIXES:
			var name: String = "bld_mercer_rowhouse_%s_%s%s" % [v, part, sfx]
			assert_true(db.has(name), "%s exports its openings" % name)
			out.append(db.get(name, {}))
	return out


func test_front_doors_clear_the_player() -> void:
	for m: Dictionary in _modules("ground"):
		for a: Dictionary in m.anchors:
			if a.kind == "door":
				var leaf: float = float(a.h) - 0.43   # transom, its bar and the frame head
				assert_between(leaf, 2.03, 2.4, "a door leaf is a real door's height")
				assert_gte(leaf - PLAYER_H, 0.2, "the player walks through with room over their head")
				assert_between(float(a.w), 0.9, 1.2, "and a real door's width")


func test_every_floor_holds_an_interior() -> void:
	for m: Dictionary in _modules("ground"):
		var zf: float = 0.0
		for a: Dictionary in m.anchors:
			if a.kind == "door":
				zf = float(a.o[1])
		assert_gte(float(m.height) - zf, 3.1, "the parlor floor has 3.1 m to the floor above (interiors use 3.0)")
	var t: RowhouseVariety = load(RowhousePicker.TUNING_PATH)
	assert_gte(t.upper_h_range.x, 3.1 - 0.001, "upper floors are never squatter than an interior")


func test_windows_sit_where_a_person_looks_out() -> void:
	for m: Dictionary in _modules("upper"):
		for a: Dictionary in m.anchors:
			var sill: float = float(a.o[1])
			assert_between(sill, 0.6, 1.0, "upper sill above the floor")
			assert_lte(sill + float(a.h), float(m.height) - 0.3, "head below the ceiling")
			assert_gt(sill + float(a.h), PLAYER_H + 0.3, "and above the player's head")
	for m: Dictionary in _modules("ground"):
		var zf: float = 0.0
		for a: Dictionary in m.anchors:
			if a.kind == "door":
				zf = float(a.o[1])
		for a: Dictionary in m.anchors:
			if a.kind == "window":
				assert_between(float(a.o[1]) - zf, 0.6, 1.0, "parlor sill above the parlor floor")


func test_assembled_ground_floor_takes_its_module_height() -> void:
	for v in TYPES:
		var h: Node3D = HouseAssembler.build({"type": v, "floors": 2})
		add_child_autofree(h)
		var want: float = float(HouseAssembler.anchor_db()["bld_mercer_rowhouse_%s_ground" % v].height)
		assert_almost_eq(float(h.get_meta("ground_h")), want, 0.001)
		assert_between(want, 3.5, 4.0)
