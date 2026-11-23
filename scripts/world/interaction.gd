extends Node2D
@export var entity_id: String = ""
@export var prompt: String = "交谈"
@export var action_id: String = ""
@export var target_map: String = ""
@export var target_spawn: String = "entry"
@export var kind: String = "person"
@export var tint: Color = Color("d6bc8d")

func _draw() -> void:
	if kind == "person":
		draw_rect(Rect2(-6, -31, 12, 11), tint.lightened(0.2))
		draw_rect(Rect2(-8, -20, 16, 17), tint)
		draw_rect(Rect2(-6, -3, 4, 3), Color("273038"))
		draw_rect(Rect2(2, -3, 4, 3), Color("273038"))
	elif kind == "door":
		draw_rect(Rect2(-15, -46, 30, 46), Color("151e2b"))
		draw_rect(Rect2(-17, -48, 34, 3), tint)
	elif kind == "gate":
		draw_rect(Rect2(-20, -54, 40, 54), Color("434851"))
		for x in range(-16, 20, 8):
			draw_rect(Rect2(x, -50, 3, 46), tint)
	else:
		draw_rect(Rect2(-16, -12, 32, 5), tint)
		draw_rect(Rect2(-12, -7, 3, 7), tint)
		draw_rect(Rect2(9, -7, 3, 7), tint)
