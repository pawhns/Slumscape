class_name StreetLamps
extends Node3D
## A chunk's street lamps. Its SpotLight3D children were placed by the world builder; while the
## chunk is streamed in they belong to the LightRig, which turns them on at dusk and off at dawn.

var _rig: LightRig


func _ready() -> void:
	_rig = get_tree().get_first_node_in_group(LightRig.GROUP) as LightRig
	if _rig == null:
		return
	for l: Node in get_children():
		if l is SpotLight3D:
			_rig.register_streetlight(l)


func _exit_tree() -> void:
	if _rig == null:
		return
	for l: Node in get_children():
		if l is SpotLight3D:
			_rig.unregister_streetlight(l)
