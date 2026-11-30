extends SceneTree

var shell
var failures := 0
var capture := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func saved_map(id: String) -> void:
	var state = shell.SaveState.new()
	state.path = shell.checkpoint_path
	state.map_id = id
	state.step = 17
	state.x = 2980 if id == "future" else 500
	state.facts = {"chapter.seen.road": true, "chapter.seen.ancient": true, "chapter.seen.modern": true, "chapter.seen.future": true}
	check(state.save() == OK, "The isolated title checkpoint is valid.")

func still(name: String) -> void:
	if not capture: return
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("res://.runtime/title_v3_" + name + ".png")

func wait_start() -> void:
	var deadline := Time.get_ticks_msec() + 15000
	while shell._starting and Time.get_ticks_msec() < deadline:
		await process_frame
	check(not shell._starting and is_instance_valid(shell.game), "The title push and ink handoff finish within a bounded time.")

func run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	if capture: root.size = Vector2i(1920, 960)
	shell = load("res://scenes/ancient/game.tscn").instantiate()
	shell.checkpoint_path = "user://title_art_test.json"
	shell.preferences.path = "user://title_art_settings.cfg"
	for suffix in ["", ".bak", ".tmp"]:
		var path: String = shell.checkpoint_path + suffix
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	root.add_child(shell)
	await process_frame
	check(shell.screen == "title" and not is_instance_valid(shell.game), "The live title never creates a game chapter early.")
	check(not shell.panel_bg.visible and shell.era_rail.visible and shell.seal.visible, "Title layout uses native cultural marks and no centered panel.")
	if DisplayServer.get_name() == "headless":
		check(shell.title_art.get_child_count() == 0, "Headless titles allocate no 3D stage or soundscape.")
		for id in ["modern", "ferry_deck", "future", "road"]:
			shell.title_art.configure_for_map(id)
			check(shell.title_art.get_child_count() == 0, "Headless era selection remains allocation-free.")
		shell.start_game("new")
		check(is_instance_valid(shell.game) and shell.game.state.map_id == "road", "Headless New Game remains synchronous.")
		shell.return_to_title()
	else:
		await create_timer(0.9).timeout
		check(shell.title_art.live and shell.title_art.era == "ancient", "Default title renders the ancient landmark.")
		var viewports: Array[Node] = shell.find_children("*", "SubViewport", true, false)
		check(not viewports.is_empty(), "The windowed title runs the existing ink simulation.")
		for viewport: SubViewport in viewports:
			check(viewport.disable_3d and viewport.get_parent() == shell.title_art, "Title viewports are confined to the 2D ink simulation.")
		check(shell.title_art.material_bg.get_shader_parameter("era_theme") == 0, "The default poster uses the ancient ink palette.")
		check(shell.title_art.title_music.playing and shell.title_art.title_river.playing, "The title has a live music and river soundscape.")
		check(shell._center.position.x > 80 and shell._center.position.x < 90, "Editorial title is docked in the left margin.")
		var bounds: Rect2 = shell._panel.get_global_rect()
		check(bounds.position.x >= 48 and bounds.position.y >= 30 and bounds.end.y < shell.menu_root.size.y - 20, "The actual title panel and all text remain inside the visible frame.")
		await still("ancient")
		saved_map("modern")
		shell.show_title()
		await create_timer(0.7).timeout
		check(shell.title_art.era == "modern" and shell.era_rail.active_era == 1, "A modern save selects the old ferry and second era notch.")
		check(shell.title_art.material_bg.get_shader_parameter("era_theme") == 1, "Modern saves select the restrained dusk palette.")
		await still("modern")
		var stage_id: int = shell.title_art.get_instance_id()
		var t: float = shell.title_art.elapsed
		shell.open_settings("title")
		await create_timer(0.35).timeout
		check(shell.title_art.get_instance_id() == stage_id and shell.title_art.elapsed > t, "The settings submenu keeps the same live world moving.")
		check(shell.panel_bg.visible and not shell.era_rail.visible and not shell.seal.visible, "Submenus restore their centered ink panel.")
		await still("settings")
		shell.menu_buttons.back.pressed.emit()
		await process_frame
		check(root.gui_get_focus_owner() == shell.menu_buttons.settings, "Returning from settings restores keyboard focus.")
		saved_map("future")
		shell.show_title()
		await create_timer(0.7).timeout
		check(shell.title_art.era == "future" and shell.era_rail.active_era == 2, "A future save selects the fish-lantern exhibition and third notch.")
		check(shell.title_art.material_bg.get_shader_parameter("era_theme") == 2, "Future saves select the restrained indigo palette.")
		await still("future")
		shell.start_game("continue")
		shell.start_game("new")
		await wait_start()
		check(shell.game.state.map_id == "future", "A duplicate start cannot replace the selected Continue action.")
		check(not shell.title_art.live and shell.title_art.get_child_count() == 0, "Starting the game releases the title world and soundscape.")
		shell.open_pause()
		await process_frame
		check(shell._center.visible and shell.panel_bg.visible, "The pause menu remains visible after a cinematic start.")
		shell.resume_game()
		shell.return_to_title()
		await create_timer(0.4).timeout
		check(not is_instance_valid(shell.game) and shell.title_art.live, "Returning to title rebuilds the stage independently of gameplay.")
		shell.start_game("new")
		var deadline := Time.get_ticks_msec() + 12000
		while (not is_instance_valid(shell.game) or not shell.game.hud.title_active) and Time.get_ticks_msec() < deadline:
			await process_frame
		check(is_instance_valid(shell.game) and shell.game.hud.title_active, "New Game hands opaque ink to the unskippable prologue card.")
		await create_timer(0.7).timeout
		await still("first_chapter")
		await wait_start()
		check(shell.game.state.map_id == "road" and shell.game.state.facts.get("chapter.seen.road", false), "The first chapter plays once and releases control.")
		shell.return_to_title()
	shell.title_art.teardown()
	shell.title_art.teardown()
	check(shell.title_art.get_child_count() == 0 and not shell.title_art.live, "Repeated teardown is safe.")
	shell.queue_free()
	await process_frame
	await create_timer(0.6).timeout
	print("TITLE_MENU_RESULT failures=%d" % failures)
	quit(1 if failures else 0)
