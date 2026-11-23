extends Camera2D

@export_range(0.0, 0.8, 0.01) var dead_zone_ratio := 0.20
@export_range(0.1, 20.0, 0.1) var near_response := 2.8
@export_range(0.1, 30.0, 0.1) var far_response := 10.0
@export_range(1.0, 400.0, 1.0) var acceleration_distance := 120.0
@export_range(0.0, 2.0, 0.05) var center_delay := 0.35
@export_range(0.1, 12.0, 0.1) var center_response := 3.0

var map_width := 0.0
var movement_direction := 0.0
var movement_time := 0.0
var center_weight := 0.0
var tracking_speed := 0.0
@onready var design_width := float(ProjectSettings.get_setting("display/window/size/viewport_width"))

func frame_map(width: float, player_x: float) -> void:
	map_width = width
	movement_direction = 0.0
	movement_time = 0.0
	center_weight = 0.0
	tracking_speed = 0.0
	position.x = clamp_to_map(player_x)
	force_update_scroll()

func follow_player(player_x: float, delta: float, player_speed: float = 0.0) -> void:
	var direction := signf(player_speed) if absf(player_speed) > 1.0 else 0.0
	if direction == 0.0 or direction != movement_direction:
		movement_time = 0.0
	else:
		movement_time += delta
	movement_direction = direction
	var center_blend := 1.0 - exp(-center_response * delta)
	var sustained := direction != 0.0 and movement_time >= center_delay
	center_weight = lerpf(center_weight, 1.0 if sustained else 0.0, center_blend)
	tracking_speed = lerpf(tracking_speed, player_speed if sustained else 0.0, center_blend)

	var half_zone := design_width / zoom.x * dead_zone_ratio * 0.5 * (1.0 - center_weight)
	var offset := player_x - position.x
	var desired_x := player_x - clampf(offset, -half_zone, half_zone)
	# Accelerate smoothly with the distance left to recover outside the dead zone.
	var weight := smoothstep(0.0, acceleration_distance, absf(clamp_to_map(desired_x) - position.x))
	var response := lerpf(near_response, far_response, weight)
	# Compensate for the smoothing lag so the camera can catch a moving target.
	var target_x := clamp_to_map(desired_x + tracking_speed / response)
	var error := target_x - position.x
	if absf(error) < 0.05:
		position.x = target_x
		return
	var blend := 1.0 - exp(-response * delta)
	position.x += error * blend

func clamp_to_map(target_x: float) -> float:
	var half_view := design_width / zoom.x * 0.5
	var left := minf(half_view, map_width * 0.5)
	return clampf(target_x, left, map_width - left)
