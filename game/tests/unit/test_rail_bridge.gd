extends GutTest
## A street bridge over the Rail Cut (tools/rail_bridge.gd): the whole street crosses, sidewalks and
## all, the cut's own lip is closed right up to it, and it keeps its budget.

const RailBridge = preload("res://tools/rail_bridge.gd")
const RailCut = preload("res://tools/rail_cut.gd")
const CurbMesher = preload("res://tools/curb_mesher.gd")


func _cut() -> RailCut:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/street_field.json"))
	var field: Image = Image.load_from_file(ProjectSettings.globalize_path("res://data/world/street_field.png"))
	return RailCut.new(meta, CurbMesher.new(meta, field), func(_x: float, _z: float) -> bool: return true,
		(load("res://data/tuning/world_build.tres") as WorldBuildTuning).rail_bridges_at)


func test_the_whole_street_crosses_the_cut() -> void:
	var cut: RailCut = _cut()
	assert_eq(cut.bridges.size(), (load("res://data/tuning/world_build.tres") as WorldBuildTuning).rail_bridges_at.size(), "every listed point finds its street")
	for br: RailBridge in cut.bridges:
		for i in 15:
			for off: float in [-br.walk + 0.1, 0.0, br.walk - 0.1]:
				var p: Vector3 = br.xform() * br.at(off, lerpf(-br.half_w, br.half_w, i / 14.0))
				assert_gt(cut.walk_edge(Vector2(p.x, p.z)), 0.0, "deck at %.1f" % off)
			for side: float in [-1.0, 1.0]:
				var p: Vector3 = br.xform() * br.at(side * (br.walk + 0.5), 0.0)
				assert_lt(cut.walk_edge(Vector2(p.x, p.z)), 0.0, "open cut past the parapet")
		for f: Dictionary in cut.stairs:   # no stair starts under the deck
			var along: float = float(f.s) - br.s
			assert_true(along > br.reach(f.side) or along < br.reach_back(f.side) - 12.0, "stair clear of the bridge")


func test_bridge_budget() -> void:
	var br: RailBridge = _cut().bridges[0]
	var n: Node3D = br.build(0.15, 0.05, func(_s: float, _side: float) -> bool: return false)
	add_child_autofree(n)
	var tris := func(name: String) -> int: return (n.get_node(name) as MeshInstance3D).mesh.get_faces().size() / 3
	assert_lte(tris.call("bridge_lod0"), 2000)
	assert_lte(tris.call("bridge_lod1"), 600)
	assert_lte(tris.call("bridge_lod2"), 40)
	assert_eq((n.get_node("JointPlates") as Node).get_meta(&"surface"), &"metal")
