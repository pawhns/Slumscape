extends Node
## Owns the A-Life simulation (SimWorld) and keeps it in step with GameClock.
## 11_technical_architecture.md, Autoloads. The materialize bridge arrives in Phase 4;
## forwarding sim events to the Events bus arrives with the first game-layer listener.

const DEFAULT_SEED: int = 1234

var sim: SimWorld


func _ready() -> void:
	GameClock.minute_passed.connect(_on_minute_passed)
	new_world(DEFAULT_SEED)


## Starts a fresh city from a seed at the current clock time.
func new_world(world_seed: int) -> void:
	if sim:
		sim.dispose()
	sim = SimWorld.create_test(world_seed, GameClock.total_minutes)


func _on_minute_passed(total_minutes: int) -> void:
	if sim and total_minutes > sim.now:
		sim.advance_minutes(total_minutes - sim.now)


func _exit_tree() -> void:
	if sim:
		sim.dispose()
