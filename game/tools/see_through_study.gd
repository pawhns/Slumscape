extends SceneTree
## Shots of a house with its interior streamed in behind the glass (HouseInteriorStreamer: the real
## InteriorAssembler floors, front wall open at the facade's windows, HouseWindows.set_see_through):
## every household on blinds, so the real Blind objects show from the street and from inside. Floor
## lamps are all on here. Orange stand-in is the 1.8 m player.
##   godot -s res://tools/see_through_study.gd -- --out=<dir>

var _out: String = "res://../docs/screens/buildings/dressing/see_through/"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	if not _out.ends_with("/"):
		_out += "/"
	_run.call_deferred()


func _mat(c: Color, both: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	if both:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)


func _shot(rig, name: String, presets: Array) -> void:
	for preset in presets:
		rig.apply(load("res://data/tuning/light_%s.tres" % preset))
		await create_timer(0.6).timeout
		var path: String = _out + "%s_%s.png" % [name, preset]
		root.get_texture().get_image().save_png(path)
		print("shot: ", path)


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	root.add_child(world)
	var rig := LightRig.new()
	world.add_child(rig)
	_box(world, Vector3(60, 0.1, 30), Vector3(0, -0.05, 0), _mat(Color(0.45, 0.45, 0.46)))
	var cat: FrontDressingCatalog = (load(FrontDresser.CATALOG_PATH) as FrontDressingCatalog).duplicate(true)
	cat.miss_chance = 0.0
	for kind in cat.household_covers:
		cat.household_covers[kind] = {HouseWindows.BLIND_KIND: 1.0}
	cat.pieces = []
	var probe: Node3D = HouseAssembler.build({"type": "a", "floors": 3})
	var plan: Dictionary = FrontDresser.plan(probe.get_meta("anchors"), {"width": 7.0,
		"top_y": float(probe.get_meta("top_y"))}, "MERCER FLATS", 11, cat)
	probe.free()
	var h: Node3D = HouseAssembler.build({"type": "a", "floors": 3, "plan": plan, "fire_escape": true,
		"roof_hatch": RowhouseInterior.hatch_rect, "side_right": "exposed"})
	world.add_child(h)
	# the real interior, brought in the way the street does it: the streamer sees the player near the windows
	var fig := Node3D.new()
	world.add_child(fig)
	fig.position = Vector3(2.2, 0.0, 3.0)
	_box(fig, Vector3(0.42, 1.8, 0.24), Vector3(0, 0.9, 0), _mat(Color(0.95, 0.45, 0.1)))
	var streamer := HouseInteriorStreamer.new()
	streamer.target = fig
	streamer.lamps_follow_clock = false
	world.add_child(streamer)
	streamer.register(h, &"study_house", BuildingRecord.new())
	streamer.update_now()
	var floors: Dictionary = {}
	for lv: Dictionary in InteriorAssembler.floor_levels(h, load(InteriorAssembler.TUNING_PATH)):
		floors[lv.floor] = lv.y
	# vary the blinds so open, shut and pulled-up all show
	var i: int = 0
	for bl: Blind in h.get_node("blinds").get_children():
		bl.set_tilt([1.0, 0.0, 0.6, 1.0][i % 4])
		bl.set_lift([0.0, 0.0, 0.0, 0.85][i % 4])
		i += 1
	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 50.0
	world.add_child(cam)
	cam.add_child((load("res://scenes/render/print_post.tscn") as PackedScene).instantiate())
	await create_timer(1.0).timeout
	cam.position = Vector3(0.5, 1.65, 9.0)
	cam.look_at(Vector3(0, 4.0, 0))
	await _shot(rig, "street", ["day", "night"])
	cam.position = Vector3(3.6, 1.65, 4.5)
	cam.look_at(Vector3(-1.0, 2.8, 0))
	await _shot(rig, "angle", ["day", "night"])
	# from inside the parlor, looking out through the blinds
	var a0: float = floors.values()[0]
	cam.position = Vector3(1.0, a0 + 1.65, -3.6)
	cam.look_at(Vector3(1.6, a0 + 1.6, 0))
	await _shot(rig, "inside", ["day", "night"])
	# top floor, looking back at the front wall: no sky through the bricks
	var a2: float = floors.values()[-1]
	cam.position = Vector3(1.8, a2 + 1.65, -6.5)
	cam.look_at(Vector3(-0.5, a2 + 1.4, 0))
	await _shot(rig, "inside_top", ["day"])
	# the stair hall and the flats (this house's door is on the left: plan u runs +x from the
	# party wall, d runs back from the front wall)
	var g: Dictionary = RowhouseInterior.geometry(h, InteriorAssembler.floor_levels(h, load(InteriorAssembler.TUNING_PATH)), load(InteriorAssembler.TUNING_PATH))
	var f = g.frame
	var fl: Array = floors.values()
	cam.fov = 70.0
	cam.position = f.p(1.0, fl[0] + 1.65, 0.6)
	cam.look_at(f.p(1.2, fl[0] + 1.9, g.ce))
	await _shot(rig, "hall_entry", ["day"])
	cam.position = f.p(1.7, fl[0] + 1.65, 0.25)
	cam.look_at(f.p(0.0, fl[0] + 1.1, 1.6))
	await _shot(rig, "hall_mailboxes", ["day", "night"])
	cam.position = f.p(0.4, fl[1] + 1.65, g.fz - 0.3)
	cam.look_at(f.p(2.2, fl[1] + 0.9, (g.fz - 1.2 + g.fz) * 0.5 - 0.3))
	await _shot(rig, "landing_door", ["day"])
	cam.position = f.p(1.6, fl[1] + 1.65, g.fz - 1.0)
	cam.look_at(f.p(0.8, fl[1] + 0.6, g.ce - 0.5))
	await _shot(rig, "stair_landing", ["day"])
	cam.position = f.p(0.5, fl[0] + 1.65 + 0.8, g.fz + 1.2)
	cam.look_at(f.p(1.6, fl[1] + 1.0, g.fz - 0.5))
	await _shot(rig, "stair_up", ["day"])
	cam.position = f.p(g.width - 0.5, fl[1] + 1.65, 0.6)
	cam.look_at(f.p(2.8, fl[1] + 1.3, g.depth - 0.5))
	await _shot(rig, "flat_through", ["day"])
	cam.position = f.p(g.width - 0.6, fl[1] + 1.65, g.depth - 0.4)
	cam.look_at(f.p(1.0, fl[1] + 1.2, g.fz))
	await _shot(rig, "flat_back", ["day"])
	var tn: HouseInteriorTuning = load(InteriorAssembler.TUNING_PATH)
	# the body's openings from inside: rear windows from the top-floor bedroom, the roof ladder
	cam.position = f.p(g.width * 0.5, fl[-1] + 1.65, g.depth - 2.6)
	cam.look_at(f.p(g.width * 0.5, fl[-1] + 1.4, g.depth + 1.0))
	await _shot(rig, "rear_from_bedroom", ["day", "night"])
	# the modelled beds: each one's head on a wall, seen from its foot
	var beds: Array[Node] = root.find_children("*__bed", "", true, false)
	for bi in mini(beds.size(), 2):
		var bed: Node3D = beds[bi] as Node3D
		var foot: Vector3 = bed.global_basis.z
		cam.global_position = bed.global_position + foot * 2.3 + Vector3.UP * 1.65 + bed.global_basis.x * 0.6
		cam.look_at(bed.global_position + Vector3.UP * 0.4)
		await _shot(rig, "bed_%d" % bi, ["day"])
	var lsd: float = g.fz - tn.floor_landing_m
	cam.position = f.p(1.4, fl[-1] + 1.5, g.fz - 0.15)
	cam.look_at(f.p(0.5, fl[-1] + 2.6, lsd + 0.3))
	await _shot(rig, "roof_ladder", ["day"])
	# the back of the house from the yard, rooms showing through the rear glass
	var dm: float = float(h.get_meta("depth_m"))
	cam.fov = 60.0
	cam.position = Vector3(-1.5, 1.65, -dm - 9.0)
	cam.look_at(Vector3(0.0, 4.0, -dm))
	await _shot(rig, "rear_yard", ["day", "night"])
	# on the fire escape, at a window slid open
	var wins: Array = h.find_children("*", "SashWindow", true, false)
	if not wins.is_empty():
		var sw: SashWindow = wins[-1]
		sw.sash.position.y += sw.lift_m
		var wp: Vector3 = (sw.get_parent() as Node3D).global_position
		cam.position = Vector3(wp.x + 0.5, wp.y + 0.8, -dm - 0.9)
		cam.look_at(Vector3(wp.x, wp.y + 0.5, -dm + 1.5))
		await _shot(rig, "fire_window_open", ["day"])
	cam.fov = 70.0
	# plan variants: this house has a double parlor on the parlor floor and floor 1 split in two
	var cw: float = WalkupKit.core_width(tn)
	var off: float = cw + tn.partition_m
	var ls: float = g.fz - tn.floor_landing_m
	cam.position = f.p(g.width - 0.5, fl[0] + 1.65, 0.6)
	cam.look_at(f.p(off + 0.8, fl[0] + 1.3, g.depth - 0.5))
	await _shot(rig, "parlor_through", ["day"])
	cam.position = f.p(cw * 0.5 + 0.4, fl[1] + 1.65, g.fz - 0.1)
	cam.look_at(f.p(cw * 0.5 + 0.6, fl[1] + 1.0, ls - 0.6))
	await _shot(rig, "split_landing", ["day"])
	cam.position = f.p(off + 0.45, fl[1] + 1.65, ls + 0.25)
	cam.look_at(f.p(off + 0.6, fl[1] + 1.3, g.ce + 1.5))
	await _shot(rig, "split_corridor", ["day"])
	if RowhouseInterior.has_basement(h, InteriorAssembler.floor_levels(h, tn), tn):
		var yb: float = fl[0] - tn.basement_storey_m
		var b0: float = tn.lane_m + tn.divider_m
		# the cellar door under the main flight, from the hall
		cam.position = f.p(b0 + 0.5, fl[0] + 1.65, g.fz - 1.6)
		cam.look_at(f.p(b0 + 0.5, fl[0] + 0.8, g.fz + 1.0))
		await _shot(rig, "cellar_door", ["day"])
		# down in the cellar, looking at the basement windows and the stair
		cam.position = f.p(g.width - 0.8, yb + 1.65, g.depth - 2.2)
		cam.look_at(f.p(1.5, yb + 1.0, 0.5))
		await _shot(rig, "cellar", ["day"])
		cam.position = f.p(g.width * 0.6, yb + 1.65, 0.8)
		cam.look_at(f.p(g.width * 0.4, yb + 0.7, g.depth - 1.0))
		await _shot(rig, "cellar_back", ["day"])
	quit()
