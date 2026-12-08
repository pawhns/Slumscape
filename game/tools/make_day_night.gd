extends SceneTree
## Writes data/tuning/day_night.tres. Run: godot --headless -s res://tools/make_day_night.gd


func _initialize() -> void:
	var c: Resource = load("res://scripts/util/defs/day_night_cycle.gd").new()
	c.day = load("res://data/tuning/light_day.tres")
	c.night = load("res://data/tuning/light_night.tres")
	print(ResourceSaver.save(c, "res://data/tuning/day_night.tres"))
	quit()
