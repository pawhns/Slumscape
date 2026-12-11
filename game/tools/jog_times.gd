extends SceneTree
## Pass 2 measure (10_art_direction.md, Building the city): how long the player takes at a jog between
## Mercer Flats' core places, by the best route on the baked street navmesh. Chapter 01 asks for about
## two minutes at most. Writes docs/screens/flow/jog_times.md. Headless:
##   godot --headless -s res://tools/jog_times.gd
## Each place is snapped to the navmesh next to its building (the nearest walkable point to its
## centre), a stand-in for its door until doors are placed; the motel starts at the player's spawn. Routes over fences and roofs don't count:
## the navmesh only knows streets, alleys and yards.

const INDEX: String = "res://data/world/chunk_index.json"
const OUT: String = "C:/slumscape/docs/screens/flow/jog_times.md"
const PLACES_CSV: String = "res://../design/map/places_v2.csv"
const MAP_M_PER_PX: float = 1.5
const LIMIT_S: float = 120.0
## Home, the corner, the supplier, the jobs, the store, the fence (01_world.md, Every district is a small world).
const PLACES: Array[String] = ["Harborview Motor Inn", "Garage apartment, 1418 Dorsey", "The Carver Arms",
	"Mercer Park", "Suds 'n' Duds Laundromat", "Lucky's Mart", "GreenGenie Hydro", "Wendell's (over vacuum repair)",
	"Big Nero's Pizza", "Carver Cab Co.", "Marisol's Pawn & Loan"]
## Each home's loop (the rule, 01_world.md): the nearest place of each kind its day uses.
const HOMES: Array[String] = ["Harborview Motor Inn", "Garage apartment, 1418 Dorsey", "The Carver Arms"]
const KINDS: Dictionary = {"corner": ["Mercer Park"], "store": ["Lucky's Mart"], "supplier": ["Wendell's (over vacuum repair)", "GreenGenie Hydro"],
	"job": ["Big Nero's Pizza", "Carver Cab Co."], "front": ["Suds 'n' Duds Laundromat"], "fence": ["Marisol's Pawn & Loan"]}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
	var jog: float = (load("res://data/tuning/player_movement.tres") as Resource).get("jog_speed")
	var at: Dictionary = {}
	var city: Dictionary = (load("res://scripts/world/city.gd") as Script).get_script_constant_map() # loaded late: it needs the autoloads
	for id: String in index.buildings:
		var b: Dictionary = index.buildings[id]
		if String(b.get("place", "")) in PLACES:
			at[String(b.place)] = Vector3(float(b.center.x), 0.0, float(b.center.z))
			if b.place == city.SPAWN_PLACE and b.has("hero_origin"):
				# The start of the day is the player's room door, not the middle of a 66 m lot.
				var o: Array = b.hero_origin
				at[String(b.place)] = Transform3D(Basis(Vector3.UP, float(b.hero_yaw)), Vector3(o[0], 0.0, o[2])) * Vector3(city.SPAWN_LOCAL.x, 0.0, city.SPAWN_LOCAL.z)
	# Places with no building (parks) come from the map: world metres are map pixels times 1.5.
	var csv := FileAccess.open(PLACES_CSV, FileAccess.READ)
	csv.get_csv_line()
	while not csv.eof_reached():
		var row: PackedStringArray = csv.get_csv_line()
		if row.size() > 11 and row[1] in PLACES and not at.has(row[1]):
			at[row[1]] = Vector3(float(row[10]) * MAP_M_PER_PX, 0.0, float(row[11]) * MAP_M_PER_PX)
	var missing: Array = PLACES.filter(func(p: String) -> bool: return not at.has(p))
	# Load every chunk inside the places' bounding box, with a block of margin for detours.
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector3 in at.values():
		lo = lo.min(Vector2(p.x, p.z))
		hi = hi.max(Vector2(p.x, p.z))
	lo -= Vector2.ONE * 150.0
	hi += Vector2.ONE * 150.0
	var loaded: int = 0
	for c: Dictionary in index.chunks:
		var bd: Dictionary = c.bounds
		if float(bd.x1) < lo.x or float(bd.x0) > hi.x or float(bd.z1) < lo.y or float(bd.z0) > hi.y:
			continue
		root.add_child((load(String(c.scene)) as PackedScene).instantiate())
		loaded += 1
	var map: RID = root.get_world_3d().navigation_map
	var probe: Vector3 = at.values()[0]
	for i in 1200: # region syncs run on threads: wait until the map answers
		await physics_frame
		if NavigationServer3D.map_get_closest_point(map, probe) != Vector3.ZERO:
			break
	var snap: Dictionary = {}
	for p: String in at:
		snap[p] = NavigationServer3D.map_get_closest_point(map, at[p] + Vector3.UP * 0.2)
	var names: Array = at.keys()
	var lines: Array[String] = ["# Jog times between Mercer Flats' core places", "",
		"Best route on the street navmesh at jog speed %.1f m/s, seconds (`tools/jog_times.gd`, %d chunks). Over %d s is flagged with `!`. Fences, roofs and fire escapes are not in the navmesh, so these are street times." % [jog, loaded, int(LIMIT_S)], ""]
	if not missing.is_empty():
		lines.append("Not found in the chunk index: %s" % ", ".join(missing))
		lines.append("")
	lines.append("| From \\ to | " + " | ".join(names.map(func(n: String) -> String: return _short(n))) + " |")
	lines.append("| --- " + "| --- ".repeat(names.size()) + "|")
	var over: Array[String] = []
	var secs: Dictionary = {} ## [from, to] -> seconds
	for a: String in names:
		var row: Array[String] = [_short(a)]
		for b: String in names:
			if a == b:
				row.append("")
				continue
			var path: PackedVector3Array = NavigationServer3D.map_get_path(map, snap[a], snap[b], true)
			if path.size() < 2 or path[path.size() - 1].distance_to(snap[b]) > 3.0:
				row.append("no route")
				continue
			var len_m: float = 0.0
			for k in range(1, path.size()):
				len_m += path[k - 1].distance_to(path[k])
			var s: float = len_m / jog
			secs[[a, b]] = s
			row.append("%d%s" % [roundi(s), "!" if s > LIMIT_S else ""])
			if s > LIMIT_S and a < b:
				over.append("%s to %s: %d s" % [a, b, roundi(s)])
		lines.append("| " + " | ".join(row) + " |")
	lines.append("")
	lines.append("Corner to corner over two minutes (fine: the rule is per home): %s" % ("none" if over.is_empty() else ""))
	for o: String in over:
		lines.append("- " + o)
	# The rule: from each home, the nearest place of each kind.
	var loop_over: Array[String] = []
	lines.append_array(["", "## Each home's loop", "", "| Home | " + " | ".join(KINDS.keys()) + " |", "| --- " + "| --- ".repeat(KINDS.size()) + "|"])
	for h: String in HOMES:
		var row: Array[String] = [_short(h)]
		for kind: String in KINDS:
			var best: float = INF
			var best_at: String = ""
			for p: String in KINDS[kind]:
				if secs.has([h, p]) and float(secs[[h, p]]) < best:
					best = secs[[h, p]]
					best_at = p
			if best_at.is_empty():
				row.append("no route")
				continue
			row.append("%s %d%s" % [_short(best_at), roundi(best), "!" if best > LIMIT_S else ""])
			if best > LIMIT_S:
				loop_over.append("%s to %s (%s): %d s" % [h, best_at, kind, roundi(best)])
		lines.append("| " + " | ".join(row) + " |")
	lines.append("")
	lines.append("Over two minutes in a home's loop: %s" % ("none" if loop_over.is_empty() else ""))
	for o: String in loop_over:
		lines.append("- " + o)
	DirAccess.make_dir_recursive_absolute(OUT.get_base_dir())
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("jog times: %d places, %d chunks, %d home-loop legs over %d s" % [names.size(), loaded, loop_over.size(), int(LIMIT_S)])
	for o: String in loop_over:
		print("  ", o)
	quit()


func _short(n: String) -> String:
	return n.get_slice(",", 0).get_slice(" (", 0).replace("The ", "")
