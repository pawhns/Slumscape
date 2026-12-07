class_name SimSystem
extends RefCounted
## Shared base: a handle to the world and this system's own seeded RNG
## (world seed plus a fixed offset), so one system's rolls never shift another's.

var w: SimWorld
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(world: SimWorld, seed_offset: int) -> void:
	w = world
	rng.seed = hash(world.world_seed * 1000 + seed_offset)


func chance(p: float) -> bool:
	return rng.randf() < p


func pick(arr: Array) -> Variant:
	return arr[rng.randi_range(0, arr.size() - 1)] if not arr.is_empty() else null


## Weighted pick over parallel arrays; returns -1 when all weights are zero.
func pick_weighted(weights: Array[float]) -> int:
	var total: float = 0.0
	for x: float in weights:
		total += x
	if total <= 0.0:
		return -1
	var roll: float = rng.randf() * total
	for i: int in weights.size():
		roll -= weights[i]
		if roll < 0.0:
			return i
	return weights.size() - 1
