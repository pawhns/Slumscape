extends Node3D
## Phase 3 interiors review scene: the motel, the Carver Arms and three standalone
## procedural units side by side, one shared rig and player. 13_production_plan.md, Phase 3.

const MOTEL_WIDTH: float = 30.0 ## clears the motel's full footprint plus its lot apron
const CARVER_WIDTH: float = 20.0
const UNIT_GAP: float = 10.0


func _ready() -> void:
	var rig := LightRig.new()
	rig.preset = load("res://data/tuning/light_day.tres")
	add_child(rig)

	var motel: Node3D = load("res://scenes/interiors/harborview_motor_inn.tscn").instantiate()
	motel.spawn_extras = false
	add_child(motel)

	var carver: Node3D = load("res://scenes/interiors/carver_arms.tscn").instantiate()
	carver.spawn_extras = false
	carver.position = Vector3(MOTEL_WIDTH, 0, 0)
	add_child(carver)

	var x: float = MOTEL_WIDTH + CARVER_WIDTH
	for id: StringName in [&"demo_unit_a", &"demo_unit_b", &"demo_unit_c"]:
		var unit: Node3D = InteriorAssembler.build_unit(id, self, BuildingRecord.new())
		unit.position = Vector3(x, 0, 0)
		x += UNIT_GAP

	var player := Player.new()
	player.position = Vector3(0, 0.1, 16)
	add_child(player)
