class_name PipeClimb
extends RefCounted
## Shimmying up and down pipes on the backs and sides of buildings (developer, 2026-12-11). Hold
## forward and look up to climb, look down to come down; how steeply you look sets the speed, and
## back reverses it. Hanging still costs a little stamina, moving more; at none the grip slips and
## the fall counts from there. Jump pushes off the wall. At the top of a pipe that runs past a
## parapet, climbing on tops out onto it. The pipe's climb volume (PipeKit.add_climbs) carries its
## run: base (axis at y = 0), out, r, y0, y1. 03_player_and_controls.md, Pipe climb.

var p: Player
var holding: bool = false
var _regrab: float = 0.0
var _creak: float = 0.0


func _init(player: Player) -> void:
	p = player


## Vertical speed for a forward input (-1..1, back is negative) and a look pitch in radians
## (up is positive).
static func climb_speed(forward: float, pitch: float, t: PlayerMovementTuning) -> float:
	var deg: float = rad_to_deg(pitch)
	if absf(deg) < t.pipe_dead_deg:
		return 0.0
	var k: float = clampf((absf(deg) - t.pipe_dead_deg) / maxf(t.pipe_full_deg - t.pipe_dead_deg, 0.1), 0.0, 1.0)
	return forward * signf(deg) * k * t.pipe_speed


## The feet heights a run can be held between.
static func feet_range(run: Dictionary, t: PlayerMovementTuning) -> Vector2:
	return Vector2(float(run.y0) - t.pipe_reach_m, float(run.y1) - t.pipe_top_gap_m)


## Where the body's centre hangs on the run at the given height: in front of the pipe, its back to
## the street.
static func hold_point(run: Dictionary, y: float, radius: float, t: PlayerMovementTuning) -> Vector3:
	var out: Vector3 = run.out
	return (run.base as Vector3) + out * (float(run.r) + radius + t.pipe_hold_m) + Vector3.UP * y


## Whether a player can take hold: facing into the wall and pushing at it, feet in reach, and from
## the ground looking up (so walking past a downspout never grabs it).
static func can_grab(run: Dictionary, wish: Vector3, pitch: float, feet: float, on_floor: bool, t: PlayerMovementTuning) -> bool:
	var into: float = wish.dot(-(run.out as Vector3))
	var fr: Vector2 = feet_range(run, t)
	if feet < fr.x - 0.05 or feet > fr.y + 0.05:
		return false
	if on_floor:
		return into > 0.5 and rad_to_deg(pitch) >= t.pipe_grab_deg
	return into > 0.3


## One physics step. Returns false when the player is not on a pipe, so normal movement runs.
func physics(wish: Vector3, delta: float) -> bool:
	_regrab = maxf(0.0, _regrab - delta)
	var area: Area3D = p._volumes.get(&"pipe")
	if area == null or not is_instance_valid(area):
		holding = false
		return false
	var run: Dictionary = area.get_meta("run")
	var t: PlayerMovementTuning = p.tuning
	var feet: float = p.global_position.y
	if not holding:
		if _regrab > 0.0 or not can_grab(run, wish, p._pitch, feet, p.is_on_floor(), t):
			return false
		holding = true
		_creak = 0.0
	p.mode = &"pipe"
	var out: Vector3 = run.out
	var fr: Vector2 = feet_range(run, t)
	var vy: float = climb_speed(wish.dot(-p.global_basis.z), p._pitch, t)
	if p.state.stamina <= 0.0:
		return _let_go(Vector3.ZERO)   # the grip slips
	if p._jump_buffer > 0.0:
		p._jump_buffer = 0.0
		return _let_go(out * t.pipe_push_off + Vector3.UP * 1.5)
	if vy < 0.0 and p.is_on_floor():
		return _let_go(Vector3.ZERO)   # stepped off at the bottom
	if vy > 0.0 and feet >= fr.y - 0.02:
		vy = 0.0
		p._floor_y = feet
		if p._try_mantle(-out, float(run.r) * 2.0 + Player.RADIUS + t.pipe_hold_m + 0.25, 0.2, t.pipe_mantle_max_m):
			holding = false
			return true
	if vy < 0.0 and feet <= fr.x + 0.02:
		vy = 0.0
	var to: Vector3 = hold_point(run, feet, Player.RADIUS, t) - p.global_position
	to.y = 0.0
	p.velocity = to / maxf(delta, 0.001) * 0.25
	p.velocity.y = vy
	p._fall_top = feet
	_creak += absf(vy) * delta
	if _creak >= t.pipe_stride_m:
		_creak = 0.0
		NoiseEvent.emit(&"footstep", p.global_position, t.pipe_noise, p, &"pipe_creak")
	return true


func drain(t: PlayerMovementTuning) -> float:
	return t.pipe_drain if absf(p.velocity.y) > 0.05 else t.pipe_hang_drain


func _let_go(v: Vector3) -> bool:
	holding = false
	_regrab = p.tuning.pipe_regrab_s
	p.velocity = v
	p.mode = &"jog"
	return true
