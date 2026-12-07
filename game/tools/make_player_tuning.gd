extends SceneTree
## Writes data/tuning/player_movement.tres from PlayerMovementTuning defaults (03 values).
func _initialize() -> void:
	assert(ResourceSaver.save(PlayerMovementTuning.new(), "res://data/tuning/player_movement.tres") == OK)
	quit()
