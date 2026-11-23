extends Node2D

@export var speed: float = 112.0
var seated := false
var enabled := true
var walking := false
var facing := 1.0
var gait := 0.0

func _process(delta: float) -> void:
	var direction := 0.0
	if enabled and not seated:
		direction = Input.get_axis("ui_left", "ui_right")
		if Input.is_physical_key_pressed(KEY_A):
			direction -= 1.0
		if Input.is_physical_key_pressed(KEY_D):
			direction += 1.0
		direction = clampf(direction, -1.0, 1.0)
	var previous_x := position.x
	position.x = clampf(position.x + direction * speed * delta, 446.0, 1200.0)
	walking = not is_equal_approx(previous_x, position.x)
	if direction != 0.0:
		facing = signf(direction)
	if walking:
		gait += delta * 9.0
	queue_redraw()

func block(rect: Rect2, color: String) -> void:
	draw_rect(rect, Color(color))

func _draw() -> void:
	draw_ellipse_shadow()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	var step := float([0, 2, 4, 2, 0, -2, -4, -2][int(gait) % 8]) if walking else 0.0
	var bob := -1.0 if walking and int(gait) % 4 == 2 else 0.0
	if seated:
		block(Rect2(-5, -17, 13, 5), "333b42")
		block(Rect2(4, -14, 4, 13), "424b50")
		block(Rect2(4, -3, 8, 3), "222b34")
	else:
		block(Rect2(-5 + step, -15, 4, 13), "36424b")
		block(Rect2(2 - step, -15, 4, 13), "48545a")
		block(Rect2(-6 + step, -3, 7, 3), "242d36")
		block(Rect2(1 - step, -3, 8, 3), "242d36")
	draw_set_transform(Vector2(0, bob), 0.0, Vector2(facing, 1.0))
	block(Rect2(-6, -33, 12, 18), "526a71")
	block(Rect2(-3, -32, 8, 17), "81908b")
	block(Rect2(-6, -22, 12, 3), "384c56")
	block(Rect2(-7, -16, 14, 3), "495d65")
	block(Rect2(-8, -33, 7, 12), "3d515d")
	block(Rect2(-7, -32, 2, 9), "68797c")
	block(Rect2(3, -30, 4, 12), "6d7d7b")
	block(Rect2(4, -20, 3, 3), "c09b79")
	block(Rect2(-5, -43, 10, 10), "c4a784")
	block(Rect2(4, -40, 3, 4), "d3b08c")
	block(Rect2(-6, -45, 11, 5), "303d46")
	block(Rect2(-6, -41, 3, 6), "303d46")
	block(Rect2(-4, -44, 6, 1), "57646a")
	block(Rect2(4, -40, 1, 2), "26353e")
	block(Rect2(-6, -35, 12, 4), "bb905b")
	block(Rect2(-9, -33, 4, 9), "a67a4c")
	block(Rect2(-9, -32, 2, 6), "d1ab6d")
	block(Rect2(-8, -24, 6, 8), "756049")
	block(Rect2(-7, -23, 4, 2), "a38b67")
	draw_set_transform(Vector2.ZERO)

func draw_ellipse_shadow() -> void:
	var points := PackedVector2Array()
	for index in range(16):
		var angle := TAU * index / 16.0
		points.append(Vector2(cos(angle) * 12.0, sin(angle) * 2.0))
	draw_colored_polygon(points, Color(0.08, 0.12, 0.15, 0.32))
