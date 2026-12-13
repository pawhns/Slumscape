class_name LandmarkFloods
extends Node3D
## A landmark's own flood lights (St. Brendan's tower): lit while the LightRig's preset lights the
## streets, keeping their own colour, aim and reach (StreetLamps would retune them as street lamps).

var _rig: LightRig


func _ready() -> void:
	_rig = get_tree().get_first_node_in_group(LightRig.GROUP) as LightRig


func _process(_delta: float) -> void:
	var on: bool = _rig != null and _rig.preset != null and _rig.preset.streetlight_energy > 0.0
	if on != visible:
		visible = on
