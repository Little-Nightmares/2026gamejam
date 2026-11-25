extends Node
const LIGHTING_STUDY := "res://scenes/cinematic/lighting_study.tscn"
var lighting_study: Node
var ancient_street: Node
@onready var world = $WorldViewport/WorldController
@onready var story = $StoryController
@onready var ui = $UI
@onready var audio = $AudioController

func _ready() -> void:
	$AtmospherePost/WorldPresent.texture = $WorldViewport.get_texture()
	get_viewport().size_changed.connect(fit_world_view)
	fit_world_view()
	configure_inputs()
	ui.closed.connect(func(): world.player.controllable = true)
	ui.fact_confirmed.connect(commit_fact)
	ui.restart_requested.connect(restart)
	ui.save_requested.connect(save_checkpoint)
	GameState.changed.connect(refresh_labels)
	world.travelled.connect(refresh_labels)
	var loaded := SaveService.load_game()
	var error: String = world.travel(GameState.location.get("map", "ancient"), GameState.location.get("spawn", "entry"))
	if not error.is_empty():
		world.travel("ancient", "entry")
		ui.notify("存档入口暂不可用，已返回安全入口。")
	elif loaded:
		ui.notify("已从最近的检查点继续旅程。")
	refresh_labels()
	var ancient_scene := load(LIGHTING_STUDY) as PackedScene
	ancient_street = ancient_scene.instantiate()
	ancient_street.embedded = true
	ancient_street.external_player = world.player
	add_child(ancient_street)
	world.travelled.connect(update_ancient_renderer)
	world.travelled.connect(update_audio_state)
	world.player.footstep.connect(audio.play_footstep)
	update_ancient_renderer()
	update_audio_state(true)

func fit_world_view() -> void:
	$WorldViewport.fit(Vector2($WorldViewport.size_2d_override) * get_viewport().get_stretch_transform().get_scale())

func configure_inputs() -> void:
	var bindings := {"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT], "interact": [KEY_E], "pause": [KEY_ESCAPE], "save_checkpoint": [KEY_F5], "toggle_lantern": [KEY_L], "toggle_fog": [KEY_F], "sprint": [KEY_SHIFT]}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			if not InputMap.action_has_event(action, event):
				InputMap.action_add_event(action, event)

func _process(delta: float) -> void:
	update_ancient_renderer()
	audio.set_dialogue_ducking(ui.busy)
	if world.current_map != null:
		audio.update_riverbank_presence(world.player.position.x, world.current_map.width)
	world.player.controllable = not ui.busy
	ui.update_stamina(world.player.stamina / world.player.MAX_STAMINA, world.player.sprint_exhausted, delta)
	var target: Node2D = world.nearest_interaction()
	ui.prompt_label.visible = target != null and not ui.busy
	if target != null:
		ui.prompt_label.text = "E  ·  " + target.prompt

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.echo:
		return
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_F7:
		get_viewport().set_input_as_handled()
		if not ui.busy:
			open_lighting_study()
		return
	if event is InputEventKey and event.pressed:
		match event.physical_keycode:
			KEY_1, KEY_KP_1:
				switch_bgm(0)
				get_viewport().set_input_as_handled()
				return
			KEY_2, KEY_KP_2:
				switch_bgm(1)
				get_viewport().set_input_as_handled()
				return
			KEY_3, KEY_KP_3:
				switch_bgm(2)
				get_viewport().set_input_as_handled()
				return
	if event.is_action_pressed("pause"):
		if ui.busy:
			ui.close_panel()
		else:
			ui.pause_menu()
		get_viewport().set_input_as_handled()
		return
	if ui.busy:
		return
	if event.is_action_pressed("toggle_lantern") and world.player.lantern_available:
		var enabled: bool = world.player.toggle_lantern()
		audio.play_lantern(enabled)
		ui.notify("随身灯已开启" if enabled else "随身灯已关闭")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_fog") and world.current_map != null:
		if ancient_street.display.visible:
			ancient_street.fog_on = not ancient_street.fog_on
			ui.notify("雾气图层已开启" if ancient_street.fog_on else "雾气图层已关闭")
			get_viewport().set_input_as_handled()
			return
		var scenery: Node = world.current_map.get_node_or_null("Scenery")
		if scenery != null and scenery.has_method("toggle_fog"):
			var fog_on: bool = scenery.toggle_fog()
			ui.notify("雾气图层已开启" if fog_on else "雾气图层已关闭")
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("save_checkpoint"):
		save_checkpoint()
	elif event.is_action_pressed("interact"):
		var target: Node2D = world.nearest_interaction()
		if target != null:
			interact(target)
		get_viewport().set_input_as_handled()

func switch_bgm(index: int) -> void:
	var label: String = audio.select_bgm(index)
	if not label.is_empty():
		ui.notify("当前配乐：" + label)

func update_audio_state(immediate: bool = false) -> void:
	if world.current_map == null:
		return
	var map_id: String = world.current_map.map_id
	var era: String = str(world.registry.get(map_id, {}).get("era", "ancient"))
	audio.apply_map_state(map_id, era, immediate)

func open_lighting_study() -> void:
	if is_instance_valid(lighting_study):
		return
	var packed := load(LIGHTING_STUDY) as PackedScene
	if packed == null:
		ui.notify("光影样段暂不可用。")
		return
	lighting_study = packed.instantiate()
	ancient_street.display.hide()
	ancient_street.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	ancient_street.mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	lighting_study.process_mode = Node.PROCESS_MODE_ALWAYS
	lighting_study.return_callback = close_lighting_study
	add_child(lighting_study)
	process_mode = Node.PROCESS_MODE_DISABLED
	$WorldViewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

func close_lighting_study() -> void:
	lighting_study.queue_free()
	lighting_study = null
	$WorldViewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	process_mode = Node.PROCESS_MODE_INHERIT
	update_ancient_renderer()

func update_ancient_renderer() -> void:
	if not is_instance_valid(ancient_street):
		return
	var map = world.current_map
	var active: bool = map != null and world.registry[map.map_id].get("era") == "ancient"
	if active:
		ancient_street.set_location(map)
	ancient_street.display.visible = active
	ancient_street.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	ancient_street.viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	ancient_street.mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active and map.map_id == "ancient" else SubViewport.UPDATE_DISABLED
	$WorldViewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if active else SubViewport.UPDATE_ALWAYS

func interact(target: Node2D) -> void:
	if not target.target_map.is_empty():
		var error: String = world.travel(target.target_map, target.target_spawn)
		if error.is_empty():
			audio.play_door_transition()
			save_checkpoint(false)
		else:
			ui.notify(error)
		return
	audio.play_ui_interact()
	var result: Dictionary = story.resolve(target.action_id)
	if result.has("activity"):
		ui.practice()
	elif result.has("ending"):
		ui.ending()
	else:
		ui.dialogue(result)
	world.player.controllable = not ui.busy

func commit_fact(id: String) -> void:
	GameState.record(id)
	save_checkpoint(false)

func save_checkpoint(show_success: bool = true) -> void:
	var error: Error = SaveService.save_game()
	if error != OK:
		ui.notify("保存失败，当前游玩进度仍保留在本次运行中。")
	elif show_success:
		ui.notify("已保存。继续旅程时从本区域最近的入口恢复。")

func restart() -> void:
	GameState.reset()
	world.player.reset_stamina()
	world.travel("ancient", "entry")
	save_checkpoint(false)
	refresh_labels()

func refresh_labels() -> void:
	if world.current_map == null:
		return
	$AtmospherePost/WorldPresent.material.set_shader_parameter("exposure", 1.0)
	$AtmospherePost/WorldPresent.material.set_shader_parameter("grade_amount", 0.0)
	ui.title_label.text = world.current_map.title + "  /  " + world.current_map.subtitle
	ui.objective_label.text = story.objective(world.current_map.map_id)
