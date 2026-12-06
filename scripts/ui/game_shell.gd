extends Node

const Preferences = preload("res://scripts/ui/player_settings.gd")
const SaveState = preload("res://scripts/ancient/save_state.gd")
const Content = preload("res://scripts/ancient/catalog.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const ChapterAudio = preload("res://scripts/ancient/audio.gd")
const CulturalMarks = preload("res://scripts/ui/title_cultural_marks.gd")
const NarrativeHUD = preload("res://scripts/ancient/hud.gd")

var preferences = Preferences.new()
var checkpoint_path = "user://ancient_chapter.json"
var game: Node
var screen = "title"
var return_screen = "title"
var menu_root: Control
var menu_body: VBoxContainer
var menu_title: Label
var menu_subtitle: Label
var menu_note: Label
var title_backdrop: Control
var pause_scrim: ColorRect
var panel_bg: ColorRect
var menu_buttons: Dictionary = {}
var previous_mode = 0
var _panel_mat: ShaderMaterial
var _panel_tween: Tween
var _seed_step: float = 1.0
var _menu_audio: AudioStreamPlayer
var _menu_audio_cache: Dictionary = {}
var _menu_hover_at := -1000000
var title_art: Control
var era_rail: Control
var seal: Control
var corner_hint: Label
var title_veil: ColorRect
var _title_ink: ShaderMaterial
var _starting := false
var _center: CenterContainer
var _panel: PanelContainer
var _pad: MarginContainer
var _column: VBoxContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_menu_audio = AudioStreamPlayer.new()
	_menu_audio.name = "MenuAudio"
	_menu_audio.bus = &"UI"
	add_child(_menu_audio)
	preferences.read()
	preferences.apply()
	build_frame()
	show_title()

func build_frame() -> void:
	menu_root = $MenuLayer/Root
	menu_root.theme = UiTheme.create_theme()
	title_backdrop = $MenuLayer/Root/TitleBackdrop
	pause_scrim = $MenuLayer/Root/PauseScrim
	panel_bg = $MenuLayer/Root/Center/Panel/InkBackdrop
	menu_subtitle = $MenuLayer/Root/Center/Panel/Pad/Column/Subtitle
	menu_title = $MenuLayer/Root/Center/Panel/Pad/Column/Title
	menu_note = $MenuLayer/Root/Center/Panel/Pad/Column/Note
	menu_body = $MenuLayer/Root/Center/Panel/Pad/Column/Body
	title_art = $MenuLayer/Root/TitleBackdrop/TitleArt
	_center = $MenuLayer/Root/Center
	_panel = $MenuLayer/Root/Center/Panel
	_pad = $MenuLayer/Root/Center/Panel/Pad
	_column = $MenuLayer/Root/Center/Panel/Pad/Column
	corner_hint = $MenuLayer/Root/CornerHint
	title_veil = $MenuLayer/Root/TitleTransitionVeil
	era_rail = CulturalMarks.WaterlineNotchRail.new()
	era_rail.name = "WaterlineNotchRail"
	menu_root.add_child(era_rail)
	seal = CulturalMarks.YongchangSeal.new()
	seal.name = "YongchangSeal"
	menu_root.add_child(seal)
	UiTheme.style_label(corner_hint, UiTheme.COLOR_MUTED, 11)
	_title_ink = ShaderMaterial.new()
	_title_ink.shader = NarrativeHUD.TRANSITION_SHADER
	_title_ink.set_shader_parameter("cover_sheet", NarrativeHUD.INK_COVERS[0][0])
	_title_ink.set_shader_parameter("cover_frames", NarrativeHUD.INK_COVERS[0][1])
	_title_ink.set_shader_parameter("reveal_sheet", NarrativeHUD.INK_REVEALS[0][0])
	_title_ink.set_shader_parameter("reveal_frames", NarrativeHUD.INK_REVEALS[0][1])
	title_veil.material = _title_ink
	menu_root.resized.connect(_layout_title)

	UiTheme.style_label(menu_subtitle, UiTheme.COLOR_GOLD, 12)
	UiTheme.style_label(menu_title, UiTheme.COLOR_IVORY, 34)
	UiTheme.style_label(menu_note, UiTheme.COLOR_MUTED, 14)

	_panel_mat = UiTheme.create_ink_material(Vector2(1.45, 1.0), 0.88, 3.1, Vector2(0.5, 0.35))
	panel_bg.material = _panel_mat

func clear_menu(title: String, note: String = "", subtitle: String = "") -> void:
	for child in menu_body.get_children():
		menu_body.remove_child(child)
		child.queue_free()
	menu_buttons.clear()
	menu_root.show()
	_center.show()
	var has_title_art := not is_instance_valid(game)
	title_backdrop.visible = has_title_art
	pause_scrim.visible = screen != "title"
	_apply_menu_layout()
	menu_subtitle.text = subtitle
	menu_subtitle.visible = subtitle != ""
	menu_title.text = title
	menu_note.text = note
	menu_note.visible = note != ""
	_seed_step += 1.73
	if _panel_tween:
		_panel_tween.kill()
	if screen != "title": _panel_tween = UiTheme.play_ink_reveal(self, _panel_mat, 0.44, _seed_step)
	_layout_title.call_deferred()

func _apply_menu_layout() -> void:
	var editorial: bool = screen == "title"
	panel_bg.visible = not editorial
	era_rail.visible = editorial
	seal.visible = editorial
	corner_hint.visible = editorial
	
	var div: ColorRect = _column.get_node("Divider")
	div.show()
	div.color = Color(0.47, 0.25, 0.19, 0.40) if editorial else Color(0.86, 0.72, 0.48, 0.45)
	div.custom_minimum_size.x = 248 if editorial else 0
	div.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if editorial else Control.SIZE_FILL
	UiTheme.style_label(menu_title, Color("181c1e") if editorial else UiTheme.COLOR_IVORY, 50 if editorial else 34)
	menu_title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.0) if editorial else Color(0.015, 0.02, 0.025, 0.88))
	menu_title.add_theme_constant_override("shadow_outline_size", 0 if editorial else 3)
	UiTheme.style_label(menu_subtitle, Color("755337") if editorial else UiTheme.COLOR_GOLD, 13 if editorial else 12)
	menu_subtitle.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.0) if editorial else Color(0.015, 0.02, 0.025, 0.88))
	UiTheme.style_label(menu_note, Color("52585a") if editorial else UiTheme.COLOR_MUTED, 13 if editorial else 14)
	menu_note.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.0) if editorial else Color(0.015, 0.02, 0.025, 0.88))
	UiTheme.style_label(corner_hint, Color("515957"), 11)
	corner_hint.offset_right = -34.0
	corner_hint.offset_top = -45.0
	corner_hint.offset_bottom = -29.0
	corner_hint.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.0))
	menu_note.custom_minimum_size.x = 0 if editorial else 368
	_panel.custom_minimum_size.x = 340 if editorial else 470
	_column.add_theme_constant_override("separation", 8 if editorial else 10)
	menu_body.add_theme_constant_override("separation", 3 if editorial else 8)
	_pad.add_theme_constant_override("margin_left", 0 if editorial else 48)
	_pad.add_theme_constant_override("margin_right", 0 if editorial else 48)
	_pad.add_theme_constant_override("margin_top", 0 if editorial else 42)
	_pad.add_theme_constant_override("margin_bottom", 0 if editorial else 44)
	_center.modulate.a = 1.0
	# Center within a bounded title rectangle. CenterContainer.use_top_left
	# instead centers its children around (0,0), which would clip the heading.
	_center.use_top_left = false
	if not editorial:
		_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _layout_title() -> void:
	if screen != "title" or _starting: return
	_panel.reset_size()
	var width := minf(340.0, menu_root.size.x - 104.0)
	var height := _panel.get_combined_minimum_size().y
	var left := minf(84.0, menu_root.size.x * 0.0875)
	_center.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_center.position = Vector2(left, maxf(38.0, (menu_root.size.y - height) * 0.5 - 10.0))
	_center.size = Vector2(width, height)
	_position_marks.call_deferred()

func _position_marks() -> void:
	if screen != "title": return
	var font := menu_title.get_theme_font("font")
	var font_size := menu_title.get_theme_font_size("font_size")
	var title_width := font.get_string_size(menu_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	seal.position = menu_title.global_position - menu_root.global_position + Vector2(title_width + 12, 10)
	seal.size = Vector2(28, 28)
	era_rail.position = Vector2(maxf(12.0, _center.position.x - 58.0), menu_body.global_position.y - menu_root.global_position.y)
	era_rail.size = Vector2(22, menu_body.size.y)

func menu_button(id: String, text: String, callback: Callable, enabled: bool = true) -> Button:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size.y = 38
	button.disabled = not enabled
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	menu_body.add_child(button)
	menu_buttons[id] = button
	button.mouse_entered.connect(func():
		if not button.disabled: menu_sound("ui_hover"))
	button.focus_entered.connect(func():
		if not button.disabled: menu_sound("ui_hover"))
	button.pressed.connect(func():
		if id != "resume" and not (screen=="title" and id in ["new","continue","night_watch"]):
			menu_sound("interact")
		callback.call())
	if screen == "title": _style_title_button(button)
	if enabled and menu_body.get_viewport().gui_get_focus_owner() == null:
		button.grab_focus()
	return button

func _style_title_button(button: Button) -> void:
	var blank := StyleBoxEmpty.new()
	blank.content_margin_left = 35
	blank.content_margin_right = 12
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		button.add_theme_stylebox_override(state, blank)
	var selected := StyleBoxFlat.new()
	selected.bg_color = Color(0.49, 0.24, 0.17, 0.10)
	selected.border_width_left = 2
	selected.border_color = Color("953f31")
	selected.expand_margin_left = -21
	selected.expand_margin_top = -2
	selected.expand_margin_bottom = -2
	selected.corner_radius_top_right = 2
	selected.corner_radius_bottom_right = 2
	button.add_theme_stylebox_override("focus", selected)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.custom_minimum_size = Vector2(248, 33)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color("354044"))
	button.add_theme_color_override("font_disabled_color", Color("787b74"))
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color("6b2d25"))
	button.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.0))
	button.mouse_entered.connect(func():
		if not button.disabled: button.grab_focus())

func _title_entry(button: Button, subtitle: String) -> void:
	button.custom_minimum_size = Vector2(308, 49)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var style: StyleBox = button.get_theme_stylebox(state).duplicate()
		style.content_margin_bottom = 17
		button.add_theme_stylebox_override(state, style)
	var caption := Label.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.position = Vector2(35, 29)
	caption.text = subtitle
	UiTheme.style_label(caption, Color("654d3a"), 12)
	caption.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	button.add_child(caption)

func menu_sound(id: String) -> void:
	if id == "ui_hover":
		var now := Time.get_ticks_msec()
		if now - _menu_hover_at < 70: return
		_menu_hover_at = now
	var entry: Array = ChapterAudio.CUE_TABLE[id]
	var path: String = entry[0]
	if not _menu_audio_cache.has(path): _menu_audio_cache[path] = load(path)
	_menu_audio.stream = _menu_audio_cache[path]
	_menu_audio.bus = entry[2]
	_menu_audio.volume_db = entry[1]
	_menu_audio.play()

func focus_button(id: String) -> void:
	if menu_buttons.has(id) and not menu_buttons[id].disabled:
		menu_buttons[id].grab_focus()

func checkpoint() -> Dictionary:
	var state = SaveState.new()
	var saved = state.read_save(checkpoint_path)
	if saved.is_empty():
		saved = state.read_save(checkpoint_path + ".bak")
	return saved

func show_title() -> void:
	get_tree().paused = false
	screen = "title"
	var saved = checkpoint()
	var map_id: String = saved.get("map", "road")
	var era: String = title_art.era_for_map(map_id)
	var eyebrow := "瓯 越 水 乡 · 永 昌 堡"
	if not saved.is_empty():
		eyebrow = {"ancient": "第 一 幕 · 明 季 水 门", "modern": "第 二 幕 · 最 后 一 渡", "future": "第 三 幕 · 河 岸 未 完"}[era]
	clear_menu("永 昌 刻 痕", "一道水线刻在石上，三代灯火留在河边", eyebrow)
	title_art.configure_for_map(map_id)
	era_rail.active_era = ["ancient", "modern", "future"].find(era)
	var continue_text = "继续旅程"
	if not saved.is_empty(): continue_text += " · " + {"ancient": "古代水门", "modern": "最后一渡", "future": "河岸未完"}[era]
	if saved.is_empty():
		continue_text += "（暂无存档）"
		if FileAccess.file_exists(checkpoint_path) or FileAccess.file_exists(checkpoint_path + ".bak"):
			menu_note.text = "检查点无法读取，可开始新游戏。"
			menu_note.show()
	var resume_entry := menu_button("continue", continue_text, func(): start_game("continue"), not saved.is_empty())
	var new_entry := menu_button("new", "开始四百年旅程", new_game)
	_title_entry(new_entry if saved.is_empty() else resume_entry, "明嘉靖 · 现代 · 未来｜三时代因果探索")
	_title_entry(menu_button("night_watch", "五更守城", start_watch.bind(1)), "3D 海防肉鸽挑战｜199 牌 · 四主将 · 水门拓印")
	menu_button("settings", "声画设置", func(): open_settings("title"))
	menu_button("controls", "操作说明", func(): open_controls("title"))
	menu_button("quit", "离开", func(): confirm_action("离开游戏？", "", func(): get_tree().quit(), "title"))
	focus_button("continue" if not saved.is_empty() else "new")

var replay_watch_tutorial:=false

func start_watch_tutorial() -> void:
	replay_watch_tutorial=true
	start_game("watch",1)

func enter_watch(difficulty:int) -> void:
	game.open_night_watch(difficulty,false)
	if replay_watch_tutorial and is_instance_valid(game.watch_stage):
		game.watch_stage.begin_tutorial()
	replay_watch_tutorial=false

func start_watch(difficulty:int) -> void:
	start_game("watch",difficulty)

func new_game() -> void:
	if not checkpoint().is_empty():
		confirm_action("开始新的旅程？", "将替换当前保存的检查点。", func(): start_game("new"), "title")
	else:
		start_game("new")

func start_game(kind: String,watch_difficulty:=1) -> void:
	if _starting: return
	if kind == "continue" and checkpoint().is_empty():
		show_title()
		return
	if DisplayServer.get_name() == "headless":
		title_art.teardown()
		_instantiate_game(kind)
		if kind=="watch":enter_watch(watch_difficulty)
		return
	_starting = true
	get_tree().paused = false
	screen = "starting"
	menu_sound("crisis_clapper" if kind=="watch" else "gaze")
	title_art.fade_out(0.70)
	var fade := create_tween().set_parallel(true)
	fade.tween_property(_center, "modulate:a", 0.0, 0.28)
	fade.tween_property(_center, "position:x", _center.position.x - 16, 0.28)
	fade.tween_property(era_rail, "modulate:a", 0.0, 0.28)
	fade.tween_property(seal, "modulate:a", 0.0, 0.28)
	corner_hint.hide()
	await fade.finished
	title_veil.show()
	await _sweep_title_ink(0.0, 1.0, 0.42)
	title_art.teardown()
	_instantiate_game(kind, true)
	# Keep the shell ink above both the new world and its first rendered frame.
	menu_root.show()
	_center.hide()
	title_backdrop.hide()
	pause_scrim.hide()
	era_rail.hide()
	seal.hide()
	await get_tree().process_frame
	await get_tree().process_frame
	var id: String = game.state.map_id
	if kind!="watch" and id!="road" and game.CHAPTER_TITLES.has(id) and not game.state.facts.get("chapter.seen." + id, false):
		# Transfer opaque ink to the existing chapter opening.
		game.hud.transition_veil.show()
		game.hud._set_ink_progress(1.0)
		menu_root.hide()
		await game.play_chapter_intro(id, false, true)
	else:
		await _sweep_title_ink(1.0, 2.0, 0.45)
		menu_root.hide()
	title_veil.hide()
	game.startup_intro_managed = false
	game.mode = game.Mode.EXPLORE
	game.player.controllable = true
	_starting = false
	if kind=="new":game.begin_road_opening()
	elif kind=="watch":enter_watch(watch_difficulty)

func _sweep_title_ink(from: float, to: float, duration: float) -> void:
	_title_ink.set_shader_parameter("progress", from)
	var tween := create_tween()
	tween.tween_method(func(value: float): _title_ink.set_shader_parameter("progress", value), from, to, duration)
	await tween.finished

func _instantiate_game(kind: String, managed_intro: bool = false) -> void:
	if is_instance_valid(game):
		game.queue_free()
		game = null
	get_tree().paused = false
	menu_root.hide()
	screen = "playing"
	var scene = "res://scenes/ancient/chapter.tscn"
	game = load(scene).instantiate()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.state.path = checkpoint_path
	game.startup_mode = kind
	game.startup_intro_managed = managed_intro
	add_child(game)
	if managed_intro:
		game.mode = game.Mode.TRANSITION
		game.player.controllable = false
	if kind == "new":
		var error = game.state.save()
		if error != OK:
			game.notify("新旅程已开始，但检查点保存失败。")

func open_pause() -> void:
	if not is_instance_valid(game):
		return
	menu_sound("ui_pause")
	previous_mode = game.mode
	game.mode = game.Mode.PAUSE
	get_tree().paused = true
	screen = "pause"
	clear_menu("旅 程 暂 歇", "", "永昌刻痕")
	menu_button("resume", "继续前行", resume_game)
	if game.startup_mode != "watch":
		menu_button("save", "保存检查点", save_checkpoint)
	menu_button("settings", "声画设置", func(): open_settings("pause"))
	menu_button("controls", "速查图解 · H", open_travel_quickref)
	menu_button("title", "返回标题", func(): confirm_action("返回标题？", "将从最近保存的检查点继续。", return_to_title, "pause"))
	menu_button("quit", "离开游戏", func(): confirm_action("离开游戏？", "将从最近保存的检查点继续。", func(): get_tree().quit(), "pause"))
	focus_button("resume")

func open_travel_quickref() -> void:
	resume_game()
	if is_instance_valid(game) and not game.hud.quickref_open():game.hud.toggle_quickref()

func resume_game() -> void:
	if not is_instance_valid(game):
		return
	menu_sound("ui_pause")
	game.mode = previous_mode
	screen = "playing"
	menu_root.hide()
	get_tree().paused = false

func save_checkpoint() -> void:
	if not is_instance_valid(game):
		return
	if game.startup_mode == "watch":
		menu_note.text = "独立守城模式不覆盖主线检查点，守城战果已自动归档。"
		menu_note.show()
		return
	var error = game.state.save()
	if error == OK: menu_sound("ui_save")
	menu_note.text = "检查点已保存。" if error == OK else "检查点保存失败，请检查存储空间。"
	menu_note.show()
	game.save_pending = false

func return_to_title() -> void:
	get_tree().paused = false
	if is_instance_valid(game):
		remove_child(game)
		game.queue_free()
		game = null
	_center.show()
	era_rail.modulate.a = 1.0
	seal.modulate.a = 1.0
	show_title()

func show_credits() -> void:
	screen = "credits"
	get_tree().paused = true
	menu_root.show()
	clear_menu("永 昌 刻 痕", "感谢游玩", "制作人员")
	menu_note.text = "《永昌刻痕》项目组\n\n使用 Godot Engine 制作"
	menu_note.show()
	menu_button("title", "返回标题", return_to_title)
	focus_button("title")

func return_from(page: String, focus_id: String = "") -> void:
	if page == "pause":
		var held = previous_mode
		open_pause()
		previous_mode = held
	else:
		show_title()
	if focus_id != "":
		focus_button(focus_id)

func confirm_action(title: String, note: String, action: Callable, back: String) -> void:
	return_screen = back
	screen = "confirm"
	clear_menu(title, note)
	menu_button("cancel", "取消", func(): return_from(back))
	menu_button("confirm", "确认", action)
	focus_button("cancel")

func open_settings(back: String) -> void:
	return_screen = back
	screen = "settings"
	clear_menu("声 画 设 置", "", "音频与显示")
	var names = {"Master": "总音量", "Music": "配乐", "Ambience": "环境声", "SFX": "音效", "UI": "界面声"}
	for bus in preferences.volumes:
		var row = HBoxContainer.new()
		menu_body.add_child(row)
		var caption = Label.new()
		caption.text = names[bus]
		caption.custom_minimum_size.x = 92
		UiTheme.style_label(caption, UiTheme.COLOR_IVORY, 15)
		row.add_child(caption)
		var slider = HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.value = roundf(preferences.volumes[bus] * 100)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.custom_minimum_size.y = 28
		row.add_child(slider)
		var number = Label.new()
		number.text = "%d%%" % int(slider.value)
		number.custom_minimum_size.x = 48
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UiTheme.style_label(number, UiTheme.COLOR_GOLD, 14)
		row.add_child(number)
		slider.value_changed.connect(func(value):
			preferences.volumes[bus] = value / 100.0
			preferences.apply_bus(bus)
			number.text = "%d%%" % int(value))
	var toggle = CheckButton.new()
	toggle.text = "全屏显示"
	toggle.button_pressed = preferences.fullscreen
	menu_body.add_child(toggle)
	toggle.toggled.connect(func(value):
		preferences.fullscreen = value
		preferences.apply())
	menu_button("back", "保存并返回", func():
		if preferences.write() != OK:
			menu_note.text = "设置保存失败。"
			menu_note.show()
			return
		return_from(back, "settings"))
	menu_body.get_child(0).get_child(1).grab_focus()

func open_controls(back: String) -> void:
	return_screen = back
	screen = "controls"
	clear_menu("操 作 说 明", "", "键位一览")
	var label = Label.new()
	label.custom_minimum_size.x = 368
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.style_label(label, UiTheme.COLOR_IVORY, 15)
	label.text = "A / D 或 ← / →　行走\nE　交互、进出入口与换层\nL　切换随身灯\n空格 / Enter / 点击　对话翻页\nEsc　暂歇、收起对话或退出小游戏\nF5　保存检查点\n0　古代目标效果预览往返"
	label.text+="
I　随身行囊　　J　永昌刻痕簿
H　探索速查｜白日助人可换守城驰援"
	menu_body.add_child(label)
	if back=="title":menu_button("watch_tutorial","五更守城 · 实战教学",start_watch_tutorial)
	menu_button("back", "返回", func(): return_from(back, "controls"))
	focus_button("back")

func _unhandled_input(event: InputEvent) -> void:
	if _starting: return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode != KEY_ESCAPE:
		return
	match screen:
		"pause":
			resume_game()
		"settings":
			if preferences.write() == OK:
				return_from(return_screen, "settings")
		"controls":
			return_from(return_screen, "controls")
		"confirm":
			return_from(return_screen)
		"developer":
			show_title()
		_:
			return
	get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if _starting and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()
		return
	if screen!="title" or not event is InputEventJoypadButton or not event.pressed:
		return
	var focus := get_viewport().gui_get_focus_owner()
	match event.button_index:
		JOY_BUTTON_A:
			if focus is Button and focus in menu_buttons.values() and not focus.disabled:focus.pressed.emit()
		JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN:
			var candidates:=menu_buttons.values().filter(func(button):return not button.disabled)
			if not candidates.is_empty():
				var index:=candidates.find(focus)
				var step:=1 if event.button_index==JOY_BUTTON_DPAD_DOWN else -1
				candidates[posmod(index+step,candidates.size())].grab_focus()
		_:
			return
	get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if is_instance_valid(title_art): title_art.teardown()
	if is_instance_valid(_menu_audio):
		_menu_audio.stop()
		_menu_audio.stream = null
	_menu_audio_cache.clear()
	if is_inside_tree():
		get_tree().paused = false
