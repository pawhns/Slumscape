extends SceneTree
## Writes data/tuning/streaming.tres. Run: godot --headless -s res://tools/make_streaming_tuning.gd


func _initialize() -> void:
	print(ResourceSaver.save(load("res://scripts/util/defs/streaming_tuning.gd").new(), "res://data/tuning/streaming.tres"))
	quit()
