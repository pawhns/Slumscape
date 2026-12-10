extends GutTest
## The shared placement registry (scripts/util/occupancy.gd): fits/claim must agree, margins must
## be respected, and separate wall planes must not see each other's claims.

const Occupancy = preload("res://scripts/util/occupancy.gd")


func test_fits_then_claim_then_no_longer_fits() -> void:
	var occ := Occupancy.new()
	var center := Vector2(10.0, 10.0)
	var half := Vector2(0.5, 0.5)
	assert_true(occ.fits(center, half, 0.0), "an empty registry fits anything")
	occ.claim(center, half, 0.0, 0.0, "test")
	assert_false(occ.fits(center, half, 0.0), "the same spot must not fit twice")


func test_clearance_margin_is_respected() -> void:
	var occ := Occupancy.new()
	occ.claim(Vector2(0.0, 0.0), Vector2(0.3, 0.3), 0.0, 1.0, "hydrant") # a hydrant's clearance bubble
	assert_false(occ.fits(Vector2(1.0, 0.0), Vector2(0.2, 0.2), 0.0), "inside the hydrant's margin must not fit")
	assert_true(occ.fits(Vector2(5.0, 0.0), Vector2(0.2, 0.2), 0.0), "well clear of the hydrant must fit")


func test_far_apart_rects_both_fit() -> void:
	var occ := Occupancy.new()
	occ.claim(Vector2(0.0, 0.0), Vector2(0.5, 0.5), 0.0, 0.0, "a")
	assert_true(occ.fits(Vector2(50.0, 50.0), Vector2(0.5, 0.5), 0.0), "far away must still fit")


func test_rotated_rects_overlap_correctly() -> void:
	var occ := Occupancy.new()
	# A long rect (fence run) at 90 degrees: its long axis runs along Z, not X.
	occ.claim(Vector2(0.0, 0.0), Vector2(3.0, 0.1), deg_to_rad(90.0), 0.0, "fence")
	assert_false(occ.fits(Vector2(0.0, 2.0), Vector2(0.3, 0.3), 0.0), "a point along the rotated long axis must be blocked")
	assert_true(occ.fits(Vector2(2.0, 0.0), Vector2(0.3, 0.3), 0.0), "a point off the rotated long axis must be clear")


func test_wall_layer_is_keyed_per_wall_and_independent_of_ground() -> void:
	var occ := Occupancy.new()
	var key_a: String = Occupancy.wall_key(Vector3(0, 0, 0), Vector3(1, 0, 0))
	var key_b: String = Occupancy.wall_key(Vector3(10, 0, 0), Vector3(-1, 0, 0))
	assert_true(occ.fits_wall(key_a, 0.0, 1.0, 0.0, 1.0))
	occ.claim_wall(key_a, 0.0, 1.0, 0.0, 1.0)
	assert_false(occ.fits_wall(key_a, 0.5, 1.5, 0.0, 1.0), "an overlapping window on the same wall must not fit")
	assert_true(occ.fits_wall(key_b, 0.0, 1.0, 0.0, 1.0), "a different wall plane must not see the first wall's claim")
	assert_true(occ.fits(Vector2(0.0, 0.0), Vector2(0.5, 0.5), 0.0), "the wall layer must not affect the ground layer")
