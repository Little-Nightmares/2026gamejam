extends SceneTree

var failures := 0
var game
var voices := 0
var capture := false

func _initialize() -> void:
 call_deferred("run")

func check(ok:bool,message:String) -> void:
 if not ok:
  failures+=1
  push_error(message)

func key(code:int) -> void:
 var event:=InputEventKey.new()
 event.keycode=code
 event.physical_keycode=code
 event.pressed=true
 root.push_input(event,true)

func wait_intro() -> void:
 var deadline:=Time.get_ticks_msec()+6500
 while game.mode==game.Mode.TRANSITION and Time.get_ticks_msec()<deadline:
  await process_frame
 check(game.mode==game.Mode.EXPLORE and not game.hud.title_active,"Title finishes and restores exploration within its timing budget.")

func still(name:String) -> void:
 if not capture:return
 await process_frame
 await process_frame
 root.get_texture().get_image().save_png("res://.runtime/narrative_"+name+".png")

func run() -> void:
 capture="--capture" in OS.get_cmdline_user_args()
 if capture:root.size=Vector2i(1920,960)
 game=load("res://scenes/ancient/chapter.tscn").instantiate()
 game.startup_mode="new"
 game.state.path="user://narrative_staging_test.json"
 # Avoid startup presentation so the test can explicitly exercise real timing.
 for id in game.CHAPTER_TITLES:game.state.facts["chapter.seen."+id]=true
 root.add_child(game)
 await process_frame
 # Let the audio mixing thread start the newly selected scene track.
 await create_timer(0.15).timeout
 game.hud.instant_narrative=false
 game.hud.voice_blip.connect(func(_who:String):voices+=1)
 game.pages=["阿秀：（轻声）饼不等人，人急了饼就糊了。","旅人：好。"]
 game.page_index=0
 game.mode=game.Mode.DIALOGUE
 game.player.controllable=false
 game.show_page()
 check(game.hud.typing,"Focused dialogue starts with typewriter playback.")
 var music_before:float=game.sound.music.get_playback_position()
 await create_timer(0.15).timeout
 check(game.sound.music.playing and game.sound.music.get_playback_position()>music_before+0.04,"Story playback keeps BGM advancing.")
 check(game.sound.music.volume_db>=-0.01,"Dialogue does not duck the BGM volume.")
 var deadline:=Time.get_ticks_msec()+2500
 while game.hud.typing and Time.get_ticks_msec()<deadline:await process_frame
 check(game.sound.music_filter!=null and game.sound.music_filter.cutoff_hz<2600.0,"Dialogue muffles the music with a low-pass filter.")
 check(voices>0,"Spoken Chinese characters generate soft voice blips.")
 check(not game.hud.body.get_parsed_text().contains("[color"),"Stage directions are rendered rather than shown as markup.")
 await still("dialogue")
 game.show_page()
 key(KEY_SPACE)
 check(game.page_index==0 and not game.hud.typing,"The first advance reveals the full sentence without turning the page.")
 key(KEY_ENTER)
 check(game.page_index==1,"A second advance turns exactly one page.")
 game.finish_dialogue()
 game.source["test.long_speech"]=[{"text":"阿秀："+"饼不等人，人急了饼就糊了。".repeat(10)}]
 game.speak("test.long_speech",Callable())
 game.next_page()
 check(game.hud.speaker.text=="阿秀","Long speeches retain their speaker and voice on continuation pages.")
 game.finish_dialogue()
 var before:=voices
 game.hud.show_page("","只有河水流过石阶。")
 game.hud._tick_text(3.0)
 check(voices==before,"Narration stays silent.")
 game.hud.show_page("阿秀","（压低声音补一句）")
 game.hud._tick_text(3.0)
 check(voices==before,"Stage directions stay silent.")
 game.hud.close_dialogue()
 check(game.sound.voice_enabled and is_equal_approx(game.sound.voice.volume_db,-15.0),"Voice blips use the stronger soft default volume.")
 check(game.sound.voice_pitch("陈伯")<game.sound.voice_pitch("阿囡"),"Speaker profiles preserve the intended pitch differences.")
 var facts:Dictionary=game.state.facts.duplicate(true)
 var step:int=game.state.step
 game.replay_chapter_intro("modern")
 var title_deadline:=Time.get_ticks_msec()+2000
 while not game.hud.title_active and Time.get_ticks_msec()<title_deadline:await process_frame
 check(game.hud.title_active and not game.player.controllable,"A manual replay locks exploration while the chapter title is visible.")
 for code in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE,KEY_E,KEY_F9,KEY_0]:key(code)
 var click:=InputEventMouseButton.new()
 click.button_index=MOUSE_BUTTON_LEFT
 click.pressed=true
 root.push_input(click,true)
 check(game.mode==game.Mode.TRANSITION and game.hud.title_active,"Advance, pause, click and debug inputs cannot skip a chapter title.")
 await create_timer(0.75).timeout
 await still("chapter_title")
 await wait_intro()
 check(game.state.facts==facts and game.state.step==step,"Manual title replay changes neither story progress nor first-entry flags.")
 game.hud.instant_narrative=true
 game.state.facts.erase("chapter.seen.ancient")
 game.travel("ancient")
 await wait_intro()
 check(game.state.facts.get("chapter.seen.ancient",false),"A natural first arrival marks the chapter only after playback.")
 check(game.state.save()==OK,"First-entry chapter flags can be saved.")
 var saved=game.Save.new()
 saved.path=game.state.path
 check(saved.load_save() and saved.facts.get("chapter.seen.ancient",false),"Chapter flags survive loading the checkpoint.")
 game.load_level("workshop")
 game.load_level("ancient")
 check(game.mode==game.Mode.EXPLORE and not game.hud.title_active,"Re-entering the same era does not replay its title.")
 game.state.step=2
 game.place_player(1325,1)
 game.stage_speaker("阿秀")
 check(is_instance_valid(game.dialogue_actor),"The speaker resolves to the actor on the current floor.")
 game.mode=game.Mode.DIALOGUE
 game._process(0.02)
 check(game.renderer.shot_x>0.0,"Focused dialogue frames the player and the resolved speaker.")
 game.finish_dialogue()
 check(not is_instance_valid(game.dialogue_actor),"Leaving dialogue releases the actor staging target.")
 game.bubble_pages.clear()
 game.ambient_cooldown=0.0
 game.update_ambient_lines()
 check(game.state.facts.get("ambient.heard.market.0",false) and game.player.controllable,"A nearby script excerpt plays without locking movement.")
 game.bubble_pages.clear()
 game.ambient_cooldown=0.0
 game.update_ambient_lines()
 check(game.bubble_pages.is_empty(),"Ambient script excerpts play only once per journey.")
 if capture:
  game.state.step=2
  game.load_level("ancient")
  game.place_player(1325,1)
  game.activity_reaction("阿秀：饼不等人，人急了饼就糊了。",Vector3(33.1,0,0))
  await create_timer(0.6).timeout
  await still("walk_bubble")
 game.bubble_pages.clear()
 game.hud.hide_bubble()
 game.state.step=12
 game.hud.instant_narrative=false
 game.mode=game.Mode.ACTIVITY
 game.gate_closing=true
 game.level.get_node("Mechanics/GateLeaf").position.y=1.41
 game.update_gate(0.1)
 check(game.gate_impact_remaining>0.0 and game.mode==game.Mode.ACTIVITY,"Gate impact holds its visual beat before dialogue.")
 key(KEY_ESCAPE)
 check(game.mode==game.Mode.ACTIVITY,"Gate impact cannot be dismissed by Escape.")
 game.update_gate(1.3)
 check(game.mode==game.Mode.DIALOGUE,"Gate closure dialogue follows the impact beat.")
 game.finish_dialogue()
 game.queue_free()
 await process_frame
 await create_timer(0.25).timeout
 print("NARRATIVE_STAGING_RESULT failures=%d"%failures)
 quit(1 if failures else 0)
