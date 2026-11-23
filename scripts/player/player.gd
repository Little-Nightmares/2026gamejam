extends CharacterBody2D
@export var speed: float = 160.0
var controllable := true
var facing := 1.0
@onready var artwork: AnimatedSprite2D = $Artwork

func _ready() -> void:
	var frames := artwork.sprite_frames
	artwork.visible = frames != null and frames.has_animation(&"idle") and frames.get_frame_count(&"idle") > 0
	if artwork.visible:
		artwork.play(&"idle")

func _physics_process(delta: float) -> void:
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
	else:
		queue_redraw()

func _draw() -> void:
	if artwork.visible:
		return
	var step := roundf(sin(Time.get_ticks_msec() * 0.018) * 3.0) if absf(velocity.x) > 1 else 0.0
	draw_rect(Rect2(-9, -2, 18, 2), Color("171d28"))
	draw_rect(Rect2(-6 + step, -8, 4, 8), Color("253143"))
	draw_rect(Rect2(2 - step, -8, 4, 8), Color("334154"))
	draw_rect(Rect2(-8, -25, 16, 18), Color("376469"))
	draw_rect(Rect2(-6, -21, 11, 13), Color("659291"))
	draw_rect(Rect2(-8, -13, 16, 3), Color("293b43"))
	draw_rect(Rect2(-5, -33, 10, 10), Color("e6c79c"))
	draw_rect(Rect2(-6, -35, 11, 5), Color("242735"))
	draw_rect(Rect2(-8, -26, 16, 4), Color("dfad63"))
	draw_rect(Rect2(-facing * 5 - 1, -25, 3, 9), Color("b37845"))
	draw_rect(Rect2(facing * 4 - 1, -29, 2, 2), Color("263143"))
