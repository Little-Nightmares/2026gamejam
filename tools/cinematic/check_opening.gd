extends SceneTree
const MAIN := "res://scenes/main/main.tscn"
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1920,960)
	var main = (load(MAIN) as PackedScene).instantiate()
	root.add_child(main)
	main.world.travel("ancient","entry")
	await create_timer(0.8).timeout
	var street = main.ancient_street
	check(street.player == main.world.player, "main uses the existing player")
	check(street.display.visible, "ancient 3D renderer visible at entry")
	var renderer: SubViewport = street.viewport
	check(street.camera.get_world_3d() == street.mirror_camera.get_world_3d(),"reflection shares the ancient world")
	var frontage: MeshInstance3D = street.painted_stage.get_node("ConnectedShops")
	check(is_equal_approx(frontage.mesh.size.x / frontage.mesh.size.y,186.0/69.0), "approved facade keeps its aspect ratio")
	street.label.hide()
	main.ui.visible = false
	street.visual_time = 6
	if "--performance" in OS.get_cmdline_user_args():
		await measure_route(main)
		return
	if "--walk" in OS.get_cmdline_user_args():
		await record_walk(main)
		return
	await capture("entry",street)
	var initial: float = main.world.player.position.x
	Input.action_press("move_right")
	await create_timer(0.65).timeout
	Input.action_release("move_right")
	check(main.world.player.position.x > initial+35,"main input walks through the street")
	for x in [280.0,450.0,550.0,640.0,728.0,1050.0,1274.0,1612.0,1794.0,2000.0]:
		main.world.player.teleport_to(Vector2(x,364))
		street.camera_x = street.desired_camera_x(x)
		await create_timer(0.25).timeout
		check(street.display.visible and street.display.modulate.a == 1.0 and street.viewport == renderer,
			"same opaque 3D renderer at x=%d" % x)
		check(main.get_node("WorldViewport").render_target_update_mode == SubViewport.UPDATE_DISABLED,
			"legacy 2D rendering disabled at x=%d" % x)
		await capture("at_%d" % x,street)
	var cards: Array[Node] = street.painted_stage.find_children("*","MeshInstance3D",true,false)
	check(cards.all(func(node: MeshInstance3D) -> bool: return node.mesh is QuadMesh),"all architecture and doorways remain flat artwork")
	check(is_equal_approx(street.painted_stage.get_node("WatergateFacade").position.x,(1274.0-104)/40),"watergate stays at its original interaction")
	main.world.player.teleport_to(Vector2(416,364))
	await process_frame
	send_key(KEY_E)
	await process_frame
	check(main.ui.busy,"E opens family dialogue in the new renderer")
	main.ui.close_panel()
	main.world.player.teleport_to(Vector2(728,364))
	await process_frame
	send_key(KEY_E)
	await create_timer(0.3).timeout
	check(main.world.current_map.map_id == "workshop","E enters the existing workshop")
	check(street.display.visible and street.indoor and street.viewport == renderer,"interior uses the same 3D renderer")
	await capture("workshop",street)
	main.world.player.teleport_to(Vector2(260,364))
	await process_frame
	send_key(KEY_E)
	await process_frame
	check(main.ui.busy,"letter remains interactive")
	main.ui.close_panel()
	main.world.player.teleport_to(Vector2(624,364))
	await process_frame
	send_key(KEY_E)
	await create_timer(0.3).timeout
	check(main.world.current_map.map_id == "ancient" and not street.indoor,"workshop exit restores the ancient exterior")
	check(street.viewport == renderer and street.display.visible,"indoor return preserves the same renderer")
	var fog_before: bool = street.fog_on
	send_key(KEY_F)
	await process_frame
	check(street.fog_on != fog_before,"main fog input controls the 3D weather")
	var lamp_before: bool = street.lantern_view.visible
	send_key(KEY_L)
	await create_timer(0.12).timeout
	check(street.lantern_view.visible != lamp_before,"main lantern input controls the 3D light")
	root.get_node("GameState").record("ancient.complete")
	main.world.travel("modern","entry")
	await process_frame
	check(not street.display.visible and renderer.render_target_update_mode == SubViewport.UPDATE_DISABLED,"other eras stop the ancient renderer")
	check(main.get_node("WorldViewport").render_target_update_mode == SubViewport.UPDATE_ALWAYS,"other eras retain their view")
	print("ANCIENT RENDERER RESULT failures=",failures)
	quit(0 if failures == 0 else 1)

func check(result: bool, description: String) -> void:
	print("PASS " if result else "FAIL ",description)
	if not result:
		failures += 1

func capture(label: String,street: Node) -> void:
	await RenderingServer.frame_post_draw
	var folder := "res://.runtime/codixel_street"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var im: Image = root.get_texture().get_image()
	im.save_png(folder.path_join(label+".png"))

func send_key(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	Input.parse_input_event(event)

func record_walk(main: Node) -> void:
	var folder := "res://.runtime/codixel_street/ancient_walk"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	Input.action_press("move_right")
	Input.action_press("sprint")
	for i in range(336):
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join("%04d.png" % i))
	Input.action_release("move_right")
	Input.action_release("sprint")
	print("ANCIENT WALK frames=336 end_x=",main.world.player.position.x)
	quit()

func measure_route(main: Node) -> void:
	await create_timer(5).timeout
	var times: Array[float] = []
	var started := Time.get_ticks_usec()
	var previous := started
	Input.action_press("move_right")
	var direction := "move_right"
	while Time.get_ticks_usec()-started < 60000000:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now-previous)/1000.0)
		previous = now
		var x: float = main.world.player.position.x
		if (x > 1940 and direction == "move_right") or (x < 110 and direction == "move_left"):
			Input.action_release(direction)
			direction = "move_left" if direction == "move_right" else "move_right"
			Input.action_press(direction)
	Input.action_release(direction)
	times.sort()
	print("ANCIENT PERFORMANCE samples=%d p50=%.3fms p95=%.3fms" %
		[times.size(),times[floori(times.size()*0.5)],times[floori(times.size()*0.95)]])
	quit()
