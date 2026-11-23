extends Node2D

const VIEW_SIZE := Vector2i(1280, 720)
const RETURN_SCENE := "res://scenes/main/main.tscn"
var elapsed := 0.0
var effects_enabled := true
var clean_view := false
var previous_size: Vector2i
var previous_aspect: int
var current_notice := ""
var notice_time := 0.0

@onready var backdrop: Sprite2D = $Backdrop
@onready var traveler: Node2D = $Traveler
@onready var hud: Control = $UI/HUD
@onready var prompt: Label = $UI/HUD/Prompt
@onready var note: Label = $UI/HUD/Notice

func _ready() -> void:
	previous_size = get_window().content_scale_size
	previous_aspect = get_window().content_scale_aspect
	get_window().content_scale_size = VIEW_SIZE
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var image_size := backdrop.texture.get_size()
	backdrop.scale = Vector2(1280.0 / image_size.x, 720.0 / image_size.y)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC"])
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 16
	hud.theme = theme
	$UI/HUD/PrototypeButton.pressed.connect(return_to_prototype)
	update_prompt()

func _exit_tree() -> void:
	get_window().content_scale_size = previous_size
	get_window().content_scale_aspect = previous_aspect

func _process(delta: float) -> void:
	if effects_enabled:
		elapsed += delta
	var shader := backdrop.material as ShaderMaterial
	shader.set_shader_parameter("phase", elapsed)
	shader.set_shader_parameter("effects_enabled", effects_enabled)
	hud.visible = not clean_view
	notice_time = maxf(0.0, notice_time - delta)
	note.visible = notice_time > 0.0
	note.text = current_notice
	update_prompt()

func update_prompt() -> void:
	if traveler.seated:
		prompt.text = "E 起身 · 静坐看一会儿河岸"
	elif absf(traveler.position.x - 740.0) < 62.0:
		prompt.text = "E 在长椅坐下"
	elif absf(traveler.position.x - 1015.0) < 70.0:
		prompt.text = "E 驻足看灯"
	else:
		prompt.text = "沿河走走，或到长椅与灯景旁停留"

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	match event.physical_keycode:
		KEY_ESCAPE, KEY_F8:
			return_to_prototype()
		KEY_H:
			clean_view = not clean_view
		KEY_SPACE:
			effects_enabled = not effects_enabled
			show_notice("水面动态已开启" if effects_enabled else "水面动态已暂停")
		KEY_F11:
			get_window().mode = Window.MODE_WINDOWED if get_window().mode != Window.MODE_WINDOWED else Window.MODE_FULLSCREEN
		KEY_E:
			interact()

func return_to_prototype() -> void:
	var error := get_tree().change_scene_to_file(RETURN_SCENE)
	if error != OK:
		show_notice("返回失败，请重试。")

func interact() -> void:
	if traveler.seated:
		traveler.seated = false
		traveler.position.y = 458.0
	elif absf(traveler.position.x - 740.0) < 62.0:
		traveler.position = Vector2(740, 453)
		traveler.seated = true
	elif absf(traveler.position.x - 1015.0) < 70.0:
		show_notice("灯火映在水上，河岸的生活仍在继续。")
	update_prompt()

func show_notice(text: String) -> void:
	current_notice = text
	notice_time = 4.0
