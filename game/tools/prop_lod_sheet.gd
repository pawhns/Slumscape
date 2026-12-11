extends SceneTree
## Street kit LOD review: each prop's LOD0, LOD1 and LOD2 side by side under the day preset, with
## every visibility range cleared so all three show at once. Saves docs/screens/props/lods/<name>.png.
## Windowed only (needs a live viewport):
##   godot -s res://tools/prop_lod_sheet.gd
## Untyped where it touches LightRig: SceneTree scripts compile before the City autoloads exist.

const PROPS_DIR: String = "res://scenes/props"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var out: String = ProjectSettings.globalize_path("res://").path_join("../docs/screens/props/lods/")
	DirAccess.make_dir_recursive_absolute(out)
	var names: Array[String] = []
	for f in DirAccess.get_files_at(PROPS_DIR):
		if f.ends_with(".tscn"):
			names.append(f.get_basename())
	names.sort()
	var world := Node3D.new()
	root.add_child(world)
	var ground := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(40, 0.1, 40)
	ground.mesh = bm
	ground.position.y = -0.05
	world.add_child(ground)
	var rig := LightRig.new()
	world.add_child(rig)
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.current = true
	world.add_child(cam)
	await create_timer(0.5).timeout
	rig.apply(load("res://data/tuning/light_day.tres"))
	for n in names:
		var insts: Array[Node3D] = []
		var size: float = 1.0
		for lod in 3:
			var inst: Node3D = (load("%s/%s.tscn" % [PROPS_DIR, n]) as PackedScene).instantiate()
			world.add_child(inst)
			var meshes: Array = inst.find_children("*", "MeshInstance3D", true, false)
			var has: bool = false
			for mi: MeshInstance3D in meshes:
				mi.visibility_range_begin = 0.0
				mi.visibility_range_end = 0.0
				var is_lod: bool = mi.name.ends_with("_lod1") or mi.name.ends_with("_lod2")
				# the fence's alpha mesh has no LODs: it stays in every column
				var want: bool = (lod == 0 and not is_lod) or mi.name.ends_with("_lod%d" % lod) or mi.name == "mesh_plane"
				mi.visible = want
				if want and mi.name != "mesh_plane":
					has = true
				size = maxf(size, mi.get_aabb().size.x)
			inst.visible = has
			insts.append(inst)
		for i in 3:
			insts[i].position = Vector3((i - 1) * size * 1.3, 0, 0)
		cam.position = Vector3(0, 1.4 + size * 0.3, size * 2.6 + 1.2)
		cam.look_at(Vector3(0, 0.45, 0))
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png(out + n + ".png")
		print("lod sheet: ", out, n, ".png")
		for x in insts:
			x.queue_free()
		await process_frame
	quit()
