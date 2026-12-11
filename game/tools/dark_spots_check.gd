extends SceneTree
## Phase 3B pass 8 proof (10_art_direction.md, Building the city: "a tester can find the darkest spot
## on the block"). Loads the built chunks around each starter block and sums the night street lamps'
## light (light_night.tres range, cone and attenuation; buildings block it, by raycast) at:
## - every hiding spot in scenes/world/blocks/*.tres: each must be dark (below DARK_MAX);
## - a 2 m grid of walkable points around the block: the share that is dark, and the darkest and
##   brightest, so a tester knows where to look.
## Lamp light only: lit windows and shop fronts are not counted yet. Writes
## docs/screens/flow/dark_spots.md, prints FAIL lines and exits non-zero on any.
## Headless: godot --headless -s res://tools/dark_spots_check.gd

const INDEX: String = "res://data/world/chunk_index.json"
const BLOCKS_DIR: String = "res://scenes/world/blocks"
const OUT: String = "C:/slumscape/docs/screens/flow/dark_spots.md"
const NIGHT: String = "res://data/tuning/light_night.tres"
const RADIUS_M: float = 45.0 ## grid around the block's hiding spots
const STEP_M: float = 2.0
const DARK_MAX: float = 0.05 ## a lamp's own foot is about 0.36 at the night preset
const MIN_DARK_SHARE: float = 0.1 ## at least this share of a block's walkable ground is dark
const EYE_M: float = 0.6 ## a crouched body's middle

var _lamps: Array[Vector3] = []
var _space: PhysicsDirectSpaceState3D
var _range: float
var _cos_cone: float
var _atten: float


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var night: LightPreset = load(NIGHT)
	_range = night.streetlight_range
	_cos_cone = cos(deg_to_rad(night.streetlight_cone_angle))
	_atten = night.streetlight_attenuation
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
	var blocks: Array[BlockRoutes] = []
	for f: String in DirAccess.get_files_at(BLOCKS_DIR):
		if f.ends_with(".tres"):
			blocks.append(load(BLOCKS_DIR + "/" + f))
	var centres: Array[Vector3] = []
	for b: BlockRoutes in blocks:
		centres.append(_centre(b))
	var loaded: int = 0
	for c: Dictionary in index.chunks:
		var bd: Dictionary = c.bounds
		for p: Vector3 in centres:
			var m: float = RADIUS_M + _range + 10.0
			if float(bd.x1) >= p.x - m and float(bd.x0) <= p.x + m and float(bd.z1) >= p.z - m and float(bd.z0) <= p.z + m:
				root.add_child((load(String(c.scene)) as PackedScene).instantiate())
				loaded += 1
				break
	for i in 10:
		await physics_frame
	var map: RID = root.get_world_3d().navigation_map
	for i in 1200:
		await physics_frame
		if NavigationServer3D.map_get_closest_point(map, centres[0]) != Vector3.ZERO:
			break
	_space = root.get_world_3d().direct_space_state
	for l: Node in root.find_children("*", "SpotLight3D", true, false):
		_lamps.append((l as SpotLight3D).global_position)

	var fails: Array[String] = []
	var lines: Array[String] = ["# Dark spots at night, starter blocks", "",
		"Street lamp light (`tools/dark_spots_check.gd`, %d chunks, %d lamps, night preset): 1 is a lamp's full output, its own foot about %.2f. Dark is under %.2f. Lamp light only: windows and shop fronts are not counted yet. The grid is every %d m of walkable ground within %d m of the block's hiding spots, at crouch height." % [loaded, _lamps.size(), _light_from(Vector3.ZERO + Vector3.UP * night.streetlight_height, Vector3(0, EYE_M, 0)), DARK_MAX, int(STEP_M), int(RADIUS_M)], ""]
	for i in blocks.size():
		var b: BlockRoutes = blocks[i]
		lines.append("## %s" % b.block_id)
		lines.append("")
		lines.append("| Hiding spot | Kind | Light | |")
		lines.append("| --- | --- | --- | --- |")
		for s: Dictionary in b.hiding_spots:
			var p: Vector3 = s.pos
			var lv: float = _light(Vector3(p.x, _ground(p) + EYE_M, p.z))
			var ok: bool = lv < DARK_MAX
			lines.append("| %s | %s | %.3f | %s |" % [String(s.note).left(70), s.kind, lv, "dark" if ok else "LIT"])
			if not ok:
				fails.append("%s: hiding spot %s at %s is lit (%.3f)" % [b.block_id, s.kind, p, lv])
		var cells: Array[Dictionary] = []
		var c0: Vector3 = centres[i]
		var n: int = int(RADIUS_M / STEP_M)
		for gx in range(-n, n + 1):
			for gz in range(-n, n + 1):
				var q := c0 + Vector3(gx * STEP_M, 0.0, gz * STEP_M)
				var on: Vector3 = NavigationServer3D.map_get_closest_point(map, q + Vector3.UP * 2.0)
				if Vector2(on.x - q.x, on.z - q.z).length() > STEP_M * 0.5:
					continue
				cells.append({"pos": on, "light": _light(on + Vector3.UP * EYE_M)})
		cells.sort_custom(func(a: Dictionary, z: Dictionary) -> bool: return float(a.light) < float(z.light))
		var dark: int = cells.filter(func(c: Dictionary) -> bool: return float(c.light) < DARK_MAX).size()
		var share: float = float(dark) / maxf(1.0, float(cells.size()))
		lines.append("")
		lines.append("Walkable ground: %d points, %d%% dark. Darkest: %s. Brightest: %s (%.2f)." % [cells.size(), roundi(share * 100.0),
			", ".join(cells.slice(0, 3).map(func(c: Dictionary) -> String: return "(%d, %d)" % [roundi(c.pos.x), roundi(c.pos.z)])),
			"(%d, %d)" % [roundi(cells.back().pos.x), roundi(cells.back().pos.z)] if not cells.is_empty() else "none", float(cells.back().light) if not cells.is_empty() else 0.0])
		lines.append("")
		if share < MIN_DARK_SHARE:
			fails.append("%s: only %d%% of walkable ground is dark" % [b.block_id, roundi(share * 100.0)])
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	for s: String in fails:
		print("FAIL ", s)
	print("dark spots: %d blocks, %d lamps, %s" % [blocks.size(), _lamps.size(), "ALL CHECKS PASSED" if fails.is_empty() else "%d FAILED" % fails.size()])
	quit(0 if fails.is_empty() else 1)


func _centre(b: BlockRoutes) -> Vector3:
	var c := Vector3.ZERO
	for s: Dictionary in b.hiding_spots:
		c += s.pos
	return c / maxf(1.0, float(b.hiding_spots.size()))


func _ground(p: Vector3) -> float:
	var hit: Dictionary = _space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 2.0))
	return float(hit.position.y) if not hit.is_empty() else p.y


func _light(p: Vector3) -> float:
	var sum: float = 0.0
	for lamp: Vector3 in _lamps:
		var v: float = _light_from(lamp, p)
		if v <= 0.0:
			continue
		var q := PhysicsRayQueryParameters3D.create(lamp + Vector3.DOWN * 0.3, p)
		var hit: Dictionary = _space.intersect_ray(q)
		if hit.is_empty() or (hit.position as Vector3).distance_to(p) < 0.4:
			sum += v
	return sum


## One downward lamp's share at p, before occlusion: inside its cone and range, falling off with distance.
func _light_from(lamp: Vector3, p: Vector3) -> float:
	var d: Vector3 = p - lamp
	var dist: float = d.length()
	if dist >= _range or dist < 0.01 or d.normalized().dot(Vector3.DOWN) < _cos_cone:
		return 0.0
	return pow(1.0 - dist / _range, 1.0 + _atten)
