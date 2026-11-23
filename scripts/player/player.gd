extends CharacterBody2D
const SceneScale = preload("res://scripts/world/scene_scale.gd")

@export var speed: float = 160.0
var controllable := true
var facing := 1.0
var previous_position: Vector2
var walk_phase := 0.0
@onready var artwork: AnimatedSprite2D = $Artwork

func _ready() -> void:
	previous_position = position
	var frames := artwork.sprite_frames
	artwork.visible = frames != null and frames.has_animation(&"idle") and frames.get_frame_count(&"idle") > 0
	if artwork.visible:
		artwork.play(&"idle")

func _physics_process(delta: float) -> void:
	previous_position = position
	var direction := Input.get_axis("move_left", "move_right") if controllable else 0.0
	velocity.x = direction * speed
	velocity.y += 1200.0 * delta
	if direction != 0.0:
		facing = signf(direction)
	move_and_slide()
	if artwork.visible:
		artwork.flip_h = facing < 0.0
		var moving := absf(get_real_velocity().x) > 1.0
		var has_walk := artwork.sprite_frames.has_animation(&"walk") and artwork.sprite_frames.get_frame_count(&"walk") > 0
		artwork.play(&"walk" if moving and has_walk else &"idle")

func _process(delta: float) -> void:
	if not artwork.visible:
		walk_phase = fposmod(walk_phase + absf(get_real_velocity().x) * 0.1125 * delta, TAU)
		queue_redraw()

func teleport_to(destination: Vector2) -> void:
	position = destination
	previous_position = destination
	velocity = Vector2.ZERO
	reset_physics_interpolation()

func get_render_position() -> Vector2:
	return previous_position.lerp(position, Engine.get_physics_interpolation_fraction())

func _draw() -> void:
	if artwork.visible:
		return
	var step := sin(walk_phase) * 4.0 if absf(get_real_velocity().x) > 1.0 else 0.0
	draw_rect(Rect2(-10, -2, 20, 2), Color("171d28"))
	draw_rect(Rect2(-7 + step, -29, 6, 27), Color("253143"))
	draw_rect(Rect2(1 - step, -29, 6, 27), Color("334154"))
	draw_rect(Rect2(-8 + step, -4, 8, 4), Color("242735"))
	draw_rect(Rect2(-step, -4, 8, 4), Color("293b43"))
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
