extends SceneTree
var failures=0
func _initialize() -> void:call_deferred("run")
func check(ok:bool,message:String) -> void:
 if not ok:failures+=1;push_error(message)
func run() -> void:
 var shell=load("res://scenes/ancient/game.tscn").instantiate();shell.checkpoint_path="user://ancient_ui_test.json";shell.preferences.path="user://ancient_ui_settings.cfg"
 for file in [shell.checkpoint_path,shell.checkpoint_path+".bak"]:
  if FileAccess.file_exists(file):DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
 root.add_child(shell);await process_frame
 check(shell.screen=="title" and not is_instance_valid(shell.game),"Startup stops at the functional title")
 check(shell.menu_buttons["continue"].disabled,"No invalid Continue entry")
 shell.menu_buttons["new"].pressed.emit();await process_frame
 check(shell.game.state.map_id=="road","New Game enters the documented prologue")
 await create_timer(0.12,true).timeout
 var music=shell.game.sound.music
 var music_before=music.get_playback_position()
 shell.open_pause();var before=shell.game.player.position.x
 Input.action_press("move_right");await create_timer(0.15,true).timeout;Input.action_release("move_right")
 check(paused and shell.game.player.position.x==before,"Pause freezes actual player physics")
 check(music.playing and not music.stream_paused and music.get_playback_position()>music_before+0.04,"Esc pause keeps BGM playback advancing")
 shell.open_settings("pause");await process_frame
 music_before=music.get_playback_position()
 await create_timer(0.15,true).timeout
 check(music.get_playback_position()>music_before+0.04,"Pause settings also keep BGM advancing")
 await create_timer(0.35,true).timeout
 check(shell.game.sound.music_filter.cutoff_hz<1400.0,"Pause and its settings pages muffle BGM while playback continues")
 shell.menu_body.get_child(0).get_child(1).value=42;shell.menu_buttons["back"].pressed.emit();await process_frame
 check(shell.preferences.volumes.Master==0.42,"Settings save while gameplay remains paused")
 check(shell.screen=="pause" and root.gui_get_focus_owner()==shell.menu_buttons["settings"],"Submenu restores keyboard focus")
 shell.save_checkpoint();shell.resume_game()
 await create_timer(0.7,true).timeout
 check(shell.game.sound.music_filter.cutoff_hz>17000.0,"Resuming exploration smoothly restores the open music filter")
 var filter=shell.game.sound.music_filter
 shell.return_to_title();await process_frame
 check(is_equal_approx(filter.cutoff_hz,18000.0),"Leaving the game restores the shared music filter")
 check(not shell.menu_buttons["continue"].disabled,"Continue reads the new ancient checkpoint")
 shell.new_game();check(shell.screen=="confirm","New Game confirms replacement")
 shell.menu_buttons["cancel"].pressed.emit();await process_frame
 shell.menu_buttons["continue"].pressed.emit();await process_frame
 check(shell.game.state.map_id=="road","Continue reloads the same chapter")
 shell.return_to_title();await process_frame;shell.queue_free();await process_frame;await create_timer(0.25).timeout
 print("ANCIENT_UI_RESULT failures=%d"%failures);quit(1 if failures else 0)
