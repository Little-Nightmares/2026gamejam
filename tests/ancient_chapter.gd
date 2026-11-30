extends SceneTree
var failures=0
var game
func _initialize() -> void:call_deferred("run")
func check(ok:bool,message:String) -> void:
 if not ok:failures+=1;push_error(message)
func conversation() -> void:
 var guard=0
 while game.mode==game.Mode.DIALOGUE and guard<200:
  if game.hud.choices.visible and game.hud.choices.get_child_count()>0:game.hud.choices.get_child(0).pressed.emit()
  else:game.next_page()
  guard+=1
 check(guard<200,"Dialogue and choice flow terminates")
func finish_travel() -> void:
 var deadline=Time.get_ticks_msec()+5000
 while game.mode==game.Mode.TRANSITION and Time.get_ticks_msec()<deadline:
  await process_frame
 check(game.mode==game.Mode.EXPLORE,"Travel unlocks the destination")
 check(not game.hud.transition_veil.visible,"The ink veil is hidden after travel")

func ink_pair() -> Array:
 var ink:ShaderMaterial=game.hud.transition_veil.material
 return [ink.get_shader_parameter("cover_sheet"),ink.get_shader_parameter("reveal_sheet")]

func act(id:String) -> void:
 var marker=game.level.marker(id);check(marker!=null,"Authored landmark exists: "+id)
 game.player.teleport_to(Vector2(marker.position.x*40,364));game.state.x=marker.position.x*40;game.interact(marker);conversation()
func press(key:Key,down:=true) -> void:
 var event:=InputEventKey.new()
 event.physical_keycode=key;event.pressed=down
 root.push_input(event,true)

func bind_frame() -> void:
 press(KEY_SPACE);press(KEY_A)
 for i in range(38):game.update_activity(1.0/60.0)
 for i in range(3):press(KEY_D)
 press(KEY_A,false)
 conversation()

func run() -> void:
 game=load("res://scenes/ancient/chapter.tscn").instantiate();game.startup_mode="new";game.state.path="user://ancient_chapter_test.json"
 root.add_child(game);await process_frame;await physics_frame
 check(game.state.map_id=="road","New game starts on the authored road")
 check(game.level.get_node("GroundCollision/GroundShape")!=null,"Physics ground is authored in the scene")
 var start_x=game.player.position.x
 Input.action_press("move_right")
 for i in range(12):await physics_frame
 Input.action_release("move_right")
 check(game.player.position.x>start_x,"Original physics controller moves the player on authored collision")
 act("ferry")
 check(game.mode==game.Mode.TRANSITION and game.state.map_id=="road" and not game.player.controllable,"Ferry keeps the old map and locks input during cover")
 var old_level=game.level
 var repeated_key:=InputEventKey.new()
 repeated_key.pressed=true;repeated_key.physical_keycode=KEY_E
 root.push_input(repeated_key,true)
 check(game.level==old_level and game.state.step==0,"A second E cannot retrigger travel or commit story early")
 var cover_deadline=Time.get_ticks_msec()+2000
 while game.level==old_level and Time.get_ticks_msec()<cover_deadline:await process_frame
 var ink:ShaderMaterial=game.hud.transition_veil.material
 check(game.state.map_id=="ancient" and ink.get_shader_parameter("progress")==1.0,
  "The destination attaches while the ink is fully opaque")
 await finish_travel()
 var ferry_ink=ink_pair()
 check(game.state.map_id=="ancient" and game.level.width==4800,"Ancient riverbank uses compact asset-driven 5-screen layout")
 check(game.level.get_node("Scenery").get_child_count()>6,"Districts and scenery are saved scene content")
 act("arrival");check(game.state.step==2,"Arrival leads to the market")
 act("market");act("home");await finish_travel()
 var entry_ink=ink_pair()
 check(game.level.interior and game.renderer.mirror.render_target_update_mode==SubViewport.UPDATE_DISABLED,"The workshop stops exterior reflection rendering")
 game.sound.duck(false,5.0)
 check(absf(game.sound.water.volume_db+14.0)<0.01,"The workshop settles to a fourteen decibel river reduction")
 act("home");check(game.state.step==4,"Family scene leads to hands-on bamboo")
 act("bamboo");bind_frame()
 check(game.state.step==5,"Holding and binding advances the bamboo scene")
 game.travel("ancient","home_return");await finish_travel()
 var exit_ink=ink_pair()
 for phase in range(2):
  check(ferry_ink[phase]!=entry_ink[phase] and entry_ink[phase]!=exit_ink[phase] and ferry_ink[phase]!=exit_ink[phase],
   "The first three travels use all three authored ink clips at each phase")
 check(game.renderer.mirror.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"Returning outdoors restarts the reflection")
 game.sound.duck(false,5.0)
 check(absf(game.sound.water.volume_db)<0.01,"Outdoors restores the normal river level")
 act("guard")
 for i in range(40):game.update_bubbles(50)
 act("rope");press(KEY_E)
 for i in range(720):
  if not game.mooring:break
  game.update_activity(1.0/60.0)
 press(KEY_E,false)
 for i in range(40):game.update_bubbles(50)
 check(game.state.step==6,"Both daily observations precede dinner")
 game.travel("workshop");await finish_travel()
 var next_ink=ink_pair()
 check(next_ink[0]!=exit_ink[0] and next_ink[1]!=exit_ink[1],"The next shuffle cycle does not repeat the last clips")
 act("dinner");await finish_travel()
 check(game.state.step==7 and game.state.facts.get("alarm",false),"Dinner raises the documented alarm")
 act("escape");await finish_travel()
 check(game.state.step==8 and game.state.map_id=="alley","Route choice enters an independent horizontal alley")
 game.player.lantern_requested=true;game.player.teleport_to(Vector2(180,364));game.follower_x=100
 game.state.x=180;game.update_escort(0.1)
 var before=game.follower_x;game.player.lantern_requested=false;game.state.x=240;game.update_escort(1)
 check(game.follower_x==before,"Followers wait when the light is off")
 game.player.lantern_requested=true
 var exit=game.level.marker("exit");game.follower_x=exit.position.x*40-65;act("exit");await finish_travel()
 act("gate");act("white");check(game.state.step==11,"Signal precedes rope rescue")
 act("rescue");game.action_time=3.1;game.update_activity(0.01)
 check(game.state.step==12 and not game.lamps_crossed(),"Rescue starts boats; reporting early remains blocked")
 act("report")
 check(not game.gate_closing and not game.state.facts.get("gate_closed",false),"Report cannot close the gate while the boats are behind the line")
 game.update_gate(30);check(game.lamps_crossed(),"Both actual boat lights cross the gate line")
 act("report")
 var leaf:Node3D=game.level.get_node("Mechanics/GateLeaf")
 check(game.mode==game.Mode.ACTIVITY and leaf.visible and leaf.position.y>1.4,"The gate starts moving before dialogue")
 game.update_gate(0.05)
 check(game.mode==game.Mode.ACTIVITY and not game.state.facts.get("gate_closed",false),"Closure does not commit mid-drop")
 game.update_gate(1.0)
 check(game.mode==game.Mode.DIALOGUE and is_equal_approx(leaf.position.y,1.4),"Closure dialogue begins after impact")
 conversation()
 await finish_travel()
 check(game.state.step==13 and game.state.map_id=="workshop","Gate closure leads to the damaged courtyard")
 act("morning");act("promise");bind_frame()
 check(game.state.step==15,"Fish-lantern promise retains player choice")
 game.travel("ancient","gate_return");await finish_travel();act("waterline")
 check(game.state.step==16,"Waterline is the last ancient story node")
 act("ancient.cross");await finish_travel()
 check(game.state.step==17 and game.state.map_id=="modern" and game.state.facts.get("ancient.complete",false),"Ancient waterline leads to the modern ruins")
 game.state.step=7;game.travel("ancient","home_return");await finish_travel()
 game.choose_route("dock");await finish_travel()
 check(game.state.map_id=="dock" and game.level.width==1440,"Second branch is its own horizontal low quay")
 game.state.x=1200;game.follower_x=1135;game.player.teleport_to(Vector2(1200,364));game.state.results["follower_x"]=game.follower_x
 check(game.state.save()==OK,"Escort checkpoint is saved")
 var saved=game.state.read_save(game.state.path)
 check(saved.map=="dock" and saved.results.follower_x==1135,"Saved escort position and route are retained")
 var saved_level=game.level
 var loaded=await game.travel("dock","missing_spawn")
 check(not loaded and game.level==saved_level and game.player.controllable,"A missing spawn reveals the unchanged source map")
 var old_x=game.player.position.x;game.mode=game.Mode.EXPLORE
 game.toggle_preview();await process_frame
 check(is_instance_valid(game.preview),"0 opens the original ancient preview")
 game.toggle_preview();await process_frame
 check(game.player.position.x==old_x and game.state.map_id=="dock","0 restores the new chapter without changing its state")
 game.queue_free();await process_frame;await create_timer(0.25).timeout
 print("ANCIENT_CHAPTER_RESULT failures=%d"%failures);quit(1 if failures else 0)
