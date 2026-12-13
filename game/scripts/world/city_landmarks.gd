class_name CityLandmarks
extends Node3D
## The city's landmarks and billboards (developer 2026-12-12: tall monuments to steer by,
## billboards for height), built from data/world/landmarks.json (tools/build_world.gd through
## LandmarkPlacer). They are not streamed with the chunks: a landmark has to stand on the skyline
## from anywhere, and the landmark haze (LightPreset.landmark_haze) keeps it through the fog.
## Billboards are small, so each fades out past BILLBOARD_RANGE_M like the chunks around it.
## The Seaborne countdown follows set_seaborne_days().

const PATH: String = "res://data/world/landmarks.json"
const BILLBOARD_RANGE_M: float = 320.0

var seaborne_boards: Array = []


func _ready() -> void:
	name = "Landmarks"
	if not FileAccess.file_exists(PATH):
		push_warning("no landmarks: run tools/build_world.gd")
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	for e: Dictionary in data.get("entries", []):
		var n: Node3D = build_entry(e)
		if n:
			add_child(n)


## One entry of landmarks.json as a node in world space.
func build_entry(e: Dictionary) -> Node3D:
	var spec: Dictionary = e.get("spec", {})
	var n: Node3D
	match String(e.kind):
		"gantry_crane":
			n = GantryCrane.build(spec)
		"seaborne_site":
			n = SeaborneSite.build(spec)
			seaborne_boards.append(n.get_node("board"))
		"carver_mill":
			n = CarverMill.build(spec)
		"carver_trust":
			n = CarverTrust.build(spec)
		"st_brendans":
			n = StBrendans.build(spec)
		"billboard":
			n = Billboard.build(spec)
			if (n.get_meta("faces") as Array).has("seaborne"):
				seaborne_boards.append(n)
			for c: Node in n.get_children():
				if c is GeometryInstance3D:
					(c as GeometryInstance3D).visibility_range_end = BILLBOARD_RANGE_M
					(c as GeometryInstance3D).visibility_range_end_margin = 20.0
					(c as GeometryInstance3D).visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		_:
			push_warning("unknown landmark kind: %s" % e.kind)
			return null
	var p: Array = e.pos
	n.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
	n.rotation.y = float(e.get("yaw", 0.0))
	if float(e.get("pad_m", 0.0)) > 0.0 and e.has("lot"):
		n.add_child(_pad(e.lot, float(e.pad_m)))
	if e.has("place"):
		n.set_meta("place", e.place)
	return n


## Follows the sim's countdown on every Seaborne face in the city.
func set_seaborne_days(days: int) -> void:
	for b: Variant in seaborne_boards:
		if is_instance_valid(b) and (b as Node3D).has_meta("face_frames"):
			Billboard.set_days(b as Node3D, days)


## Ground under a landmark across the river, where no chunk is built: a slab the lot's size plus a
## margin, in the landmark haze so its edge melts into the fog with the building on it.
static func _pad(lot: Dictionary, margin: float) -> MeshInstance3D:
	var m := MassMesh.new()
	var hx: float = float(lot.length_m) * 0.5 + margin
	var hz: float = float(lot.width_m) * 0.5 + margin
	m.tint = Color(0.7, 0.7, 0.7)
	m.box(Vector3(-hx, -1.0, -hz), Vector3(hx, -0.02, hz), HouseMass.CELL.parging, ["-y"])
	var mi := MeshInstance3D.new()
	mi.name = "pad"
	mi.mesh = m.commit(LandmarkKit.material())
	return mi
