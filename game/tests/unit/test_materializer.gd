extends GutTest
## Materialization bridge. 11_technical_architecture.md, Materialization bridge.

var m: Materializer
var target: Node3D
var c: CitizenRecord
var home: Vector3


func before_each() -> void:
	m = Materializer.new()
	m.sim = SimWorld.create_test(1234)
	target = Node3D.new()
	add_child_autofree(target)
	m.target = target
	add_child_autofree(m)
	c = m.sim.active_citizens()[0]
	# Only citizens out on the street get bodies: send c out, starting from home.
	c.activity = &"travel"
	c.travel_from = c.location
	c.travel_to = c.location
	c.travel_start = m.sim.now
	c.next_wake = m.sim.now + 600
	var p: Vector2 = m.sim.pos_of(c.location)
	home = Vector3(p.x, 0.0, p.y)


func after_each() -> void:
	m.sim.dispose()


func _place_at(dist: float) -> void:
	target.global_position = home + Vector3(0.0, 0.0, dist)
	m.update_now()


func test_spawn_radius_respected() -> void:
	_place_at(m.tuning.spawn_radius_m + 10.0)
	assert_false(m.is_materialized(c.id), "beyond spawn radius, stays offline")
	_place_at(m.tuning.spawn_radius_m - 10.0)
	assert_true(m.is_materialized(c.id), "inside spawn radius, comes online")


func test_no_spawn_within_40m() -> void:
	_place_at(m.tuning.no_spawn_radius_m - 5.0)
	assert_false(m.is_materialized(c.id), "too close to the player to spawn invisibly, deferred")


func test_despawn_writes_back_and_frees() -> void:
	_place_at((m.tuning.no_spawn_radius_m + m.tuning.spawn_radius_m) * 0.5)
	assert_true(m.is_materialized(c.id))
	var body: Node = m._bodies[c.id]
	_place_at(m.tuning.despawn_radius_m + 10.0)
	assert_false(m.is_materialized(c.id), "left the despawn radius")
	assert_eq(c.last_pos.size(), 3, "position written back to the record")
	assert_true(not is_instance_valid(body) or body.is_queued_for_deletion(), "node freed")


## Other citizens living near c's home spawn too (Mercer Flats is dense), so this checks c's
## own body specifically rather than the materializer's total child count.
func test_no_duplicate_across_repeated_boundary_crossing() -> void:
	var seen: Node = null
	for i: int in 8:
		_place_at(m.tuning.spawn_radius_m - 10.0 if i % 2 == 0 else m.tuning.despawn_radius_m + 10.0)
		if m.is_materialized(c.id):
			var body: Node = m._bodies[c.id]
			if seen != null and seen != body:
				assert_true(not is_instance_valid(seen) or seen.is_queued_for_deletion(), "old body freed before a new one replaces it")
			seen = body
	_place_at(m.tuning.spawn_radius_m - 10.0)
	assert_true(m.is_materialized(c.id))


func test_citizens_indoors_stay_abstract() -> void:
	c.activity = &"sleep"
	_place_at((m.tuning.no_spawn_radius_m + m.tuning.spawn_radius_m) * 0.5)
	assert_false(m.is_materialized(c.id), "no interiors in the whitebox: someone at home has no street body")
