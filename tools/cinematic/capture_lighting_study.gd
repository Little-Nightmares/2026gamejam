extends SceneTree

const STUDY = preload("res://scenes/cinematic/lighting_study.tscn")
const MAIN := "res://scenes/main/main.tscn"
const OUTPUT := "res://.runtime/lighting_study"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1920, 960)
	var arguments := OS.get_cmdline_user_args()
	if "--check-entry" in arguments:
		await check_entry()
		return
	var shot = STUDY.instantiate()
	root.add_child(shot)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	if "--performance" in arguments:
		await performance()
		return
	if "--walk" in arguments:
		await walk_capture(shot)
		return
	shot.frozen = true
	shot.visual_time = 6.0
	shot.label.hide()
	shot.player.controllable = false
	shot.camera_x = 0.55
	await create_timer(0.32).timeout
	var frames: Array[Image] = []
	for stage in range(4):
		shot.set_mode(stage)
		await settle()
		var pixels: Image = shot.viewport.get_texture().get_image()
		pixels.convert(Image.FORMAT_RGB8)
		frames.append(pixels)
		write(pixels, shot.MODES[stage])
	for index in range(3):
		write(grayscale(frames[index], mean_luma(frames[0]) / maxf(0.001, mean_luma(frames[index]))),
			shot.MODES[index] + "_gray_matched")
	write(shot.mirror.get_texture().get_image(), "reflection_buffer")
	if "--quick" in arguments:
		quit()
		return
	shot.player.toggle_lantern()
	shot.fog_weight = 0.0
	await settle()
	write(shot.viewport.get_texture().get_image(), "05_clear_lantern_off")
	shot.player.toggle_lantern()
	shot.set_mode(2)
	for x in [-3.25, 2.4, 3.4, 4.7]:
		shot.player.teleport_to(Vector2(x * shot.UNITS + shot.ORIGIN, shot.FLOOR_Y))
		await settle()
		write(shot.viewport.get_texture().get_image(), "sweep_%s" % x)
	quit()

func check_entry() -> void:
	var main = (load(MAIN) as PackedScene).instantiate()
	root.add_child(main)
	main.world.travel("ancient", "entry")
	await physics_frame
	var identity: Node = main.world.current_map
	var position: Vector2 = main.world.player.position
	var game_state := root.get_node("GameState")
	var snapshot: Dictionary = game_state.location.duplicate()
	var failures := 0
	send_key(KEY_F7)
	await settle()
	var shot = main.lighting_study
	if not is_instance_valid(shot):
		push_error("F7 did not open the lighting study")
		quit(1)
		return
	failures += expect(shot.viewport.size == Vector2i(960, 480), "world render size")
	failures += expect(shot.mirror_camera.get_world_3d() == shot.camera.get_world_3d(), "reflection camera shares world")
	failures += expect(shot.mirror_camera.cull_mask & shot.water_view.layers == 0, "reflection excludes water")
	failures += expect(shot.player.is_on_floor(), "2D collision is present")
	var cards: Array[Node] = shot.painted_stage.find_children("*", "MeshInstance3D", false, false)
	failures += expect(cards.size() >= 12 and cards.all(func(card: MeshInstance3D) -> bool: return card.mesh is QuadMesh),
		"architecture, props and scenery use only 2D cards")
	var facade: MeshInstance3D = shot.painted_stage.get_node("WorkshopFacade")
	var building: Array[Node] = shot.painted_stage.find_children("Workshop*", "MeshInstance3D", false, false)
	failures += expect(building == [facade] and
		(facade.material_override as ShaderMaterial).get_shader_parameter("painted_door").x > 0.0,
		"building and doorway are drawn on a single card")
	var visible_meshes: Array[Node] = shot.world.find_children("*", "MeshInstance3D", true, false)
	failures += expect(visible_meshes.all(func(node: MeshInstance3D) -> bool:
		return node.mesh is QuadMesh or node.mesh is PlaneMesh), "only card and landscape planes are rendered")
	var sprite_rect: Rect2 = shot.sprite.get_item_rect()
	var anchor: float = shot.sprite.texture.get_height() + sprite_rect.position.y + shot.player.artwork.offset.y
	failures += expect(absf(anchor) < 0.1, "sprite foot anchor projects to ground")
	Input.action_press("move_right")
	var start: Vector2 = shot.player.position
	await create_timer(0.45).timeout
	Input.action_release("move_right")
	failures += expect(shot.player.position.x > start.x + 25, "existing controller drives sample")
	send_key(KEY_L)
	await settle()
	failures += expect(not shot.player.carried_lantern.visible and not shot.lantern_light.visible, "carried light follows L")
	send_key(KEY_F)
	await process_frame
	failures += expect(not shot.fog_on, "fog responds to F")
	send_key(KEY_ESCAPE)
	await process_frame
	failures += expect(main.lighting_study == null and main.world.current_map == identity and
		main.world.player.position.distance_to(position) < 0.1 and game_state.location == snapshot, "Esc restores live main scene")
	print("LIGHTING STUDY RESULT failures=", failures)
	quit(0 if failures == 0 else 1)

func send_key(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	Input.parse_input_event(event)

func expect(condition: bool, description: String) -> int:
	print("PASS " if condition else "FAIL ", description)
	return 0 if condition else 1

func walk_capture(shot) -> void:
	var folder := OUTPUT.path_join("walk")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	shot.label.hide()
	shot.player.teleport_to(Vector2(shot.ORIGIN - 220.0, shot.FLOOR_Y))
	await settle()
	Input.action_press("move_right")
	for index in range(168):
		match index:
			70:
				Input.action_release("move_right")
			83:
				shot.player.toggle_lantern()
			101:
				shot.player.toggle_lantern()
				Input.action_press("move_left")
				Input.action_press("sprint")
			148:
				Input.action_release("move_left")
				Input.action_release("sprint")
		await RenderingServer.frame_post_draw
		var pixels: Image = shot.viewport.get_texture().get_image()
		var error := pixels.save_png(folder.path_join("%04d.png" % index))
		if error != OK:
			push_error("Could not write walk frame: %s" % error_string(error))
			quit(1)
			return
	print("WALK CAPTURE frames=168")
	quit()

func performance() -> void:
	Input.action_press("move_right")
	await create_timer(5.0).timeout
	var times: Array[float] = []
	var start := Time.get_ticks_usec()
	var previous := start
	var direction := "move_right"
	var next_turn := 3.0
	while float(previous - start) / 1000000.0 < 60.0:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append(float(now - previous) / 1000.0)
		previous = now
		if float(now - start) / 1000000.0 >= next_turn:
			Input.action_release(direction)
			direction = "move_left" if direction == "move_right" else "move_right"
			Input.action_press(direction)
			next_turn += 3.0
	Input.action_release(direction)
	times.sort()
	print("LIGHTING PERFORMANCE samples=%d p50=%.3fms p95=%.3fms" %
		[times.size(), times[floori(times.size() * 0.50)], times[floori(times.size() * 0.95)]])
	quit()

func settle() -> void:
	for i in range(10):
		await RenderingServer.frame_post_draw

func write(pixels: Image, name: String) -> void:
	var error := pixels.save_png(OUTPUT.path_join(name + ".png"))
	print("CAPTURE ", name, " ", pixels.get_size(), " ", error)
	if error != OK:
		quit(1)

func mean_luma(image: Image) -> float:
	var luminance := 0.0
	var samples := 0
	for y in range(0, image.get_height(), 2):
		for x in range(0, image.get_width(), 2):
			luminance += image.get_pixel(x, y).srgb_to_linear().get_luminance()
			samples += 1
	return luminance / float(samples)

func grayscale(image: Image, gain: float) -> Image:
	var gray := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGB8)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var luma := clampf(image.get_pixel(x, y).srgb_to_linear().get_luminance() * gain, 0, 1)
			gray.set_pixel(x, y, Color(luma, luma, luma).linear_to_srgb())
	return gray
