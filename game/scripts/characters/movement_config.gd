class_name MovementConfig
extends Resource
## Tunable movement parameters for a playable character. Edit the .tres files
## in resources/characters/ to retune without touching code.

@export_group("Ground")
@export var walk_speed: float = 3.0
@export var run_speed: float = 7.5
@export var sprint_speed: float = 10.0
@export var ground_acceleration: float = 40.0
@export var ground_deceleration: float = 48.0
@export_range(0.0, 30.0) var turn_speed: float = 14.0  ## rad/s rotation smoothing
@export var carry_speed_multiplier: float = 0.72

@export_group("Air")
@export var gravity: float = 26.0
@export var fall_gravity_multiplier: float = 1.35
@export var jump_cut_gravity_multiplier: float = 2.4
@export var jump_velocity: float = 10.5
@export var air_jump_velocity: float = 9.0
@export_range(0.0, 1.0) var air_control: float = 0.65
@export var terminal_velocity: float = 32.0
@export var coyote_time: float = 0.12
@export var jump_buffer: float = 0.15
@export var hard_landing_speed: float = 19.0

@export_group("Body")
@export var height: float = 1.2
@export var radius: float = 0.34
@export var crawl_height: float = 0.7
@export var weight: float = 1.0
@export var step_height: float = 0.38
@export var max_floor_angle_deg: float = 48.0

@export_group("Swimming")
@export var swim_speed: float = 4.0
@export var swim_accel: float = 12.0
@export var breath_time: float = 14.0
