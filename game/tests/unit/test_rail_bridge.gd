extends GutTest
## The street bridges over the Rail Cut (tools/rail_bridge.gd): each whole street crosses, sidewalks
## and all, no parapet stands across a street that shares the deck, and each keeps its budget.

const RailBridge = preload("res://tools/rail_bridge.gd")
const RailCut = preload("res://tools/rail_cut.gd")
const CurbMesher = preload("res://tools/curb_mesher.gd")
const Looks = preload("res://tools/rail_bridge_looks.gd")

var _made: RailCut
var _listed: Array[Dictionary]


func before_all() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/street_field.json"))
	var field: Image = Image.load_from_file(ProjectSettings.globalize_path("res://data/world/street_field.png"))
	_listed = (load("res://data/tuning/world_build.tres") as WorldBuildTuning).rail_bridges
	_made = RailCut.new(meta, CurbMesher.new(meta, field), func(_x: float, _z: float) -> bool: return true, _listed)


func test_the_whole_street_crosses_the_cut() -> void:
	assert_eq(_made.bridges.size(), _listed.size(), "every listed point finds its street")
	for br: RailBridge in _made.bridges:
		for i in 15:
			for off: float in [-br.walk + 0.1, 0.0, br.walk - 0.1]:
				var p: Vector3 = br.xform() * br.at(off, lerpf(-br.half_w, br.half_w, i / 14.0))
				assert_gt(_made.walk_edge(Vector2(p.x, p.z)), 0.0, "deck of %d at %.1f" % [br.number, off])


## Walks each deck's two edges: either a parapet stands there, or another street's deck carries on.
func test_every_edge_over_the_cut_is_railed() -> void:
	for br: RailBridge in _made.bridges:
		for side: float in [-1.0, 1.0]:
			var runs: Array[Vector2] = br.runs(side)
			for i in 29:
				var t: float = lerpf(-br.half_w, br.half_w, i / 28.0)
				var p: Vector3 = br.xform() * br.at(side * (br.walk + 0.45), t)
				if _made.is_deck(Vector2(p.x, p.z)):
					continue
				var railed: bool = runs.any(func(r: Vector2) -> bool: return t > r.x - 0.4 and t < r.y + 0.4)
				assert_true(railed, "bridge %d, side %d, %.1f m across" % [br.number, side, t])


func test_no_parapet_stands_in_a_street() -> void:
	for br: RailBridge in _made.bridges:
		for side: float in [-1.0, 1.0]:
			for r: Vector2 in br.runs(side):
				for i in 20:
					var p: Vector3 = br.xform() * br.at(side * (br.walk + 0.16), lerpf(r.x + 0.1, r.y - 0.1, i / 19.0))
					assert_false(br.shared(Vector2(p.x, p.z)), "bridge %d" % br.number)


func test_stairs_start_clear_of_the_decks() -> void:
	assert_gt(_made.stairs.size(), 2)
	for f: Dictionary in _made.stairs:
		for br: RailBridge in _made.bridges:
			var along: float = float(f.s) - br.s
			assert_true(along > br.reach(f.side) or along < br.reach_back(f.side) - 5.0, "stair at %.0f clear of bridge %d" % [f.s, br.number])


func test_bridge_budget_and_looks() -> void:
	var seen: Dictionary = {}
	for br: RailBridge in _made.bridges:
		assert_true(Looks.LOOKS.has(br.look), br.look)
		seen[br.number] = br.look
		var n: Node3D = br.build(0.15, 0.05, func(_s: float, _side: float) -> bool: return false)
		add_child_autofree(n)
		var tris := func(name: String) -> int: return (n.get_node(name) as MeshInstance3D).mesh.get_faces().size() / 3
		gut.p("bridge %d %s: %d / %d / %d" % [br.number, br.look, tris.call("bridge_lod0"), tris.call("bridge_lod1"), tris.call("bridge_lod2")])
		assert_lte(tris.call("bridge_lod0"), 3000)
		assert_lte(tris.call("bridge_lod1"), 1200)
		assert_lte(tris.call("bridge_lod2"), 60)
		assert_eq((n.get_node("JointPlates") as Node).get_meta(&"surface"), &"metal")
	assert_eq(seen.size(), 8, "eight bridges to learn")
