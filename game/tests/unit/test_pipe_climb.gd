extends GutTest
## Pipes on the backs and sides (developer, 2026-12-11): tight to the wall, and the player shimmies
## up and down them by where they look.

var t: PlayerMovementTuning = load("res://data/tuning/player_movement.tres")


func _house(spec: Dictionary) -> Node3D:
	var h: Node3D = HouseAssembler.build(spec)
	add_child_autofree(h)
	return h


func test_looking_up_climbs_and_looking_down_descends() -> void:
	assert_gt(PipeClimb.climb_speed(1.0, deg_to_rad(40), t), 0.0, "forward, looking up: climbs")
	assert_lt(PipeClimb.climb_speed(1.0, deg_to_rad(-40), t), 0.0, "forward, looking down: comes down")
	assert_eq(PipeClimb.climb_speed(1.0, 0.0, t), 0.0, "looking level: holds still")
	assert_eq(PipeClimb.climb_speed(0.0, deg_to_rad(40), t), 0.0, "no input: holds still")
	assert_lt(PipeClimb.climb_speed(-1.0, deg_to_rad(40), t), 0.0, "back reverses it")
	assert_almost_eq(PipeClimb.climb_speed(1.0, deg_to_rad(80), t), t.pipe_speed, 0.001, "full tilt caps at pipe_speed")
	assert_lt(PipeClimb.climb_speed(1.0, deg_to_rad(15), t), PipeClimb.climb_speed(1.0, deg_to_rad(30), t), "steeper is faster")


func test_walking_past_a_pipe_never_grabs_it() -> void:
	var run: Dictionary = {"base": Vector3.ZERO, "out": Vector3.FORWARD, "al": Vector3.RIGHT, "r": 0.045, "y0": 0.0, "y1": 9.0}
	var into: Vector3 = Vector3.BACK   # toward the wall (out is -z)
	assert_true(PipeClimb.can_grab(run, into, deg_to_rad(30), 0.0, true, t), "pushing in and looking up grabs")
	assert_false(PipeClimb.can_grab(run, into, 0.0, 0.0, true, t), "looking level on the ground does not")
	assert_false(PipeClimb.can_grab(run, Vector3.RIGHT, deg_to_rad(30), 0.0, true, t), "walking along the wall does not")
	var high: Dictionary = run.duplicate()
	high.y0 = 3.4
	assert_false(PipeClimb.can_grab(high, into, deg_to_rad(30), 0.0, true, t), "a flue starting 3.4 m up is out of reach")


func test_every_house_has_climbable_pipes_tight_to_the_wall() -> void:
	for seed in 6:
		var h: Node3D = _house({"type": "a", "floors": 3, "width": 8.5, "dress_seed": seed, "side_left": "exposed", "side_right": "party"})
		var runs: Array = h.get_meta("pipe_runs")
		assert_gte(runs.size(), 2, "seed %d: a downspout and a soil stack at least" % seed)
		var depth: float = float(h.get_meta("depth_m"))
		var w: float = 8.5
		for run: Dictionary in runs:
			var base: Vector3 = run.base
			var out: Vector3 = run.out
			# the wall plane the run hangs on: the rear (z = -depth) or a side (x = -w/2)
			var wall: float = depth if out == Vector3.FORWARD else w * 0.5
			var axis_off: float = absf(base.dot(out)) - wall
			var gap: float = axis_off - float(run.r)
			assert_between(gap, 0.0, 0.06, "seed %d: pipe back within 6 cm of the brick (%.3f)" % [seed, gap])
		var vols: int = 0
		for c: Node in h.get_children():
			if c is VolumeArea and (c as VolumeArea).kind == &"pipe":
				vols += 1
				assert_true(c.has_meta("run"))
		assert_eq(vols, runs.size(), "seed %d: one climb volume per climbable pipe" % seed)


func test_climbing_tops_out_below_the_parapet() -> void:
	var h: Node3D = _house({"type": "b", "floors": 3, "width": 7.0, "dress_seed": 4})
	var par: float = float(h.get_meta("top_y")) + (load(HouseMass.TUNING_PATH) as HouseMassTuning).parapet_m
	for run: Dictionary in h.get_meta("pipe_runs"):
		var fr: Vector2 = PipeClimb.feet_range(run, t)
		assert_lte(par - fr.y, t.pipe_mantle_max_m, "feet at the top of a pipe can reach over the parapet")
