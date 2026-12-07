class_name PlayerState
extends RefCounted
## Health and stamina math for the player body, kept free of nodes so it is unit-tested.
## 03_player_and_controls.md, Stamina and Health and injury.

var t: PlayerMovementTuning
var health: float
var stamina: float
var hunger: float = 100.0
var awake_late: bool = false ## past 04:00 without sleep: stamina capped
var _since_drain: float = 0.0


func _init(tuning: PlayerMovementTuning) -> void:
	t = tuning
	health = t.health_max
	stamina = t.stamina_max


func stamina_cap() -> float:
	return t.late_night_cap if awake_late else t.stamina_max


## drain_per_s is 0 when idle, sprint_drain when sprinting, swim_cold_drain in the harbor.
func tick_stamina(delta: float, drain_per_s: float) -> void:
	if drain_per_s > 0.0:
		stamina = maxf(0.0, stamina - drain_per_s * delta)
		_since_drain = 0.0
		return
	_since_drain += delta
	if _since_drain >= t.regen_delay:
		var rate: float = t.stamina_regen * (t.hungry_regen_mult if hunger < 25.0 else 1.0)
		stamina = minf(stamina_cap(), stamina + rate * delta)
	stamina = minf(stamina, stamina_cap())


## Linear from nothing at the safe height to all of it at the lethal height.
func fall_damage(height_m: float) -> float:
	if height_m <= t.fall_safe_m:
		return 0.0
	return t.health_max * clampf((height_m - t.fall_safe_m) / (t.fall_lethal_m - t.fall_safe_m), 0.0, 1.0)


## Returns true when this hit takes the player down.
func damage(amount: float) -> bool:
	health = maxf(0.0, health - amount)
	return health <= 0.0


func stamina_fraction() -> float:
	return stamina / t.stamina_max
