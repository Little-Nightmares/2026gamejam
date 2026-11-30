extends CharacterBody2D
const SceneScale = preload("res://scripts/world/scene_scale.gd")
const CharacterVisualProfile = preload("res://scripts/visual/character_visual_profile.gd")
const PROXY_VISUAL = preload("res://resources/visual/traveler_proxy.tres")
const TURN_PIVOT := 0.5
const MAX_STAMINA := 100.0
const REARM_STAMINA := 20.0
const MOTION_CLIPS := [&"idle", &"start", &"walk", &"brake", &"turn",
	&"sprint_start", &"sprint", &"sprint_stop", &"sprint_brake"]

enum Motion { IDLE, START, WALK, BRAKE, TURN, SPRINT_START, SPRINT, SPRINT_STOP, SPRINT_BRAKE }

signal footstep(kind: StringName)

@export var character_visual: CharacterVisualProfile
@export_range(20.0, 360.0, 1.0) var speed := 160.0
@export_range(100.0, 2400.0, 10.0) var acceleration := 700.0
@export_range(100.0, 3000.0, 10.0) var deceleration := 1440.0
@export_range(0.05, 0.5, 0.01) var turn_duration := 0.12
@export_range(32.0, 256.0, 1.0) var walk_cycle_distance := 112.0
@export_range(20.0, 360.0, 1.0) var sprint_speed := 248.0
@export_range(100.0, 2400.0, 10.0) var sprint_acceleration := 640.0
@export_range(100.0, 3000.0, 10.0) var sprint_to_walk_deceleration := 880.0
@export_range(100.0, 3000.0, 10.0) var sprint_braking := 1800.0
@export_range(32.0, 256.0, 1.0) var sprint_cycle_distance := 156.0
@export_range(1.0, 100.0, 1.0) var stamina_drain := 24.0
@export_range(1.0, 100.0, 1.0) var stamina_recovery := 30.0
@export_range(0.0, 3.0, 0.05) var stamina_recovery_delay := 0.75

var controllable := true
var activity_arrows_only := false
var activity_walk_axis := 0.0
var facing := 1.0
var previous_position: Vector2
var walk_phase := 0.0
var motion := Motion.IDLE
var motion_progress := 0.0
var brake_entry_speed := 0.0
var turn_from := 1.0
var turn_to := 0.0
var turn_elapsed := 0.0
var turn_entry_velocity := 0.0
var artwork_width_factor := 1.0
var lantern_available := false
var lantern_requested := true
var stamina := MAX_STAMINA
var sprint_exhausted := false
var stamina_cooldown := 0.0
var lantern_offset := Vector2(16.0, -43.0)
var lantern_vel := Vector2.ZERO
var lantern_elapsed := 0.0
var riverbank_visuals := false
var using_proxy := false
const LANTERN_BASE_Y := -43.0
@onready var artwork: AnimatedSprite2D = $Artwork
@onready var carried_lantern: Node2D = $CarriedLantern
@onready var carried_light: PointLight2D = $CarriedLantern/Light
@onready var carried_halo: ColorRect = $CarriedLantern/Halo
@onready var contact_shadow: Sprite2D = $ContactShadow
@onready var step_dust: CPUParticles2D = $StepDust

func _ready() -> void:
	previous_position = position
	artwork.visible = has_frames(&"idle")
	if artwork.visible:
		artwork.play(&"idle")

func _physics_process(delta: float) -> void:
	previous_position = position
	var previous_motion := motion
	var direction := Input.get_axis("move_left", "move_right") if controllable else 0.0
	if controllable and activity_arrows_only:
		direction = clampf(float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)) + activity_walk_axis, -1, 1)
	var sprint_held := Input.is_action_pressed("sprint")
	if sprint_exhausted and not sprint_held and stamina >= REARM_STAMINA:
		sprint_exhausted = false
	var sprint_requested := sprint_held and not sprint_exhausted
	step_horizontal(direction, sprint_requested, delta)
	velocity.y += 1200.0 * delta
	var prev_phase := walk_phase
	move_and_slide()
	var distance := absf(position.x - previous_position.x)
	if motion != Motion.TURN and distance <= 0.001:
		motion = Motion.IDLE
	var enters_walk := motion == Motion.WALK and previous_motion in [Motion.START, Motion.SPRINT_STOP]
	var enters_sprint := motion == Motion.SPRINT and previous_motion == Motion.SPRINT_START
	if (enters_walk or enters_sprint) and artwork.visible and has_frames(MOTION_CLIPS[previous_motion]):
		walk_phase = 0.0
	else:
		var cycle_distance := lerpf(walk_cycle_distance, sprint_cycle_distance, sprint_amount(absf(get_real_velocity().x)))
		walk_phase = fposmod(walk_phase + distance / cycle_distance, 1.0)
	if artwork.visible:
		update_artwork()
	update_lantern_physics(delta)
	update_ground_feedback(previous_motion, prev_phase)
	update_stamina(direction, sprint_requested, delta)

func step_horizontal(direction: float, sprint_requested: bool, delta: float) -> void:
	if not controllable:
		velocity.x = 0.0
		turn_to = 0.0
		motion = Motion.IDLE
		return

	var intent := signf(direction)
	if turn_to != 0.0 and turn_to != intent:
		turn_to = 0.0
	if turn_to == 0.0 and intent != 0.0 and intent != facing:
		turn_from = facing
		turn_to = intent
		turn_entry_velocity = velocity.x
		turn_elapsed = 0.0
	if turn_to != 0.0:
		step_turn(direction * speed, delta)
		return

	if direction == 0.0:
		brake(delta)
		return
	var walking_target := direction * speed
	var target_speed := direction * maxf(speed, sprint_speed) if sprint_requested else walking_target
	var current_speed := absf(velocity.x)
	var rate := acceleration
	if current_speed > absf(target_speed):
		rate = sprint_to_walk_deceleration if current_speed > speed else deceleration
	elif sprint_requested and current_speed >= absf(walking_target):
		rate = sprint_acceleration
	velocity.x = move_toward(velocity.x, target_speed, rate * delta)
	update_forward_motion(target_speed, walking_target)

func brake(delta: float) -> void:
	if motion != Motion.BRAKE and motion != Motion.SPRINT_BRAKE:
		brake_entry_speed = absf(velocity.x)
		motion = Motion.SPRINT_BRAKE if brake_entry_speed > speed + 0.01 else Motion.BRAKE
	var rate := sprint_braking if motion == Motion.SPRINT_BRAKE else deceleration
	velocity.x = move_toward(velocity.x, 0.0, rate * delta)
	motion_progress = 1.0 - absf(velocity.x) / maxf(brake_entry_speed, 1.0)
	if is_zero_approx(velocity.x):
		motion = Motion.IDLE

func step_turn(target_speed: float, delta: float) -> void:
	var pivot_time := turn_duration * TURN_PIVOT
	turn_elapsed = minf(turn_elapsed + delta, turn_duration)
	motion = Motion.TURN
	motion_progress = turn_elapsed / turn_duration
	if turn_elapsed < pivot_time:
		velocity.x = lerpf(turn_entry_velocity, 0.0, turn_elapsed / pivot_time)
	else:
		facing = turn_to
		velocity.x = move_toward(0.0, target_speed, (turn_elapsed - pivot_time) * acceleration)
	if turn_elapsed >= turn_duration:
		turn_to = 0.0
		update_forward_motion(target_speed, target_speed)

func update_forward_motion(target_speed: float, walking_target: float) -> void:
	var current_speed := absf(velocity.x)
	var walking_speed := absf(walking_target)
	if absf(target_speed) > walking_speed and current_speed >= walking_speed:
		motion_progress = clampf((current_speed - walking_speed) / (absf(target_speed) - walking_speed), 0.0, 1.0)
		motion = Motion.SPRINT if is_equal_approx(current_speed, absf(target_speed)) else Motion.SPRINT_START
	elif current_speed > speed:
		motion_progress = 1.0 - sprint_amount(current_speed)
		motion = Motion.SPRINT_STOP
	else:
		motion_progress = clampf(current_speed / walking_speed, 0.0, 1.0)
		motion = Motion.WALK if is_equal_approx(current_speed, walking_speed) else Motion.START

func sprint_amount(horizontal_speed: float) -> float:
	return clampf((horizontal_speed - speed) / maxf(sprint_speed - speed, 1.0), 0.0, 1.0)

func update_stamina(direction: float, sprint_requested: bool, delta: float) -> void:
	if not controllable:
		return
	var sprinting := motion == Motion.SPRINT_START or motion == Motion.SPRINT
	if sprint_requested and sprinting and absf(get_real_velocity().x) > absf(direction) * speed + 0.1:
		stamina = move_toward(stamina, 0.0, stamina_drain * delta)
		stamina_cooldown = stamina_recovery_delay
		if is_zero_approx(stamina):
			sprint_exhausted = true
	else:
		stamina_cooldown = move_toward(stamina_cooldown, 0.0, delta)
		if is_zero_approx(stamina_cooldown):
			stamina = move_toward(stamina, MAX_STAMINA, stamina_recovery * delta)

func reset_stamina() -> void:
	stamina = MAX_STAMINA
	stamina_cooldown = 0.0
	sprint_exhausted = false

func update_artwork() -> void:
	var clip: StringName = MOTION_CLIPS[motion]
	var has_clip := has_frames(clip)
	var authored_turn := motion == Motion.TURN and has_clip
	artwork.flip_h = (turn_from if authored_turn else facing) < 0.0
	var width := turn_width() if motion == Motion.TURN and not authored_turn else 1.0
	if not is_equal_approx(width, artwork_width_factor):
		artwork.scale.x *= width / artwork_width_factor
		artwork_width_factor = width
	if not has_clip:
		var horizontal_speed := absf(get_real_velocity().x)
		if horizontal_speed > speed and has_frames(&"sprint"):
			clip = &"sprint"
		else:
			clip = &"walk" if horizontal_speed > 1.0 and has_frames(&"walk") else &"idle"
	if clip == &"idle":
		if artwork.animation != clip or not artwork.is_playing():
			artwork.play(clip)
		return
	var progress := walk_phase if clip == &"walk" or clip == &"sprint" else motion_progress
	var count := artwork.sprite_frames.get_frame_count(clip)
	var exact_frame := clampf(progress, 0.0, 0.99999) * count
	if artwork.is_playing():
		artwork.pause()
	if artwork.animation != clip:
		artwork.animation = clip
	artwork.set_frame_and_progress(floori(exact_frame), fposmod(exact_frame, 1.0))

func has_frames(clip: StringName) -> bool:
	var frames := artwork.sprite_frames
	return frames != null and frames.has_animation(clip) and frames.get_frame_count(clip) > 0

func turn_width() -> float:
	return 1.0 - 0.25 * sin(PI * motion_progress) if motion == Motion.TURN else 1.0

func update_lantern_physics(delta: float) -> void:
	var horizontal_speed := absf(get_real_velocity().x)
	var pace := clampf(horizontal_speed / maxf(speed, 1.0), 0.0, 1.0)
	var sprint_blend := sprint_amount(horizontal_speed)
	var drag := clampf(-velocity.x * 0.020, -5.0, 5.0)
	var swing := 0.0
	if motion == Motion.BRAKE or motion == Motion.SPRINT_BRAKE:
		var weight := 5.0 if motion == Motion.SPRINT_BRAKE else 2.6
		swing = facing * weight * sin(PI * motion_progress)
	var bob := -absf(sin(walk_phase * TAU)) * pace * lerpf(1.2, 2.5, sprint_blend)
	var target := Vector2(facing * 16.0 + drag + swing, LANTERN_BASE_Y + bob)
	var profile := character_visual if character_visual != null else (PROXY_VISUAL if using_proxy else null)
	if profile != null and artwork.sprite_frames == profile.frames:
		var pose_facing := -1.0 if artwork.flip_h else 1.0
		target = profile.lantern_anchor(artwork.animation, artwork.frame, pose_facing)
		target += Vector2(clampf(drag + swing, -1.9, 1.9), bob * 0.22)
	var accel := (target - lantern_offset) * 145.0 - lantern_vel * 18.0
	lantern_vel += accel * delta
	lantern_offset += lantern_vel * delta
	carried_lantern.position = lantern_offset

func update_ground_feedback(previous_motion: Motion, prev_phase: float) -> void:
	var horizontal_speed := absf(get_real_velocity().x)
	var sprint_blend := sprint_amount(horizontal_speed)
	contact_shadow.scale.x = turn_width() * lerpf(1.0, 1.18, sprint_blend)
	var entered_brake := (motion == Motion.BRAKE or motion == Motion.SPRINT_BRAKE) and previous_motion != motion and brake_entry_speed > 65.0
	var contacts := character_visual.foot_contacts if character_visual != null else PROXY_VISUAL.foot_contacts
	var step_crossed := (prev_phase < contacts.y and walk_phase >= contacts.y) or walk_phase < prev_phase
	var moving_step := (motion == Motion.WALK or motion == Motion.SPRINT) and step_crossed
	var walking := motion == Motion.SPRINT or (riverbank_visuals and motion == Motion.WALK)
	var step := walking and step_crossed
	if entered_brake:
		footstep.emit(&"brake")
	elif moving_step:
		footstep.emit(&"sprint" if motion == Motion.SPRINT else &"walk")
	if entered_brake or step:
		step_dust.direction = Vector2(-facing, -0.45)
		step_dust.amount = 6 if motion == Motion.SPRINT_BRAKE else (2 if motion == Motion.WALK else 4)
		step_dust.restart()
		step_dust.emitting = true

func use_riverbank_visuals(enabled: bool) -> void:
	riverbank_visuals = enabled
	var active_profile := character_visual
	if enabled and active_profile == null and (artwork.sprite_frames == null or using_proxy):
		active_profile = PROXY_VISUAL
	if active_profile != null and active_profile.frames != null:
		artwork.sprite_frames = active_profile.frames
		artwork.centered = false
		artwork.offset = -active_profile.foot_anchor
		artwork.scale = Vector2.ONE / active_profile.source_density
		artwork_width_factor = 1.0
		using_proxy = active_profile == PROXY_VISUAL
		artwork.visible = true
		update_artwork()
	elif using_proxy:
		if artwork.sprite_frames == PROXY_VISUAL.frames:
			artwork.sprite_frames = null
			artwork.visible = false
		using_proxy = false
	artwork.light_mask = 3 if enabled else 1
	step_dust.lifetime = 0.24 if enabled else 0.36
	carried_light.texture_scale = 1.64 if enabled else 2.15
	carried_light.range_item_cull_mask = 1
	carried_light.color = Color("#ffb665") if enabled else Color(1, 0.68, 0.34)
	if not carried_halo.material.resource_local_to_scene:
		carried_halo.material = carried_halo.material.duplicate()
		carried_halo.material.resource_local_to_scene = true

func _process(delta: float) -> void:
	lantern_elapsed += delta
	if carried_lantern.visible:
		var flicker := sin(lantern_elapsed * 4.3) * 0.028 + sin(lantern_elapsed * 8.1) * 0.012
		carried_light.energy = (0.66 if riverbank_visuals else 1.08) + flicker
		var halo_mat := carried_halo.material as ShaderMaterial
		if halo_mat != null:
			halo_mat.set_shader_parameter("intensity", (0.18 if riverbank_visuals else 0.38) + flicker * 0.55)
	if not artwork.visible:
		queue_redraw()

func teleport_to(destination: Vector2) -> void:
	position = destination
	previous_position = destination
	velocity = Vector2.ZERO
	motion = Motion.IDLE
	motion_progress = 0.0
	turn_to = 0.0
	walk_phase = 0.0
	lantern_offset = Vector2(facing * 16.0, LANTERN_BASE_Y)
	lantern_vel = Vector2.ZERO
	carried_lantern.position = lantern_offset
	reset_physics_interpolation()

func get_render_position() -> Vector2:
	return previous_position.lerp(position, Engine.get_physics_interpolation_fraction())

func set_lantern_available(available: bool) -> void:
	lantern_available = available
	carried_lantern.visible = lantern_available and lantern_requested

func toggle_lantern() -> bool:
	lantern_requested = not lantern_requested
	set_lantern_available(lantern_available)
	return carried_lantern.visible

func _draw() -> void:
	if artwork.visible:
		return
	var stride := sin(walk_phase * TAU)
	var horizontal_speed := absf(get_real_velocity().x)
	var pace := clampf(horizontal_speed / maxf(speed, 1.0), 0.0, 1.0)
	var sprint_blend := sprint_amount(horizontal_speed)
	var step := stride * lerpf(6.0, 10.0, sprint_blend) * pace
	var foot_lift := lerpf(4.0, 8.0, sprint_blend) * pace
	var near_foot := maxf(0.0, stride) * foot_lift
	var far_foot := maxf(0.0, -stride) * foot_lift
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(turn_width(), 1.0))
	draw_rect(Rect2(-10, -2, 20, 2), Color("171d28"))
	draw_rect(Rect2(-7 + step, -29, 6, 27 - near_foot), Color("253143"))
	draw_rect(Rect2(1 - step, -29, 6, 27 - far_foot), Color("334154"))
	draw_rect(Rect2(-8 + step, -4 - near_foot, 8, 4), Color("242735"))
	draw_rect(Rect2(-step, -4 - far_foot, 8, 4), Color("293b43"))
	var lean := facing * sprint_blend * 6.0
	if motion == Motion.START:
		lean += facing * 3.0 * (1.0 - motion_progress)
	elif motion == Motion.SPRINT_START:
		lean += facing * 2.0 * sin(PI * motion_progress)
	elif motion == Motion.BRAKE or motion == Motion.SPRINT_STOP or motion == Motion.SPRINT_BRAKE:
		var weight := 6.0 if motion == Motion.SPRINT_BRAKE else 3.0
		lean -= facing * weight * sin(PI * motion_progress)
	var bounce := -absf(stride) * pace * lerpf(2.0, 4.0, sprint_blend)
	draw_set_transform(Vector2(lean, bounce), 0.0, Vector2(turn_width(), 1.0))
	draw_rect(Rect2(-9, -55, 18, 8), Color("376469"))
	draw_rect(Rect2(-8, -49, 16, 23), Color("376469"))
	draw_rect(Rect2(-6, -48, 11, 17), Color("659291"))
	draw_rect(Rect2(-8, -30, 16, 3), Color("293b43"))
	draw_rect(Rect2(-5, -66, 10, 10), Color("e6c79c"))
	draw_rect(Rect2(-6, -SceneScale.PLAYER_HEIGHT, 12, 4), Color("242735"))
	draw_rect(Rect2(-8, -57, 16, 4), Color("dfad63"))
	var bag_x := -facing * (SceneScale.PLAYER_WIDTH * 0.5 - 2.0)
	draw_rect(Rect2(bag_x - 2, -44, 4, 14), Color("b37845"))
	draw_rect(Rect2(facing * 4 - 1, -63, 2, 2), Color("263143"))
