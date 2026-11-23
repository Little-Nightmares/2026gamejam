extends CanvasLayer
signal closed
signal fact_confirmed(id: String)
signal restart_requested
signal save_requested
var title_label: Label
var objective_label: Label
var prompt_label: Label
var toast_label: Label
var panel: PanelContainer
var content: VBoxContainer
var message: Label
var busy := false
var toast_remaining := 0.0
var practice_step := 0

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC"])
	theme.default_font = font
	theme.default_font_size = 18
	root.theme = theme
	add_child(root)
	title_label = make_label(root, Vector2(28, 20), Vector2(650, 32))
	objective_label = make_label(root, Vector2(28, 56), Vector2(850, 32))
	var controls := make_label(root, Vector2(28, 505), Vector2(900, 28))
	controls.text = "A / D 移动    E 交互    Esc 菜单    F5 保存    F8 镜头样片"
	controls.modulate = Color("bdc9c8")
	prompt_label = make_label(root, Vector2(200, 452), Vector2(560, 32))
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label = make_label(root, Vector2(160, 100), Vector2(640, 60))
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel = PanelContainer.new()
	panel.position = Vector2(160, 155)
	panel.custom_minimum_size = Vector2(640, 240)
	var margins := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margins.add_theme_constant_override("margin_" + side, 22)
	panel.add_child(margins)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	margins.add_child(content)
	root.add_child(panel)
	panel.hide()

func make_label(parent: Node, pos: Vector2, size: Vector2) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func open_panel(title: String, text: String) -> void:
	busy = true
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 24)
	content.add_child(heading)
	message = Label.new()
	message.custom_minimum_size.x = 596
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.text = text
	content.add_child(message)
	panel.show()
	prompt_label.hide()

func button(text: String, callback: Callable) -> void:
	var control := Button.new()
	control.text = text
	control.pressed.connect(callback)
	content.add_child(control)
	if content.get_child_count() == 3:
		control.grab_focus()

func close_panel() -> void:
	panel.hide()
	busy = false
	closed.emit()

func dialogue(data: Dictionary) -> void:
	open_panel(data.get("speaker", ""), data.get("text", ""))
	button("继续", func():
		var fact: String = data.get("fact", "")
		if not fact.is_empty():
			fact_confirmed.emit(fact)
		close_panel())

func pause_menu() -> void:
	open_panel("旅程暂歇", "可以保存当前检查点，或继续探索。重新开始会重置本旅程进度。")
	button("继续旅程", close_panel)
	button("保存检查点", func(): save_requested.emit())
	button("重新开始…", confirm_restart)

func confirm_restart() -> void:
	open_panel("重新开始", "确认从古代院落重新开始？当前旅程进度将被替换。")
	button("返回", pause_menu)
	button("确认重新开始", func():
		close_panel()
		restart_requested.emit())

func practice() -> void:
	practice_step = 0
	open_panel("协作排演 · 原型占位", "依据旧院落的线索，依次完成：观察同伴 → 等待对齐 → 一起行动。\n这里将替换为经过资料核实的文化实践玩法。")
	for index in range(3):
		var labels := ["观察同伴", "等待对齐", "一起行动"]
		button(labels[index], practice_choice.bind(index))
	button("暂时离开", close_panel)

func practice_choice(index: int) -> void:
	if index != practice_step:
		practice_step = 0
		message.text = "动作没能接上。重新从观察同伴开始吧。"
		return
	practice_step += 1
	if practice_step == 3:
		fact_confirmed.emit("modern.complete")
		dialogue({"speaker": "年轻组织者", "text": "这一次，大家终于接上了彼此的动作。\n院落的灯逐渐亮起，孩子也凑过来学。"})
	else:
		message.text = "已完成 %d / 3 步，请继续配合。" % practice_step

func ending() -> void:
	open_panel("水门河岸", "你在旧水门前驻足。灯火映在水上，人们仍在散步、聊天、过自己的日子。\n你可以继续停留，也可以结束这段旅程。")
	button("继续散步", close_panel)
	button("结束旅程", func():
		fact_confirmed.emit("journey.ended")
		open_panel("灯火仍在人间", "旅程在这里告一段落。河岸上的生活仍在继续。")
		button("回到河岸", close_panel)
		button("重新开始…", confirm_restart))

func notify(text: String) -> void:
	toast_label.text = text
	toast_remaining = 4.0

func _process(delta: float) -> void:
	toast_remaining -= delta
	toast_label.visible = toast_remaining > 0
