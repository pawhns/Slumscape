extends SceneTree
## Writes the Phase 3 procedural room templates to data/interiors/room_templates/.
## 12_data_specs.md style defs, used by InteriorAssembler. 11_technical_architecture.md,
## World streaming: minor interiors assembled from room templates.
## godot --headless -s res://tools/make_room_templates.gd  (overwrites those files)

## id, size_min, size_max, furniture: [name, rel.x, rel.y, size, color, movable, extra keys (optional)]
const TEMPLATES: Array = [
	["kitchen", Vector2(3.0, 3.0), Vector2(3.6, 3.6), [
		# one fitted run on a wall (FixtureRun): fridge in the corner, sink counter, stove
		["kitchen_run", 0.5, 0.5, Vector3(3.74, 1.68, 0.771), Color(0.55, 0.5, 0.45), false, {"run": [
			{"name": &"fridge", "scene": "res://scenes/furniture/furn_fridge_a.tscn", "size": Vector3(0.76, 1.68, 0.771), "back": 0.36},
			{"name": &"counter", "scene": "res://scenes/furniture/furn_counter_a.tscn", "size": Vector3(2.2, 1.09, 0.639), "back": 0.31},
			{"name": &"stove", "scene": "res://scenes/furniture/furn_stove_a.tscn", "size": Vector3(0.77, 1.132, 0.721), "back": 0.33},
		]}],
	]],
	["bedroom", Vector2(3.0, 3.4), Vector2(3.8, 4.2), [
		["bed", 0.3, 0.6, Vector3(1.48, 0.95, 1.97), Color(0.6, 0.3, 0.3), false,
			{"scene": "res://scenes/furniture/furn_bed_a.tscn", "head_to_wall": true}],
		["nightstand", 0.75, 0.25, Vector3(0.5, 0.5, 0.5), Color(0.4, 0.3, 0.2), false],
	]],
	["living_room", Vector2(3.4, 3.6), Vector2(4.2, 4.6), [
		["sofa", 0.25, 0.8, Vector3(2.0, 0.8, 0.8), Color(0.3, 0.4, 0.45), false,
			{"scene": "res://scenes/furniture/furn_sofa_a.tscn"}],
		["chair", 0.75, 0.3, Vector3(0.6, 0.8, 0.6), Color(0.45, 0.35, 0.25), true],
	]],
	["bathroom", Vector2(2.2, 2.4), Vector2(2.8, 3.0), [
		["toilet", 0.2, 0.2, Vector3(0.4, 0.4, 0.5), Color(0.9, 0.9, 0.88), false],
		["sink", 0.75, 0.2, Vector3(0.5, 0.85, 0.4), Color(0.85, 0.85, 0.86), false],
	]],
]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://data/interiors/room_templates")
	for t: Array in TEMPLATES:
		var d := RoomTemplate.new()
		d.id = StringName(t[0])
		d.size_min = t[1]
		d.size_max = t[2]
		var furn: Array[Dictionary] = []
		for f: Array in t[3]:
			var e: Dictionary = {
				"name": StringName(f[0]), "rel": Vector2(f[1], f[2]), "size": f[3], "color": f[4], "movable": f[5],
			}
			if f.size() > 6:
				e.merge(f[6])
			furn.append(e)
		d.furniture = furn
		var err: Error = ResourceSaver.save(d, "res://data/interiors/room_templates/%s.tres" % t[0])
		assert(err == OK)
	print("wrote %d room templates" % TEMPLATES.size())
	quit()
