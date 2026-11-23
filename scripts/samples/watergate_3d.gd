extends Node3D

var previous_size: Vector2i
var alternate_angle := false
@onready var camera: Camera3D = $Stage/Camera3D
@onready var traveler: Node3D = $Stage/Traveler

func _ready() -> void:
	previous_size = get_window().content_scale_size
	get_window().content_scale_size = Vector2i(1280, 720)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC"])
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 17
	$UI/Controls.theme = theme
	$UI/Controls/Prototype.pressed.connect(open_scene.bind("res://scenes/main/main.tscn"))
	$UI/Controls/Reference.pressed.connect(open_scene.bind("res://scenes/samples/watergate_shot.tscn"))
	$UI/Controls/Angle.pressed.connect(toggle_angle)

func _exit_tree() -> void:
	get_window().content_scale_size = previous_size

func _process(delta: float) -> void:
	var direction := Input.get_axis("ui_left", "ui_right")
	if Input.is_physical_key_pressed(KEY_A):
		direction -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		direction += 1.0
	traveler.position.x = clampf(traveler.position.x + clampf(direction, -1, 1) * delta * 3.0, -12, 12)

func toggle_angle() -> void:
	alternate_angle = not alternate_angle
	camera.position = Vector3(14, 11, 23) if alternate_angle else Vector3(0, 7.4, 25)
	camera.look_at(Vector3(0, 2.1, 0))

func open_scene(path: String) -> void:
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("Could not open scene: " + path)

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_TAB:
			toggle_angle()
		KEY_ESCAPE:
			open_scene("res://scenes/main/main.tscn")
		KEY_2:
			open_scene("res://scenes/samples/watergate_shot.tscn")
