extends Control

signal advanced
signal voice_blip(who: String)
signal ui_cue_requested(id: String)

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const TRANSITION_SHADER := preload("res://shaders/ui/ink_transition.gdshader")
# Each clip carries its frame positions at 0, 1/3, 2/3 and full phase time.
const INK_COVERS := [
	[preload("res://art/ui/ink_transition_cover.png"), Vector4(-1.9, 5.4, 13.5, 22.0)],
	[preload("res://art/ui/ink_transition_cover_2.png"), Vector4(-1.9, 4.0, 11.2, 20.5)],
	[preload("res://art/ui/ink_transition_cover_3.png"), Vector4(-1.9, 5.8, 13.2, 22.0)],
]
const INK_REVEALS := [
	[preload("res://art/ui/ink_transition_reveal.png"), Vector4(0.3, 5.3, 11.8, 19.5)],
	[preload("res://art/ui/ink_transition_reveal_2.png"), Vector4(0.0, 6.8, 11.8, 23.8)],
	[preload("res://art/ui/ink_transition_reveal_3.png"), Vector4(1.0, 8.7, 16.7, 23.0)],
]
const INK_COVER_SECONDS := 0.72
const INK_REVEAL_SECONDS := 0.81

var options: Array = []
@onready var location: Label = $Location
@onready var objective: Label = $Objective
var objective_arrow: Label
var quickref:PanelContainer
var _pin_button:Button
var _pin_left:=0.0
const QUICKREF_LINES:=[["A / D  ·  ← / →","沿街行走"],["E","交谈、进门或换层"],["I   /   J","随身行囊  /  永昌刻痕簿"],["暖金菱形  /  淡青点","主线目标  /  可选活动"]]
@onready var rule: ColorRect = $Rule
@onready var prompt_box: PanelContainer = $PromptBox
@onready var prompt_bg: ColorRect = $PromptBox/PromptBackdrop
@onready var prompt: Label = $PromptBox/Pad/Prompt
@onready var message_box: PanelContainer = $MessageBox
@onready var message_bg: ColorRect = $MessageBox/MessageBackdrop
@onready var message: Label = $MessageBox/Pad/Message
@onready var bubble_box: PanelContainer = $BubbleBox
@onready var bubble_bg: ColorRect = $BubbleBox/BubbleBackdrop
@onready var bubble: Label = $BubbleBox/Pad/Bubble
@onready var menu_hint: Label = $MenuHint
@onready var panel: PanelContainer = $Dialogue
@onready var dialogue_bg: ColorRect = $Dialogue/DialogueBackdrop
@onready var speaker: Label = $Dialogue/Pad/Column/HeaderRow/Header
@onready var body: RichTextLabel = $Dialogue/Pad/Column/Body
@onready var choices: HBoxContainer = $Dialogue/Pad/Column/Choices
@onready var next_hint: Label = $Dialogue/Pad/Column/Next
@onready var transition_veil: ColorRect = $TransitionVeil

var toast_time: float = 0.0
var _dialogue_mat: ShaderMaterial
var _bubble_mat: ShaderMaterial
var _prompt_mat: ShaderMaterial
var _message_mat: ShaderMaterial
var _transition_mat: ShaderMaterial
var _last_prompt: String = ""
var _last_bubble: String = ""
var _cover_order: Array[int] = []
var _reveal_order: Array[int] = []
var _last_cover_idx: int = -1
var _last_reveal_idx: int = -1
var _seed_counter: float = 1.0
var _dialogue_tween: Tween
var _bubble_ink: Tween
var _bubble_fade: Tween
var _bubble_target := Vector2.ZERO
var _bubble_closing := false
var _dialogue_rest := Vector2.ZERO
var _panel_open: Tween
var _guides: Dictionary = {}
var _guide_targets: Dictionary = {}
var _focus_id := 0
var _guide_clock := 0.0
var _guide_pause_fade: Tween
var _guide_visibility := 1.0
var _prompt_tween: Tween
var _message_tween: Tween
var typing := false
var _typing_clock := 0.0
var _voice_count := 0
var _voice_interval := 2
var _spoken_mask: Array[bool] = []
var title_card: Control
var title_main: Label
var title_sub: Label
var title_active := false
var _chapter_title_tween: Tween
var _ink_transition_tween: Tween
var _skip_opening := false
var _light_flash: ColorRect
var _light_tween: Tween
# Tests may explicitly exercise real timing even with the headless driver.
var instant_narrative := DisplayServer.get_name() == "headless"

func _ready() -> void:
	theme = UiTheme.create_theme()
	UiTheme.style_label(location, UiTheme.COLOR_GOLD, 15)
	UiTheme.style_label(objective, UiTheme.COLOR_IVORY, 14)
	objective_arrow = Label.new()
	objective_arrow.position = Vector2(28, 80)
	objective_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(objective_arrow, UiTheme.COLOR_GOLD, 12)
	objective_arrow.hide()
	_pin_button=Button.new()
	_pin_button.text="指引"
	_pin_button.position=Vector2(28,106)
	_pin_button.focus_mode=Control.FOCUS_NONE
	_pin_button.pressed.connect(func():_pin_left=6.0)
	add_child(_pin_button)
	add_child(objective_arrow)
	UiTheme.style_label(prompt, UiTheme.COLOR_IVORY, 14)
	UiTheme.style_label(message, UiTheme.COLOR_IVORY, 15)
	UiTheme.style_label(bubble, UiTheme.COLOR_IVORY, 15)
	UiTheme.style_label(menu_hint, UiTheme.COLOR_MUTED, 12)
	UiTheme.style_label(speaker, UiTheme.COLOR_GOLD, 16)
	body.add_theme_color_override("default_color", UiTheme.COLOR_IVORY)
	body.add_theme_font_size_override("normal_font_size", 17)
	UiTheme.style_label(next_hint, UiTheme.COLOR_MUTED, 12)

	# Attach organic ink-wash splatter materials (full-bleed behind MarginContainer padding)
	_dialogue_mat = UiTheme.create_ink_material(Vector2(5.0, 1.0), 0.90, 1.3, Vector2(0.18, 0.5))
	dialogue_bg.material = _dialogue_mat

	_bubble_mat = UiTheme.create_ink_material(Vector2(4.2, 1.0), 0.85, 2.7, Vector2(0.5, 0.72))
	bubble_bg.material = _bubble_mat

	_prompt_mat = UiTheme.create_ink_material(Vector2(3.8, 1.0), 0.84, 4.1, Vector2(0.5, 0.5))
	prompt_bg.material = _prompt_mat

	_message_mat = UiTheme.create_ink_material(Vector2(5.2, 1.0), 0.86, 5.9, Vector2(0.5, 0.5))
	message_bg.material = _message_mat

	_transition_mat = ShaderMaterial.new()
	_transition_mat.shader = TRANSITION_SHADER
	_transition_mat.set_shader_parameter("progress", 0.0)
	_transition_mat.set_shader_parameter("cover_sheet", INK_COVERS[0][0])
	_transition_mat.set_shader_parameter("reveal_sheet", INK_REVEALS[0][0])
	transition_veil.material = _transition_mat
	transition_veil.z_index = 20
	transition_veil.hide()
	_dialogue_rest = panel.position
	_build_title_card()

func _next_ink_variant(order: Array[int], count: int, last: int) -> int:
	if order.is_empty():
		for index in range(count):
			order.append(index)
		order.shuffle()
		if count > 1 and order.back() == last:
			order[-1] = order[0]
			order[0] = last
	return order.pop_back()

func cover_with_ink() -> void:
	_last_cover_idx = _next_ink_variant(_cover_order, INK_COVERS.size(), _last_cover_idx)
	_last_reveal_idx = _next_ink_variant(_reveal_order, INK_REVEALS.size(), _last_reveal_idx)
	var cover: Array = INK_COVERS[_last_cover_idx]
	var reveal: Array = INK_REVEALS[_last_reveal_idx]
	_transition_mat.set_shader_parameter("cover_sheet", cover[0])
	_transition_mat.set_shader_parameter("reveal_sheet", reveal[0])
	_transition_mat.set_shader_parameter("cover_frames", cover[1])
	_transition_mat.set_shader_parameter("reveal_frames", reveal[1])
	_transition_mat.set_shader_parameter("flow_seed", Vector2(randf_range(2.0, 94.0), randf_range(2.0, 94.0)))
	_transition_mat.set_shader_parameter("flip_uv", Vector2(randi_range(0, 1), randi_range(0, 1)))
	transition_veil.show()
	await _ink_sweep(0.0, 1.0, INK_COVER_SECONDS)

func reveal_from_ink() -> void:
	await _ink_sweep(1.0, 2.0, INK_REVEAL_SECONDS)
	transition_veil.hide()

func _ink_sweep(from: float, to: float, duration: float) -> void:
	_set_ink_progress(from)
	var seconds := 0.02 if DisplayServer.get_name() == "headless" else duration
	_ink_transition_tween = create_tween()
	if _skip_opening:_ink_transition_tween.set_speed_scale(80.0)
	_ink_transition_tween.tween_method(_set_ink_progress, from, to, seconds)
	await _ink_transition_tween.finished

func _set_ink_progress(value: float) -> void:
	_transition_mat.set_shader_parameter("progress", value)

func _next_seed() -> float:
	_seed_counter += 1.37
	return _seed_counter

func _process(delta: float) -> void:
	_tick_text(delta)
	_tick_guides(delta)
	_pin_left=maxf(0.0,_pin_left-delta)
	if bubble_box.visible:
		bubble_box.position = bubble_box.position.lerp(_bubble_target, 1.0 - exp(-delta * 17.0))
		_bubble_mat.set_shader_parameter("ink_color", Color(UiTheme.COLOR_INK, 0.85 * bubble_box.modulate.a))
	toast_time -= delta
	var show_msg := toast_time > 0.0 and message.text != ""
	message_box.visible = show_msg
	rule.visible = objective.visible

	# Sync interaction prompt pill with ink-wash bloom (auto-hide during focused dialogue)
	var has_prompt := prompt.text != "" and not panel.visible and not title_active and _focus_id == 0
	if has_prompt:
		if not prompt_box.visible or prompt.text != _last_prompt:
			prompt_box.show()
			prompt_box.reset_size()
			var min_sz := prompt_box.get_combined_minimum_size()
			var w := maxf(188.0, min_sz.x)
			prompt_box.size = Vector2(w, maxf(40.0, min_sz.y))
			prompt_box.position = Vector2(480.0 - w * 0.5, 306.0)
			if _prompt_tween:
				_prompt_tween.kill()
			_prompt_tween = UiTheme.play_ink_reveal(self, _prompt_mat, 0.28, _next_seed())
			_last_prompt = prompt.text
	else:
		prompt_box.hide()
		_last_prompt = ""

func notify(text: String) -> void:
	message.text = text
	toast_time = 4.0
	message_box.show()
	if _message_tween:
		_message_tween.kill()
	_message_tween = UiTheme.play_ink_reveal(self, _message_mat, 0.36, _next_seed())

func set_world_guides(targets: Dictionary, focus_id: int) -> void:
	_guide_targets = targets
	_focus_id = focus_id

func clear_world_guides() -> void:
	if _guide_pause_fade:
		_guide_pause_fade.kill()
	_guides.clear()
	_guide_visibility = 1.0
	set_world_guides({}, 0)
	queue_redraw()

func confirm_world_guide(id: int) -> void:
	if _guides.has(id):
		_guides[id].flash = 0.12
		queue_redraw()

func fade_guides_for_pause() -> void:
	set_world_guides({}, 0)
	if _guide_pause_fade:
		_guide_pause_fade.kill()
	_guide_pause_fade = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_guide_pause_fade.tween_method(func(alpha: float):
		_guide_visibility = alpha
		queue_redraw()
	, _guide_visibility, 0.0, 0.18)
	_guide_pause_fade.tween_callback(func():
		if _guide_targets.is_empty():
			_guides.clear()
		_guide_visibility = 1.0
		queue_redraw()
	)

func _tick_guides(delta: float) -> void:
	_guide_clock += delta
	if _guides.is_empty() and _guide_targets.is_empty():
		return
	for id in _guide_targets:
		if not _guides.has(id):
			_guides[id] = {"alpha": 0.0, "open": 0.0, "flash": 0.0, "data": _guide_targets[id]}
		_guides[id].data = _guide_targets[id]
	for id in _guides.keys():
		var item: Dictionary = _guides[id]
		var shown := _guide_targets.has(id)
		var wanted: float = item.data.alpha if shown else 0.0
		item.flash = maxf(0.0, item.flash - delta)
		if item.flash > 0.0:
			wanted = maxf(wanted, 0.85)
		item.alpha = move_toward(item.alpha, wanted, delta / 0.17)
		var expanded: bool = (shown and item.data.focus) or item.flash > 0.0
		item.open = move_toward(item.open, 1.0 if expanded else 0.0, delta / 0.16)
		if not shown and item.alpha <= 0.0:
			_guides.erase(id)
	queue_redraw()

const OPENING_INK := preload("res://art/cosart/night_watch_ui/ui_ink_wash_left.png")
var _location_ink := 0.0
var _control_ink := 0.0
var _landmark_text := ""
var _landmark_tween: Tween

func show_opening_location() -> void:
	_location_ink = 0.0
	_control_ink = 0.0
	queue_redraw()

func update_opening_location(age:float) -> void:
	_location_ink = smoothstep(0.0,0.35,age)*(1.0-smoothstep(1.95,2.6,age))
	queue_redraw()

func hide_opening_location() -> void:
	_location_ink = 0.0
	queue_redraw()

func set_opening_controls(active:bool,walk_time:float,delta:float) -> void:
	var goal := (1.0-smoothstep(1.12,1.5,walk_time)) if active else 0.0
	_control_ink = move_toward(_control_ink,goal,delta*(4.0 if active else 15.0))
	if walk_time>=1.5 or not active: _control_ink = 0.0
	queue_redraw()

func clear_opening_landmark() -> void:
	if _landmark_tween: _landmark_tween.kill()
	_set_landmark_ink(0.0)

func show_opening_landmark(title:String) -> void:
	if _landmark_tween: _landmark_tween.kill()
	_landmark_text = "·  "+title+"  ·"
	_landmark_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_landmark_tween.tween_method(_set_landmark_ink,0.0,1.0,0.32)
	_landmark_tween.tween_interval(1.45)
	_landmark_tween.tween_method(_set_landmark_ink,1.0,0.0,0.43)

var _landmark_ink := 0.0

func _set_landmark_ink(value:float) -> void:
	_landmark_ink = value
	queue_redraw()

func _draw_opening_captions() -> void:
	var font := theme.default_font
	if _location_ink>0.0:
		var ink:=_location_ink
		draw_texture_rect(OPENING_INK,Rect2(22,90,370,68),false,Color(0.13,0.16,0.19,0.72*ink))
		draw_string(font,Vector2(34,122),"明 · 嘉靖三十八年",HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color("f5dfbc",ink))
		draw_string(font,Vector2(36,145),"温州 · 永昌堡外",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("dfc592",ink))
		draw_line(Vector2(36,152),Vector2(230,152),Color("b69869",0.62*ink))
	if _control_ink>0.0:
		var at:=Vector2(31,get_viewport_rect().size.y-74)
		draw_texture_rect(OPENING_INK,Rect2(at-Vector2(10,20),Vector2(327,32)),false,Color(0.15,0.18,0.20,0.89*_control_ink))
		draw_string(font,at,"A / D 行走 · E 交谈",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("efdfc3",_control_ink))
	if _landmark_ink>0.0:
		var width:=font.get_string_size(_landmark_text,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
		var at:=Vector2((get_viewport_rect().size.x-width)*0.5,53)
		draw_texture_rect(OPENING_INK,Rect2(at-Vector2(34,29),Vector2(width+68,42)),false,Color(0.11,0.15,0.17,0.78*_landmark_ink))
		draw_string(font,at,_landmark_text,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("efdaac",_landmark_ink))

func _draw() -> void:
	_draw_opening_captions()
	for id in _guides:
		var item: Dictionary = _guides[id]
		if item.open < 0.01:
			_draw_world_guide(item, int(id))
	for id in _guides:
		var item: Dictionary = _guides[id]
		if item.open >= 0.01:
			_draw_world_guide(item, int(id))

func _draw_world_guide(item: Dictionary, id: int) -> void:
	var info: Dictionary = item.data
	var at: Vector2 = info.at
	var tint := Color("eace94") if info.kind == 0 else (Color("c5e5e8") if info.kind == 1 else Color("9ed6cc"))
	var breath := 0.87 + 0.13 * sin(_guide_clock * 3.2 + float(id % 17) * 0.5)
	var strength: float = item.alpha * breath * _guide_visibility
	var expanded := smoothstep(0.0, 1.0, item.open)
	var mark_alpha := strength * (1.0 - 0.46 * expanded)
	var radius := 2.25 if info.kind == 2 else (5.5 if info.kind==0 and _pin_left>0.0 else 3.6)
	draw_circle(at, radius + 3.0, Color(tint, mark_alpha * 0.12), true, -1.0, true)
	if info.kind == 2:
		draw_circle(at, radius, Color(tint, mark_alpha * 0.72), true, -1.0, true)
	else:
		var points := PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius, 0),
			at + Vector2(0, radius), at - Vector2(radius, 0), at + Vector2(0, -radius)])
		draw_polyline(points, Color(tint, mark_alpha), 1.25, true)
		if info.kind == 1:
			draw_line(at + Vector2(0, radius + 2.0), at + Vector2(0, radius + 5.0), Color(tint, mark_alpha), 1.0, true)

	if expanded <= 0.01:
		return
	var font := theme.default_font
	var title: String = info.label
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 49.0
	var left := clampf(at.x - width * 0.5, 22.0, size.x - 22.0 - width)
	var box := Rect2(left, at.y - 26.0 - expanded * 9.0, width, 28.0)
	if bubble_box.visible and bubble_box.modulate.a > 0.2 and bubble_box.get_rect().intersects(box.grow(4.0)):
		box.position.y = maxf(64.0, bubble_box.position.y - 33.0)
	var alpha: float = expanded * item.alpha * _guide_visibility
	var lit := clampf(item.flash / 0.12, 0.0, 1.0)
	var stem_tip := Vector2(at.x, minf(box.end.y + 15.0, at.y))
	draw_line(Vector2(at.x, box.end.y), stem_tip, Color(tint, alpha * 0.45), 1.0, true)
	draw_rect(box, Color(0.032, 0.046, 0.058, alpha * 0.88))
	draw_rect(box, Color(tint, alpha * (0.34 + lit * 0.48)), false, 1.0)
	var key := Rect2(box.position + Vector2(6, 5), Vector2(21, 18))
	draw_rect(key, Color(0.82, 0.65, 0.37, alpha * (0.22 + lit * 0.28)))
	draw_rect(key, Color(0.92, 0.77, 0.51, alpha * (0.64 + lit * 0.34)), false, 1.0)
	draw_string(font, key.position + Vector2(6, 14), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("fff0c9", alpha))
	draw_string(font, box.position + Vector2(36, 19), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(UiTheme.COLOR_IVORY, alpha))

func show_bubble(text: String, anchor_screen: Vector2) -> void:
	var opening := not bubble_box.visible or _bubble_closing
	if text != _last_bubble or opening:
		_last_bubble = text
		bubble.text = text
		bubble.custom_minimum_size = Vector2(clampf(text.length() * 16.0, 180.0, 430.0), 0.0)
		if _bubble_ink:
			_bubble_ink.kill()
		_bubble_ink = UiTheme.play_ink_reveal(self, _bubble_mat, 0.24, _next_seed())
	# Autowrap updates its minimum height after the container assigns the new width.
	var min_sz := bubble_box.get_combined_minimum_size()
	bubble_box.size = min_sz
	_bubble_target = Vector2(
		clampf(anchor_screen.x - min_sz.x * 0.5, 28.0, size.x - 28.0 - min_sz.x),
		clampf(anchor_screen.y - min_sz.y - 12.0, 86.0, 250.0)
	)
	if opening:
		if _bubble_fade:
			_bubble_fade.kill()
		if not bubble_box.visible:
			bubble_box.position = _bubble_target + Vector2(0.0, 4.0)
			bubble_box.modulate.a = 0.0
			_bubble_mat.set_shader_parameter("ink_color", Color(UiTheme.COLOR_INK, 0.0))
		_bubble_closing = false
		bubble_box.show()
		_bubble_fade = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_bubble_fade.tween_property(bubble_box, "modulate:a", 1.0, 0.17)

func hide_bubble(immediate := false) -> void:
	if immediate:
		if _bubble_fade:
			_bubble_fade.kill()
		bubble_box.hide()
		_bubble_closing = false
		_last_bubble = ""
		return
	if not bubble_box.visible or _bubble_closing:
		return
	_bubble_closing = true
	if _bubble_fade:
		_bubble_fade.kill()
	_bubble_fade = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_bubble_fade.tween_property(bubble_box, "modulate:a", 0.0, 0.20)
	_bubble_fade.tween_callback(hide_bubble.bind(true))

func _open_dialogue() -> void:
	if _panel_open:
		_panel_open.kill()
	panel.position = _dialogue_rest
	panel.modulate.a = 1.0
	if instant_narrative:
		return
	panel.position.y += 6.0
	panel.modulate.a = 0.0
	_panel_open = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_panel_open.tween_property(panel, "position", _dialogue_rest, 0.18)
	_panel_open.tween_property(panel, "modulate:a", 1.0, 0.18)

func show_page(who: String, text: String) -> void:
	var was_hidden := not panel.visible
	panel.show()
	prompt_box.hide()
	speaker.text = who
	speaker.get_parent().visible = not who.is_empty()
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if who.is_empty() else HORIZONTAL_ALIGNMENT_LEFT
	body.text = _script_text(text)
	body.add_theme_color_override("default_color", Color("d4cbbb") if text.contains("低声") or text.contains("压低声音") else UiTheme.COLOR_IVORY)
	body.visible_characters = -1 if instant_narrative else 0
	typing = not instant_narrative and not text.is_empty()
	_typing_clock = 0.0
	_voice_count = 0
	_voice_interval = 2
	body.show()
	choices.hide()
	next_hint.show()
	if _dialogue_tween:
		_dialogue_tween.kill()
	if was_hidden:
		_open_dialogue()
		_dialogue_tween = UiTheme.play_ink_reveal(self, _dialogue_mat, 0.22, _next_seed())
	else:
		_dialogue_mat.set_shader_parameter("seed", _next_seed())
		_dialogue_mat.set_shader_parameter("reveal", 0.52)
		_dialogue_tween = create_tween()
		_dialogue_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_dialogue_tween.tween_method(func(v: float): _dialogue_mat.set_shader_parameter("reveal", v), 0.52, 1.0, 0.28)
	body.modulate.a = 1.0
	next_hint.text = "空格 / Enter / 左键  显示整句" if typing else "空格 / Enter  继续    ·    Esc  收起"

func close_dialogue() -> void:
	typing = false
	if _panel_open:
		_panel_open.kill()
	panel.position = _dialogue_rest
	panel.modulate.a = 1.0
	panel.hide()

func choose(texts: Array, callbacks: Array) -> void:
	complete_text()
	var was_hidden := not panel.visible
	panel.show()
	prompt_box.hide()
	choices.show()
	next_hint.hide()
	body.visible = body.text != ""
	for old in choices.get_children():
		choices.remove_child(old)
		old.queue_free()
	for i in range(texts.size()):
		var button := Button.new()
		button.text = texts[i]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choices.add_child(button)
		if not instant_narrative:
			button.modulate.a = 0.0
			var appear := button.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			appear.tween_property(button, "modulate:a", 1.0, 0.14).set_delay(i * 0.055)
		button.mouse_entered.connect(func(): ui_cue_requested.emit("ui_hover"))
		button.focus_entered.connect(func(): ui_cue_requested.emit("ui_hover"))
		var callback: Callable = callbacks[i]
		button.pressed.connect(func():
			ui_cue_requested.emit("interact")
			callback.call())
		if i == 0:
			button.grab_focus()
	if was_hidden:
		if _dialogue_tween:
			_dialogue_tween.kill()
		_open_dialogue()
		_dialogue_tween = UiTheme.play_ink_reveal(self, _dialogue_mat, 0.22, _next_seed())

func complete_text() -> bool:
	if not typing:
		return false
	typing = false
	body.visible_characters = -1
	next_hint.text = "空格 / Enter  继续    ·    Esc  收起"
	return true

func _script_text(text: String) -> String:
	_spoken_mask.clear()
	var result := ""
	var depth := 0
	for ch in text:
		if ch == "（":
			if depth == 0: result += "[color=#cbb48a]"
			depth += 1
			result += "〔"
			_spoken_mask.append(false)
		elif ch == "）" and depth > 0:
			depth -= 1
			result += "〕"
			if depth == 0: result += "[/color]"
			_spoken_mask.append(false)
		else:
			result += "[lb]" if ch == "[" else ("[rb]" if ch == "]" else ch)
			_spoken_mask.append(depth == 0)
	if depth > 0: result += "[/color]"
	for keyword in ["快上来", "撒手", "着了", "等一下", "别哭"]:
		result = result.replace(keyword, "[shake rate=10 level=2]" + keyword + "[/shake]")
	return result

func _tick_text(delta: float) -> void:
	if not typing or not panel.visible: return
	_typing_clock -= delta
	var plain := body.get_parsed_text()
	while typing and _typing_clock <= 0.0:
		var index := body.visible_characters
		if index >= plain.length():
			complete_text()
			break
		var ch := plain[index]
		body.visible_characters += 1
		_typing_clock += 1.0 / 32.0
		if ch in ["，", "、", ",", "；", "："]: _typing_clock += 0.10
		elif ch in ["。", "！", "？", "!", "?", "…", "—"]:
			if index == 0 or ch != plain[index - 1]: _typing_clock += 0.22
		elif not speaker.text.is_empty() and index < _spoken_mask.size() and _spoken_mask[index] and ch.unicode_at(0) >= 0x4e00 and ch.unicode_at(0) <= 0x9fff:
			_voice_count += 1
			if _voice_count >= _voice_interval:
				voice_blip.emit(speaker.text)
				_voice_count = 0
				_voice_interval = 3 if _voice_interval == 2 else 2

func _build_title_card() -> void:
	title_card = Control.new()
	title_card.name = "TitleCard"
	title_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_card.mouse_filter = Control.MOUSE_FILTER_STOP
	title_card.z_index = 21
	add_child(title_card)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_card.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	center.add_child(column)
	title_main = Label.new()
	title_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(title_main, UiTheme.COLOR_IVORY, 34)
	column.add_child(title_main)
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(112, 1)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.color = UiTheme.COLOR_GOLD
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(line)
	title_sub = Label.new()
	title_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(title_sub, UiTheme.COLOR_GOLD, 15)
	column.add_child(title_sub)
	title_card.hide()

func skip_chapter_opening() -> void:
	_skip_opening = true
	for transition in [_chapter_title_tween,_ink_transition_tween]:
		if transition != null and transition.is_running():transition.set_speed_scale(80.0)

func clear_chapter_skip() -> void:
	_skip_opening = false

func show_chapter_title(main: String, subtitle: String) -> void:
	if _skip_opening:return
	title_active = true
	title_main.text = main
	title_sub.text = subtitle
	title_card.modulate.a = 0.0
	title_card.show()
	_chapter_title_tween = create_tween()
	var fade := 0.001 if instant_narrative else 0.65
	_chapter_title_tween.tween_property(title_card, "modulate:a", 1.0, fade)
	_chapter_title_tween.tween_interval(0.001 if instant_narrative else 1.5)
	await _chapter_title_tween.finished

func fade_chapter_title() -> void:
	if not title_active: return
	_chapter_title_tween = create_tween()
	if _skip_opening:_chapter_title_tween.set_speed_scale(80.0)
	_chapter_title_tween.tween_property(title_card, "modulate:a", 0.0, 0.001 if instant_narrative else INK_REVEAL_SECONDS)
	await _chapter_title_tween.finished
	title_card.hide()
	title_active = false

func light_pulse(strength := 0.045) -> void:
	if _light_flash == null:
		_light_flash = ColorRect.new()
		_light_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_light_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_light_flash.z_index = 19
		_light_flash.color = Color(1.0, 0.88, 0.67, 0.0)
		add_child(_light_flash)
	if _light_tween: _light_tween.kill()
	_light_flash.color = Color(1.0, 0.88, 0.67, strength)
	_light_tween = create_tween()
	_light_tween.tween_property(_light_flash, "color:a", 0.0, 0.28)

func lightning_flash(strength := 0.22) -> void:
	if _light_flash == null:
		_light_flash = ColorRect.new()
		_light_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_light_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_light_flash.z_index = 19
		add_child(_light_flash)
	if is_instance_valid(_light_tween):
		_light_tween.kill()
	_light_flash.color = Color(0.84, 0.91, 1.0, strength)
	_light_tween = create_tween()
	_light_tween.tween_property(_light_flash, "color:a", strength * 0.25, 0.07)
	_light_tween.tween_property(_light_flash, "color:a", strength * 0.85, 0.05)
	_light_tween.tween_property(_light_flash, "color:a", 0.0, 0.36)

func point_to_objective(screen_x:float,destination:String,just_offscreen:=false,distance:=0,floor_delta:=0,final_label:="") -> void:
	var width := get_viewport_rect().size.x
	var margin := 0.0 if just_offscreen else width*0.5
	var direction := "←" if screen_x < -margin else ("→" if screen_x > width+margin else "")
	_pin_button.visible=objective.visible and not destination.is_empty()
	if floor_delta!=0:
		var vert := "↑" if floor_delta>0 else "↓"
		direction=(direction+vert) if not direction.is_empty() else vert
		destination="经"+destination+"去"+(final_label if not final_label.is_empty() else ("上层" if floor_delta>0 else "下层"))
	elif _pin_left>0.0 and direction.is_empty() and not destination.is_empty():
		direction="◆"
	objective_arrow.visible=objective.visible and not destination.is_empty() and not direction.is_empty()
	if objective_arrow.visible:
		objective_arrow.text=direction+"  "+destination+(" · %d步"%distance if distance>0 else "")

func quickref_open() -> bool:
	return is_instance_valid(quickref) and quickref.visible

func toggle_quickref() -> void:
	if DisplayServer.get_name()=="headless":return
	if is_instance_valid(quickref):
		quickref.visible=not quickref.visible
		return
	quickref=PanelContainer.new()
	quickref.name="FieldQuickReference"
	quickref.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(quickref)
	quickref.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	quickref.offset_left=-345
	quickref.offset_right=-26
	quickref.offset_top=-148
	var panel:=StyleBoxFlat.new()
	panel.bg_color=Color("182628f5")
	panel.border_color=Color("826446")
	panel.set_border_width_all(2)
	panel.content_margin_left=19
	panel.content_margin_right=19
	panel.content_margin_top=15
	panel.content_margin_bottom=15
	quickref.add_theme_stylebox_override("panel",panel)
	var stack:=VBoxContainer.new()
	quickref.add_child(stack)
	var title:=Label.new()
	title.text="永昌行路 · 速查图解"
	UiTheme.style_label(title,UiTheme.COLOR_GOLD,20)
	stack.add_child(title)
	for row in QUICKREF_LINES:
		var entry:=Label.new()
		entry.text=row[0]+"   "+row[1]
		UiTheme.style_label(entry,UiTheme.COLOR_IVORY,13)
		stack.add_child(entry)
	var tip:=Label.new()
	tip.text="白日结缘 → 夜守水门
送饼、扎竹骨、送鱼与勘探水痕
可换得对应街坊的守城驰援。"
	UiTheme.style_label(tip,UiTheme.COLOR_GOLD,13)
	stack.add_child(tip)
	var close:=Button.new()
	close.text="收起 · H / Esc"
	close.pressed.connect(toggle_quickref)
	stack.add_child(close)
