extends SceneTree
## Debug sheet: shots of street corners, bends, T junctions and alley mouths, to find
## sidewalk/curb/gutter pieces that cross, z-fight or show the wrong street's texture
## (WalkFrames, see scripts/util/walk_frames.gd and shaders/world_surface.gdshader).
## Windowed only: godot -s res://tools/corner_sheet.gd  (writes docs/screens/look/corners_*.png)
## Untyped on purpose: SceneTree scripts compile before the autoloads City uses exist.

const OUT: String = "C:/slumscape/docs/screens/look/"
const COUNT: int = 16
const SIZE_M: float = 26.0
const NODE_SNAP_M: float = 1.0 ## endpoints closer than this are the same map node
const MIN_SPACING_M: float = 30.0 ## keep sampled points spread out
const BEND_DOT_LO: float = 0.9 ## below this it's a sharp corner, already covered by "corner"
const BEND_DOT_HI: float = 0.9995 ## WalkFrames.SAME_LINE_DOT: at or above, it's not a joint at all
const PERSP_BACK_M: float = 8.0 ## stand back this far along one leg for the low shot
const PERSP_EYE_M: float = 1.7


func _initialize() -> void:
	_run.call_deferred()


## One cluster per map node: where it sits, and the direction (away from the node) of every
## street or alley piece that ends there.
class Node_:
	var pos: Vector2
	var dirs: Array[Vector2] = []
	var from_alley: bool = false


func _cluster(nodes: Array, p: Vector2, dir: Vector2, is_alley: bool) -> void:
	for n: Node_ in nodes:
		if n.pos.distance_to(p) < NODE_SNAP_M:
			n.dirs.append(dir)
			n.from_alley = n.from_alley or is_alley
			return
	var n := Node_.new()
	n.pos = p
	n.dirs.append(dir)
	n.from_alley = is_alley
	nodes.append(n)


## Classifies a node by the directions meeting there: "corner" (a sharp turn or crossing street),
## "bend" (a shallow kink WalkFrames still treats as a joint: see BEND_DOT_HI), "t_junction"
## (three or more pieces), "alley_mouth" (an alley meets a street). Empty string if none apply.
func _kind(n: Node_) -> String:
	if n.dirs.size() >= 3:
		return "t_junction"
	if n.dirs.size() != 2:
		return ""
	if n.from_alley:
		return "alley_mouth"
	var dp: float = absf(n.dirs[0].dot(n.dirs[1]))
	if dp <= BEND_DOT_LO:
		return "corner"
	if dp < BEND_DOT_HI:
		return "bend"
	return ""


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(640, 640))
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/street_field.json"))
	var idx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/chunk_index.json"))
	var chunk_size: float = float(idx.get("chunk_size_m", 60.0))
	var chunk_origin := Vector2(float(idx.world_offset.x), float(idx.world_offset.z))
	var built: Dictionary = {} ## Vector2i -> true, for every chunk the world builder actually made
	for c: Dictionary in idx.get("chunks", []):
		built[Vector2i(int(c.ix), int(c.iz))] = true
	var lines: Array = meta.lines
	var nodes: Array[Node_] = []
	for l: Array in lines:
		var a := Vector2(l[0], l[1])
		var b := Vector2(l[2], l[3])
		if a.distance_to(b) < 0.01:
			continue
		var d: Vector2 = (b - a).normalized()
		_cluster(nodes, a, -d, false)
		_cluster(nodes, b, d, false)
	for al: Array in meta.get("alleys", []):
		var a := Vector2(al[0][0], al[0][1])
		var b := Vector2(al[1][0], al[1][1])
		if a.distance_to(b) < 0.01:
			continue
		var d: Vector2 = (b - a).normalized()
		_cluster(nodes, a, -d, true)
		_cluster(nodes, b, d, true)
	var built_nodes: Array[Node_] = []
	for n: Node_ in nodes:
		var key := Vector2i(floori((n.pos.x - chunk_origin.x) / chunk_size), floori((n.pos.y - chunk_origin.y) / chunk_size))
		if built.has(key):
			built_nodes.append(n)
	nodes = built_nodes

	# One shuffled, spread-out list per kind, so the sheet covers every case the bible asks for
	# (corners, bends, T junctions, alley mouths), not just whichever sorts first.
	var by_kind: Dictionary = {"corner": [], "bend": [], "t_junction": [], "alley_mouth": []}
	for n: Node_ in nodes:
		var k: String = _kind(n)
		if k != "":
			by_kind[k].append(n)
	for k: String in by_kind:
		(by_kind[k] as Array).shuffle()
	var picks: Array[Node_] = []
	var order: Array[String] = ["corner", "bend", "t_junction", "alley_mouth"]
	var i: int = 0
	while picks.size() < COUNT and by_kind.values().any(func(a: Array) -> bool: return not a.is_empty()):
		var k: String = order[i % order.size()]
		i += 1
		var arr: Array = by_kind[k]
		while not arr.is_empty():
			var cand: Node_ = arr.pop_back()
			if not picks.any(func(q: Node_) -> bool: return q.pos.distance_to(cand.pos) < MIN_SPACING_M):
				picks.append(cand)
				break

	var city: Node3D = load("res://scenes/world/city.tscn").instantiate()
	root.add_child(city)
	await create_timer(2.0).timeout
	# The district card popping in mid-shot would otherwise cover the corner being judged.
	for c in city.find_children("*", "Control", true, false):
		if c.get_script() and (c.get_script() as Script).resource_path.ends_with("district_card.gd"):
			c.hide()
	city.call("set_flying", true)
	city.set_process_input(false)
	city.set_process_unhandled_input(false)
	var cam: Camera3D = city.get("fly_cam")
	var streamer: ChunkStreamer = city.get("streamer")
	# Streams around this marker instead of the fly cam: restoring the real target between shots
	# was unloading each corner's chunks again during the final settle wait, before the capture.
	var marker := Node3D.new()
	root.add_child(marker)
	streamer.target = marker
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = SIZE_M
	var sheet := Image.create(320 * 4, 320 * 4, false, Image.FORMAT_RGB8)
	for k in mini(COUNT, picks.size()):
		var n: Node_ = picks[k]
		var p: Vector2 = n.pos
		await _wait_streamed(streamer, marker, Vector3(p.x, 60.0, p.y))
		cam.global_position = Vector3(p.x, 60.0, p.y)
		cam.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
		await create_timer(0.3).timeout # one more frame at the final position before reading pixels
		var img: Image = root.get_texture().get_image()
		if k < 4:
			img.save_png(OUT + "corner_%d.png" % k)
		img.resize(320, 320, Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(0, 0, 320, 320), Vector2i((k % 4) * 320, (k / 4) * 320))
		print("corner %d (%s) at %s" % [k, _kind(n), p])

		# A low, eye-height shot across the node: top-down hides exactly the artifact the developer
		# saw (joints poking into the sidewalk, over the road), so this is the one that proves it.
		var back: Vector2 = n.dirs[0]
		var stand: Vector2 = p + back * PERSP_BACK_M
		var eye := Vector3(stand.x, PERSP_EYE_M, stand.y)
		await _wait_streamed(streamer, marker, eye)
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.global_position = eye
		cam.look_at(Vector3(p.x, PERSP_EYE_M * 0.6, p.y))
		await create_timer(0.3).timeout
		root.get_texture().get_image().save_png(OUT + "corners/%s_%d_persp.png" % [_kind(n), k])
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	sheet.save_png(OUT + "corners_sheet.png")
	quit()


## Moves the streaming marker to `at` and waits until its chunk (and its neighbours, since a wide
## orthographic or low-angle shot sees past one chunk's edge) have actually loaded: a fixed delay
## left some tiles blank or still carrying the last district's card. The marker stays the streamer's
## target throughout the whole run (see _run), so nothing gets unloaded again before its capture.
func _wait_streamed(streamer: ChunkStreamer, marker: Node3D, at: Vector3) -> void:
	marker.global_position = at
	for frame in 240: # ~4 s at 60 fps, well past update_interval_s
		streamer.update_now()
		var here: Vector2i = streamer.key_at(at)
		var all_loaded: bool = true
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				if not streamer.is_loaded(here + Vector2i(dx, dz)):
					all_loaded = false
		if all_loaded:
			break
		await create_timer(1.0 / 60.0).timeout
