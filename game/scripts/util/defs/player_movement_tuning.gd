class_name PlayerMovementTuning
extends Resource
## Every number the player body uses. Instance: data/tuning/player_movement.tres.
## 03_player_and_controls.md, The player body, Camera, Interaction model.

@export_group("Speeds (m/s)")
@export var crouch_speed: float = 1.2
@export var walk_speed: float = 1.8
@export var jog_speed: float = 3.6
@export var sprint_speed: float = 6.0
@export var ladder_speed: float = 2.0
@export var swim_speed: float = 1.2
@export var accel_time: float = 0.15 ## 0 to jog
@export var sprint_stop_time: float = 0.3
@export var air_control: float = 0.3

@export_group("Noise radius (m) on concrete")
@export var crouch_noise: float = 1.5
@export var walk_noise: float = 3.0
@export var jog_noise: float = 8.0
@export var sprint_noise: float = 15.0
@export var ladder_noise: float = 4.0
@export var swim_noise: float = 6.0
@export var mantle_noise: float = 6.0
@export var land_noise: float = 6.0
@export var stride_m: float = 1.4 ## a footstep every stride while moving
@export var surface_noise: Dictionary = {&"carpet": 0.5, &"wood": 1.0, &"concrete": 1.0, &"metal": 1.6, &"gravel": 1.4, &"glass": 2.0, &"puddle": 1.3}

@export_group("Jump and mantle")
@export var jump_apex_m: float = 0.45
@export var gravity: float = 14.0
@export var mantle_min_m: float = 0.5
@export var mantle_max_m: float = 1.6
@export var mantle_time: float = 0.6
@export var mantle_reach_m: float = 0.7

@export_group("Pipe climb")
## Shimmying up a downspout, soil stack or flue (developer, 2026-12-11): hold forward and look up
## to climb, look down to come down; how steeply you look sets the speed. Back reverses it.
@export var pipe_speed: float = 1.1 ## vertical m/s at full tilt
@export var pipe_dead_deg: float = 8.0 ## looking within this of level: hold still
@export var pipe_full_deg: float = 35.0 ## looking this far up or down: full speed
@export var pipe_grab_deg: float = 12.0 ## from the ground, look at least this far up to grab
@export var pipe_reach_m: float = 2.3 ## feet may be this far under a pipe's foot and still grab it
@export var pipe_top_gap_m: float = 1.0 ## feet stop this far under the pipe's top
@export var pipe_hold_m: float = 0.03 ## gap between the body and the pipe while hanging on
@export var pipe_drain: float = 6.0 ## stamina per second while moving; at 0 the grip slips
@export var pipe_hang_drain: float = 2.0 ## stamina per second while hanging still
@export var pipe_noise: float = 3.0 ## a rattle or creak every pipe_stride_m climbed
@export var pipe_stride_m: float = 0.7
@export var pipe_regrab_s: float = 0.5 ## after letting go, before the same hands grab again
@export var pipe_push_off: float = 2.0 ## jump: m/s away from the wall
@export var pipe_mantle_max_m: float = 1.7 ## top-out onto a parapet from the pipe

@export_group("Stamina")
@export var stamina_max: float = 100.0
@export var sprint_drain: float = 12.0 ## per second
@export var stamina_regen: float = 15.0 ## per second
@export var regen_delay: float = 1.0
@export var swim_cold_drain: float = 6.0
@export var late_night_cap: float = 60.0 ## awake past 04:00 until sleep
@export var hungry_regen_mult: float = 0.5

@export_group("Body")
@export var health_max: float = 100.0
@export var fall_safe_m: float = 3.5
@export var fall_lethal_m: float = 8.0
@export var heavy_load_kg: float = 25.0 ## jog speed -20% above this
@export var heavy_load_mult: float = 0.8
@export var max_load_kg: float = 40.0 ## forced walk above this

@export_group("Camera")
@export var head_height: float = 1.65
@export var crouch_head_height: float = 1.0
@export var crouch_blend_time: float = 0.2
@export var fov: float = 75.0
@export var zoom_fov_scale: float = 0.45 ## held zoom narrows the view to this share of the fov
@export var zoom_time: float = 0.18 ## seconds to ease fully in or out
@export var lean_angle_deg: float = 25.0
@export var lean_offset_m: float = 0.35
@export var lean_time: float = 0.15
@export var bob_amount: float = 0.035
@export var bob_scale: float = 1.0 ## settings slider: 0 disables
@export var mouse_sensitivity: float = 0.0025
@export var stick_sensitivity: float = 3.2 ## rad/s at full deflection
@export var stick_curve: float = 2.0
@export var interact_slowdown: float = 0.6 ## gamepad aim slowdown on interactables only

@export_group("Interaction")
@export var interact_range_m: float = 2.0
@export var hold_threshold_s: float = 0.3 ## press longer than this is the careful version
@export var throw_charge_min_s: float = 0.2
@export var throw_charge_max_s: float = 1.0
@export var throw_speed_min: float = 3.0
@export var throw_speed_max: float = 11.0
@export var two_hand_block_fraction: float = 0.33 ## lower third of the view
