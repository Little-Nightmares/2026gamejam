extends SceneTree

var failures := 0
var game
var heard: Array[String] = []

func _initialize() -> void:
 call_deferred("run")

func check(ok:bool,message:String) -> void:
 if not ok:
  failures+=1
  push_error(message)

func press(code:int,released:bool=false) -> void:
 var event:=InputEventKey.new()
 event.physical_keycode=code
 event.pressed=not released
 game.journey.activities.input(event)

func begin(id:String) -> void:
 game.journey.activities.cancel()
 game.journey.activities.begin(id)
 heard.clear()

func expect(id:String) -> void:
 check(id in heard,"Gameplay emits its dedicated cue: "+id)

func stop_pool() -> void:
 for player in game.sound.cue_pool:player.stop()

func run() -> void:
 game=load("res://scenes/ancient/chapter.tscn").instantiate()
 game.startup_mode="new"
 game.state.path="user://sfx_pack_test.json"
 root.add_child(game)
 await process_frame
 game.sound.cue_played.connect(func(id:String):heard.append(id))
 var mapping:Array=JSON.parse_string(FileAccess.get_file_as_string("res://tools/audio/sfx_pack.json"))
 check(mapping.size()==46,"All 46 formal effects have a registry entry.")
 for item in mapping:
  check(game.sound.CUE_TABLE.has(item.cue),"Cue registered: "+str(item.cue))
  var path:String="res://"+str(item.path)
  var stream=load(path) as AudioStreamWAV
  check(stream!=null and stream.get_length()>0.0 and stream.get_length()<=float(item.max_dur)+0.01,"Conditioned imported audio loads within duration limit: "+str(item.cue))
  check(FileAccess.file_exists(path+".import"),"Import sidecar exists: "+str(item.cue))
  check(stream.loop_mode==AudioStreamWAV.LOOP_DISABLED,"One-shot audio never loops: "+str(item.cue))
 var rhythm_path:="res://audio/bgm/night_watch_rhythm_118bpm.wav"
 var rhythm=load(rhythm_path) as AudioStreamWAV
 check(rhythm!=null and rhythm.stereo and rhythm.get_length()>0,"User-selected battle music loads as an imported stereo waveform.")
 check(FileAccess.file_exists(rhythm_path+".import"),"Battle rhythm import sidecar exists.")
 for storm in ["thunder_distant_rumble","thunder_crack_close","rain_storm_loop"]:
  var storm_path:String="res://audio/sfx/"+storm+".wav"
  var storm_stream=load(storm_path) as AudioStreamWAV
  check(storm_stream!=null and storm_stream.stereo and storm_stream.get_length()>=3.0,"Dedicated stereo storm asset loads: "+storm)
  check(FileAccess.file_exists(storm_path+".import"),"Storm import sidecar: "+storm)
 for storm in ["thunder_distant_rumble","thunder_crack_close"]:
  game.sound.cue(storm)
  expect(storm)
 check(game.sound.cue_pool.size()==4,"World effects have exactly four playback channels.")
 stop_pool()
 for id in ["on","gate_lift","alarm","gate_slam"]:game.sound.cue(id)
 var playing:=0
 for player in game.sound.cue_pool:playing+=int(player.playing)
 check(playing==4,"Four effects retain concurrent tails instead of interrupting one another.")
 heard.clear()
 game.sound.cue("rope_strain",0.03,1400)
 game.sound.cue("rope_strain",0.03,1400)
 check(heard.count("rope_strain")==1,"Held rope effects respect their 1.4 second cooldown.")
 game.sound.cue("ui_hover")
 game.sound.cue("ui_hover")
 check(heard.count("ui_hover")==1,"Hover audio respects its built-in cooldown.")
 check(game.sound.ui_effects.bus==&"UI","UI effects are routed to the UI bus.")
 game.sound.footstep(&"walk")
 game.sound.last_step=-1000
 game.sound.set_scene("modern")
 game.sound.footstep(&"walk")
 check(game.sound.effects.stream.resource_path.ends_with("footstep_modern.wav"),"Modern maps use the supplied rubber-sole footstep.")
 game.sound.last_step=-1000
 game.sound.set_scene("ancient")
 game.sound.footstep(&"walk")
 check(game.sound.effects.stream.resource_path.contains("footstep_stone_"),"Ancient maps retain the stone footstep variations.")
 check(game.sound.chapter_chime.stream.resource_path.ends_with("gaze.wav"),"Chapter titles use the formal harmonic chime.")
 game.state.step=2
 game.load_level("ancient")
 begin("bread")
 press(KEY_Q);press(KEY_E)
 var bread=game.journey.activities.minigame
 game.journey.activities.tick(1.0/60.0)
 var cold_pitch:float=bread.sizzle.pitch_scale
 for frame in range(155):game.journey.activities.tick(1.0/60.0)
 check(bread.sizzle.playing and bread.sizzle.pitch_scale>cold_pitch+0.35,"The griddle sizzle is audible and rises in pitch as the pan heats.")
 press(KEY_SPACE)
 expect("pancake_flip")
 begin("fish")
 var fish=game.journey.activities.minigame
 fish._set_aim(fish.schools[1].point)
 press(KEY_SPACE)
 press(KEY_SPACE,true)
 expect("fish_cast")
 game.journey.activities.tick(0.15)
 game.journey.activities.tick(1.10)
 expect("splash")
 begin("shuttle")
 press(KEY_SPACE)
 expect("shuttle_kick")
 game.journey.activities.cancel()
 game.load_level("workshop")
 begin("stove")
 press(KEY_SPACE)
 game.journey.activities.tick(1.0/60.0)
 press(KEY_SPACE,true)
 expect("stove_blow")
 game.journey.activities.cancel()
 game.load_level("modern")
 begin("saw")
 press(KEY_D)
 for frame in range(12):game.journey.activities.tick(1.0/60.0)
 expect("bamboo_saw")
 begin("fold")
 press(KEY_SPACE)
 expect("paper_fold")
 begin("ticket")
 press(KEY_SPACE)
 expect("ticket_punch")
 press(KEY_ENTER)
 press(KEY_F)
 expect("future_chime")
 begin("hop")
 press(KEY_SPACE)
 press(KEY_SPACE)
 expect("hop_tile")
 begin("chess")
 press(KEY_SPACE)
 expect("chess_tap")
 game.journey.activities.cancel()
 game.load_level("future")
 heard.clear()
 game.journey.activities.begin("wu_bread")
 expect("gas_ignite")
 begin("balance")
 press(KEY_SPACE)
 expect("chair_move")
 begin("stickers")
 press(KEY_SPACE)
 expect("sticker_place")
 begin("dog")
 press(KEY_SPACE)
 expect("dog_bark")
 begin("meal")
 press(KEY_SPACE)
 game.journey.activities.tick(0.45)
 expect("future_chime")
 begin("skip")
 press(KEY_SPACE)
 game.journey.activities.tick(0.8)
 press(KEY_SPACE,true)
 expect("stone_skip")
 begin("remote")
 var remote=game.journey.activities.minigame
 remote.at=remote.GATES[0]
 game.journey.activities.tick(0.02)
 expect("rc_boat_gate")
 game.journey.activities.cancel()
 # The two faulty slots stay disconnected; the healthy display still celebrates once.
 game.state.facts["future.breaker4"]=true
 game.state.facts["future.breaker5"]=true
 game.state.facts["future.power_on"]=true
 heard.clear()
 game.journey_visuals.future(game.state.facts,0.01)
 expect("lamp_on")
 game.journey_visuals.future(game.state.facts,2.6)
 game.journey_visuals.future(game.state.facts,0.5)
 check(heard.count("lamp_on")==1 and heard.count("crowd_applause")==1,"Power-on and delayed applause play once per lighting event.")
 check(not game.level.get_node("Scenery/MonumentRib").visible and not game.level.get_node("Scenery/MonumentTail").visible,"Safety-disconnected light slots remain dark.")
 heard.clear()
 game.load_level("future")
 game.journey_visuals.future(game.state.facts,3.0)
 check(not "crowd_applause" in heard and not "lamp_on" in heard,"Loading an already-powered scene does not replay the celebration.")
 game.queue_free()
 await process_frame
 await create_timer(0.5).timeout
 print("SFX_PACK_RESULT failures=%d"%failures)
 quit(1 if failures else 0)
