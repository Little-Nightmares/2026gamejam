extends SceneTree

var shell
var failures:=0
var output:="res://.runtime"
var window_size:=Vector2i(1920,960)

func _initialize() -> void:
 call_deferred("run")

func check(ok:bool,message:String) -> void:
 if ok:return
 failures+=1
 push_error(message)

func save_frame(path:String) -> void:
 var image:=root.get_texture().get_image()
 check(image!=null and image.get_size()==window_size,"Capture has the requested window size")
 if image!=null:check(image.save_png(path)==OK,"Cannot write "+path)

func settle(seconds:float=0.16) -> void:
 await create_timer(seconds).timeout
 await RenderingServer.frame_post_draw

func shot(id:String,map_id:String,x:float,floor_id:int=1,step:int=0,facts:Dictionary={}) -> void:
 var game=shell.game
 game.state.step=step
 game.state.facts=facts.duplicate()
 check(game.load_level(map_id,"entry",x-70,Callable(),floor_id),"Cannot load "+map_id)
 game.save_pending=false
 await settle(0.64)
 save_frame(output+"/"+id+".png")

func stand_at(id:String) -> void:
 var game=shell.game
 var marker=game.level.marker(id)
 game.player.teleport_to(Vector2(marker.position.x*40,364-game.level.floor_height*40.0))
 game.state.x=game.player.position.x
 game.renderer.enter(game.level)
 await settle(0.22)

func interact() -> void:
 var key:=InputEventKey.new()
 key.pressed=true;key.physical_keycode=KEY_E
 root.push_input(key,true)

func finish_dialogue() -> void:
 var game=shell.game
 for i in range(64):
  if game.mode!=game.Mode.DIALOGUE:return
  game.next_page()
 check(false,"Dialogue did not finish")

func record_travel(id:String,destination:String) -> void:
 var game=shell.game
 var folder:=output+"/"+id
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
 save_frame(folder+"/000.png")
 interact()
 if game.mode==game.Mode.DIALOGUE:finish_dialogue()
 check(game.mode==game.Mode.TRANSITION,"Interactive travel did not start: "+id)
 for i in range(1,151):
  await RenderingServer.frame_post_draw
  save_frame(folder+"/%03d.png"%i)
  if game.mode!=game.Mode.TRANSITION:break
 check(game.mode==game.Mode.EXPLORE and game.state.map_id==destination,"Interactive travel did not reach "+destination)

func check_walking_audio() -> void:
 var game=shell.game
 game.player.lantern_requested=false
 Input.action_press("move_right")
 for i in range(120):
  await physics_frame
  if game.sound.effects.playing:break
 var footstep:AudioStream=game.sound.effects.stream
 var key:=InputEventKey.new()
 key.pressed=true;key.physical_keycode=KEY_L
 root.push_input(key,true)
 check(footstep!=null and game.sound.effects.playing and game.sound.effects.stream==footstep and game.sound.world_cues.playing
  and game.sound.world_cues.stream.resource_path.ends_with("/lantern_on.wav"),
  "Lighting the lantern while walking leaves the footstep playing")
 Input.action_release("move_right")

func record_staging() -> void:
 var game=shell.game
 game.state.step=11
 game.state.facts={"alarm":true,"white":true}
 game.load_level("ancient","gate_return")
 await stand_at("rescue")
 interact()
 check(game.mode==game.Mode.ACTIVITY,"Long-rope activity did not start")
 Input.action_press("ancient_interact")
 await settle(3.25)
 Input.action_release("ancient_interact")
 var rescued:bool=game.state.step==12 and game.state.facts.get("rope_rescue",false)
 check(rescued,"Holding E did not complete the long rope")
 if not rescued:return
 await stand_at("report")
 var deadline:=0
 while not game.lamps_crossed() and deadline<24:
  await create_timer(1.0).timeout
  deadline+=1
 check(game.lamps_crossed(),"Rescue boats did not cross")
 if not game.lamps_crossed():return
 var folder:=output+"/gate_close"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
 save_frame(folder+"/000.png")
 interact()
 for i in range(1,91):
  await RenderingServer.frame_post_draw
  save_frame(folder+"/%03d.png"%i)
  if game.mode==game.Mode.DIALOGUE:break
 check(game.mode==game.Mode.DIALOGUE and game.state.facts.get("gate_closed",false),"Gate did not fall into post-impact dialogue")
 await settle(0.4)
 save_frame(output+"/ancient_gate_impact.png")
 finish_dialogue()
 await settle(0.75)
 check(game.state.map_id=="workshop","Post-gate dialogue did not reach the workshop")
 game.state.step=15
 game.load_level("ancient","gate_return")
 await stand_at("waterline")
 interact()
 await settle()
 save_frame(output+"/ancient_waterline_dialogue.png")
 finish_dialogue()
 await settle(1.6)
 check(game.state.step==16 and game.renderer.camera.fov>game.renderer.base_fov,"Waterline ending did not pull back")
 save_frame(output+"/ancient_waterline_wide.png")

func motion_frames(name:String,frames:int) -> void:
 var folder:=output+"/"+name
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
 for frame in range(frames):
  await RenderingServer.frame_post_draw
  save_frame(folder+"/%03d.png"%frame)

func record_journey_motion() -> void:
 var game=shell.game
 game.state.step=12
 game.state.facts={"alarm":true,"white":true,"rope_rescue":true}
 game.state.results={"boats":[104.8,105.4]}
 check(game.load_level("ancient","entry",4360),"Capture loads the watergate rescue.")
 await motion_frames("watergate_boats",100)
 check(game.lamps_crossed(),"Both rescue boats cross the line in the recorded shot.")
 game.state.step=17
 game.state.facts={"modern.crisis_resolved":true}
 game.state.results={}
 check(game.load_level("ferry_deck","entry",495),"Capture loads the last ferry.")
 await settle(6.0)
 await motion_frames("ferry_under_bridge",96)
 game.state.facts={"modern.complete":true,"future.archive_seen":true}
 check(game.load_level("future","entry",3280,Callable(),2),"Capture loads the second floor.")
 await settle()
 game.journey.move_to_floor("future.east3")
 await motion_frames("east_lift",65)
 check(game.state.floor_id==3,"The recorded lift reaches the skybridge.")
 game.state.facts.merge({"future.breaker4":true,"future.breaker5":true,"future.power_on":true,"future.lantern_lit":true})
 check(game.load_level("future","entry",2980),"Capture loads the epilogue.")
 await settle(1.7)
 interact()
 await motion_frames("ending_gaze",90)
 check(game.gaze_active,"The epilogue uses the riverbank camera.")

func record_city_pass(id:String,map_id:String,x:float,floor_id:int,step:int) -> void:
 var game=shell.game
 game.state.step=step
 game.state.facts={}
 check(game.load_level(map_id,"entry",x,Callable(),floor_id),"Capture loads "+map_id)
 await settle(0.30)
 var folder:=output+"/"+id
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
 for frame in range(108):
  if frame==38:Input.action_press("move_right")
  if frame==59:Input.action_release("move_right")
  await RenderingServer.frame_post_draw
  save_frame(folder+"/%03d.png"%frame)
 Input.action_release("move_right")

func run() -> void:
 var args:=OS.get_cmdline_user_args()
 if "--alternate" in args:
  window_size=Vector2i(1280,800)
  root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
 if "--journey-motion" in args or "--city-reel" in args:window_size=Vector2i(960,480)
 var output_arg:=args.find("--output")
 if output_arg>=0 and output_arg+1<args.size():output=args[output_arg+1]
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
 root.size=window_size
 shell=load("res://scenes/ancient/game.tscn").instantiate()
 shell.checkpoint_path="user://ancient_capture.json"
 root.add_child(shell)
 await process_frame
 shell.start_game("new")
 if "--city-reel" in args:
  await record_city_pass("ancient_market","ancient",1410,1,2)
  await record_city_pass("modern_foodhall","modern",1160,1,17)
  await record_city_pass("future_archive","future",2820,1,17)
 elif "--city-stills" in args:
  await shot("01_ancient_quay","ancient",540,1,1)
  await shot("02_ancient_market","ancient",1460,1,2)
  await shot("03_ancient_watergate","ancient",4380,1,12,{"alarm":true,"white":true,"rope_rescue":true})
  await shot("04_modern_pier","modern",390,1,17)
  await shot("05_modern_foodhall","modern",1320,1,17)
  await shot("06_modern_community","modern",2180,1,17)
  await shot("07_future_quiet_zone","future",1270,1,17)
  await shot("08_future_archive","future",2940,1,17,{"modern.complete":true,"future.console":true})
  await shot("09_future_skybridge","future",2460,3,17)
 elif "--journey-motion" in args:
  await record_journey_motion()
 elif "--sequence" in args:
  await stand_at("ferry")
  await record_travel("ferry","ancient")
  shell.game.state.step=3
  await stand_at("home")
  await record_travel("enter_workshop","workshop")
  await stand_at("exit")
  await record_travel("leave_workshop","ancient")
  await check_walking_audio()
  if "--alternate" not in args and "--ink-only" not in args:await record_staging()
 else:
  await shot("01_road_ferry","road",2090)
  await shot("02_ancient_quay","ancient",748,1,1)
  await shot("03_ancient_market","ancient",1310,1,2)
  await shot("04_ancient_watergate","ancient",4390,1,12,{"alarm":true,"white":true,"rope_rescue":true})
  await shot("05_workshop","workshop",635,1,4)
  await shot("06_ancient_alley","alley",760,1,8,{"alarm":true})
  await shot("07_ancient_low_quay","dock",780,1,8,{"alarm":true})
  var modern:={"ancient.complete":true,"modern.watergate":true,"modern.pier":true}
  await shot("08_modern_foodhall_1f","modern",1390,1,17,modern)
  await shot("09_modern_foodhall_2f","modern",1400,2,17,modern)
  await shot("10_modern_bridge_ramp","modern",3290,2,17,modern)
  modern.merge({"modern.started":true,"modern.crisis":true,"modern.push":true,"modern.lamp1":true,"modern.lamp2":true,"modern.lamp3":true})
  await shot("11_modern_long_table","modern",2560,1,17,modern)
  await shot("12_modern_ferry_deck","ferry_deck",485,1,17,{"modern.crisis_resolved":true})
  var future:={"modern.complete":true,"future.visited_street":true,"future.console":true}
  await shot("13_future_cabinet","future",2990,1,17,future)
  await shot("14_future_street_2f","future",550,2,17,future)
  await shot("15_future_skybridge_3f","future",3040,3,17,future)
  future.merge({"future.archive_seen":true,"future.alarm":true})
  await shot("16_future_fault","future",3860,1,17,future)
  future.merge({"future.breaker4":true,"future.breaker5":true,"future.power_on":true,"future.lantern_lit":true})
  await shot("17_future_monument","future",3820,1,17,future)
  await shot("18_modern_ferry_queue","modern",430,1,17,{"ancient.complete":true,"modern.started":true,"modern.crisis":true})
 shell.return_to_title()
 shell.queue_free()
 await process_frame
 await create_timer(0.25).timeout
 print("ANCIENT_CAPTURE ok=",failures==0)
 quit(0 if failures==0 else 1)
