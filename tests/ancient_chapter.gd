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

func advance_puzzle(seconds:float) -> void:
 for i in roundi(seconds*60):
  if not game.puzzle:break
  game.update_activity(1.0/60.0)

func move_cursor(at:Vector2) -> void:
 var event:=InputEventMouseMotion.new()
 event.position=game.puzzle.stage.get_global_transform_with_canvas()*at
 root.push_input(event,true)

func click(at:Vector2, down:=true) -> void:
 var event:=InputEventMouseButton.new()
 event.position=game.puzzle.stage.get_global_transform_with_canvas()*at
 event.button_index=MOUSE_BUTTON_LEFT
 event.pressed=down
 root.push_input(event,true)

func rub() -> void:
 var puzzle=game.puzzle
 check(puzzle!=null and puzzle.kind=="rubbing","An authored marker opens the stone examination.")
 if not puzzle:return
 press(KEY_SPACE)
 check(not puzzle.done,"Unlit stone cannot be collected from afar.")
 move_cursor(puzzle.MARKS[puzzle.clue])
 press(KEY_SPACE)
 advance_puzzle(0.02)

func flash(seconds:float) -> void:
 press(KEY_SPACE)
 advance_puzzle(seconds)
 press(KEY_SPACE,false)

func bind_frame() -> void:
 press(KEY_SPACE);press(KEY_A)
 for i in range(38):game.update_activity(1.0/60.0)
 press(KEY_D);press(KEY_A,false)
 for i in range(3150):game.update_activity(1.0/60.0)
 press(KEY_W);press(KEY_T);press(KEY_ESCAPE)
 conversation()

func run() -> void:
 game=load("res://scenes/ancient/chapter.tscn").instantiate();game.startup_mode="new";game.state.path="user://ancient_chapter_test.json"
 root.add_child(game);await process_frame;await physics_frame
 check(game.state.map_id=="road","New game starts on the authored road")
 check(game.level.get_node("GroundCollision/GroundShape")!=null,"Physics ground is authored in the scene")
 check_road_contacts()
 var start_x=game.player.position.x
 Input.action_press("move_right")
 for i in range(24):await physics_frame
 check(is_equal_approx(game.player.velocity.x,182.0),"The traveler reaches the single walking speed")
 check(game.player.artwork.animation==&"walk","Sustained movement shows the walking loop")
 check(not InputMap.has_action(&"sprint") and not game.hud.has_node("Stamina"),"Exploration has neither sprint input nor a stamina bar")
 Input.action_release("move_right")
 check(game.player.position.x>start_x,"Original physics controller moves the player on authored collision")
 var frames:SpriteFrames=game.player.artwork.sprite_frames
 check(frames.get_frame_count(&"idle")==4 and frames.get_frame_count(&"walk")==16 and frames.get_frame_count(&"turn")==6,
  "The traveler loads all three walking-only clips")
 act("stele");rub()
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
 act("workshop.rubbing");rub()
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
 check(game.state.facts.get("guard") and game.state.step==5 and game.mode==game.Mode.EXPLORE and game.puzzle==null,"The mandatory guard conversation credits the visit and leaves the rubbing optional.")
 check("已看值房" in game.Story.objective(game.state) and game.Story.waiting_destination(game.state)=="rope","After the guard-first route, the HUD and active marker point to the mooring.")
 check(not game.available_landmark(game.level.marker("guard")),"A completed guard visit does not ask to be repeated.")
 act("guard.rubbing");rub()
 check(game.state.ancient_trace("hydrology_rubbings",{}).size()==3,"All three surveyed sites reach the book.")
 press(KEY_J)
 var book=game.puzzle
 check(book!=null and game.mode==game.Mode.ACTIVITY,"J opens the shared journal.")
 press(KEY_TAB)
 check(book.tab==1,"The lantern lexicon is reachable via keyboard.")
 click(Vector2(473,88))
 check(book.tab==2,"The timeline tab is reachable with the mouse.")
 press(KEY_1)
 press(KEY_SPACE);press(KEY_DOWN);press(KEY_SPACE);press(KEY_DOWN);press(KEY_SPACE);press(KEY_ENTER)
 check(not game.state.ancient_trace("hydrology_deduced",false),"Incorrect order offers a correction.")
 for i in range(3):press(KEY_BACKSPACE)
 click(book.card(2).get_center())
 click(book.card(0).get_center())
 click(book.card(1).get_center())
 press(KEY_ENTER);press(KEY_J)
 check(game.mode==game.Mode.EXPLORE and game.state.ancient_trace("hydrology_deduced",false),"Correct order persists and closing restores movement.")
 act("rope");press(KEY_E)
 for i in range(720):
  if not game.mooring:break
  game.update_activity(1.0/60.0)
 press(KEY_E,false)
 for i in range(2460):game.update_activity(1.0/60.0)
 press(KEY_T);press(KEY_ENTER);game.update_activity(0.01)
 for i in range(40):game.update_bubbles(50)
 check(game.state.step==6,"Both daily observations precede dinner")
 game.travel("workshop");await finish_travel()
 var next_ink=ink_pair()
 check(next_ink[0]!=exit_ink[0] and next_ink[1]!=exit_ink[1],"The next shuffle cycle does not repeat the last clips")
 act("dinner");await finish_travel()
 check(game.state.step==7 and game.state.facts.get("alarm",false) and game.player.controllable,"Guard-first dinner returns with the alarm and restores control.")
 act("escape");await finish_travel()
 check(game.state.step==8 and game.state.map_id=="alley","Route choice enters an independent horizontal alley")
 game.player.lantern_requested=true;game.player.teleport_to(Vector2(180,364));game.follower_x=100
 game.state.x=180;game.update_escort(0.1)
 var before=game.follower_x;game.player.lantern_requested=false;game.state.x=240;game.update_escort(1)
 check(game.follower_x==before,"Followers wait when the light is off")
 game.player.lantern_requested=true
 game.state.x=600;game.follower_x=560
 var life_stock:Dictionary=game.state.life_loop().duplicate(true)
 life_stock.upgrades["shade"]=true
 check(game.state.set_ancient_trace("life_loop",life_stock),"The glass shield is valid persistent equipment.")
 game.escort.age=4.5
 game.escort.steadiness=1.0
 game.update_escort(1.0)
 check(is_equal_approx(game.escort.steadiness,0.715) and "灯罩护住了火苗" in game.escort.status.text,"The glass shield halves the exposed lantern loss and credits the gift.")
 game.state.traces.ancient.erase("life_loop")
 game.escort.steadiness=1.0
 game.escort.age=4.5
 game.update_escort(1.82)
 check(not game.player.lantern_requested and game.escort.scared,"Open ground gust extinguishes the lamp without resetting the route.")
 game.state.x=690;game.follower_x=640
 press(KEY_L);game.update_escort(0.65)
 check(not game.escort.scared and game.escort.seen,"A lit shelter calms the child and reveals the stepping stones.")
 var exit=game.level.marker("exit");game.follower_x=exit.position.x*40-65;act("exit");await finish_travel()
 act("gate");act("white")
 for i in range(3):flash(0.15)
 check(not game.puzzle.echo_good and game.state.step==10,"A wrong code stays in the signal window.")
 advance_puzzle(1.0)
 flash(0.41);flash(0.36);flash(0.15)
 check(game.puzzle.echo_good and game.puzzle.response>0.0,"The threshold has no dead zone and starts the tower response.")
 press(KEY_ESCAPE)
 check(game.state.step==11 and game.state.ancient_trace("white_signal",[]).size()==3,"Long short short earns the watchtower reply.")
 act("rescue")
 var hauling=game.puzzle
 press(KEY_SPACE);advance_puzzle(3.20)
 var before_peak:float=hauling.boats[0]
 advance_puzzle(1.2)
 check(hauling.boats[0]<before_peak and hauling.tension>0.7,"Pulling into the surge slips and tightens both lines.")
 press(KEY_SPACE,false)
 for i in range(2000):
  if not game.puzzle:break
  press(KEY_SPACE,hauling._falling_wave())
  game.update_activity(1.0/60.0)
 check(game.state.ancient_trace("rope_rescue_completed",false),"Pausing for crests brings both boats in.")
 check(game.state.step==12 and not game.lamps_crossed(),"Rescue starts boats; reporting early remains blocked")
 act("report");press(KEY_SPACE)
 check(not game.gate_closing and not game.state.facts.get("gate_closed",false),"Report cannot close the gate while the boats are behind the line")
 advance_puzzle(9);press(KEY_SPACE);game.update_activity(0.02)
 check(game.lamps_crossed() and game.state.ancient_trace("gate_lamps_confirmed",false),"Both lamps cross and world boats are synchronized before descent.")
 check(is_instance_valid(game.watch_stage) and game.watch_stage.rules.story,"The report opens the three-watch scene before closing the gate.")
 press(KEY_ESCAPE);press(KEY_4);press(KEY_2)
 game.watch_stage.tick(2.3);press(KEY_ENTER)
 check(game.state.ancient_trace("night_watch").story.result=="retreat","The optional people-first branch returns to the original gate sequence.")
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
 game.travel("ancient","gate_return");await finish_travel();act("waterline");conversation()
 var wall=game.puzzle
 press(KEY_SPACE)
 check(wall.phase==0,"Wrong height prompts a second look at wet mud.")
 click(Vector2(351,202));click(Vector2(351,202),false);press(KEY_SPACE)
 check(wall.phase==1,"Mouse adjusts the line before cutting.")
 for i in range(5):
  press(KEY_SPACE);advance_puzzle(0.3)
 press(KEY_3);press(KEY_ENTER);advance_puzzle(0.02);conversation()
 var carved:Dictionary=game.state.ancient_trace("waterline_carving",{})
 check(carved.get("inscription")=="鱼灯同渡" and carved.get("points")==5 and carved.get("height_offset")==3,
  "Working height, completion, and the chosen inscription are stored.")
 check(game.state.step==16,"Waterline is the last ancient story node")
 act("ancient.cross");await finish_travel()
 check(game.state.step==17 and game.state.map_id=="modern" and game.state.facts.get("ancient.complete",false),"Ancient waterline leads to the modern ruins")
 game.state.step=7;game.travel("ancient","home_return");await finish_travel()
 game.choose_route("dock");await finish_travel()
 check(game.state.map_id=="dock" and game.level.width==1440,"Second branch is its own horizontal low quay")
 game.player.lantern_requested=true
 game.state.x=705;game.follower_x=629;game.place_player(705,1)
 game.escort.age=4.6;game.update_escort(0.34)
 check(game.player.position.x<705 and game.follower_x<=629,"The surge softly pushes the pair back in the exposed dock section.")
 game.escort.age=0
 var quay_before:float=game.follower_x
 game.state.x=705;game.update_escort(0.25)
 check(game.follower_x>quay_before,"The elderly follower can advance through the ebb.")
 game.state.x=1200;game.follower_x=1135;game.player.teleport_to(Vector2(1200,364));game.state.results["follower_x"]=game.follower_x
 check(game.state.save()==OK,"Escort checkpoint is saved")
 var saved=game.state.read_save(game.state.path)
 var loaded_carving:Dictionary=saved.traces.ancient.waterline_carving
 check(loaded_carving.inscription==carved.inscription and int(loaded_carving.points)==int(carved.points) and is_equal_approx(float(loaded_carving.height_offset),float(carved.height_offset)) and is_equal_approx(float(loaded_carving.completion),float(carved.completion)) and saved.traces.ancient.hydrology_deduced,"The hydrology and carving traces survive checkpoint serialization.")
 check(saved.map=="dock" and saved.results.follower_x==1135,"Saved escort position and route are retained")
 var saved_level=game.level
 var loaded=await game.travel("dock","missing_spawn")
 check(not loaded and game.level==saved_level and game.player.controllable,"A missing spawn reveals the unchanged source map")
 var old_x=game.player.position.x;game.mode=game.Mode.EXPLORE
 game.toggle_preview();await process_frame
 check(is_instance_valid(game.preview),"0 opens the original ancient preview")
 game.toggle_preview();await process_frame
 check(game.player.position.x==old_x and game.state.map_id=="dock","0 restores the new chapter without changing its state")
 await rope_first_route()
 game.queue_free();await process_frame;await create_timer(0.25).timeout
 print("ANCIENT_CHAPTER_RESULT failures=%d"%failures);quit(1 if failures else 0)

func check_road_contacts() -> void:
 var scenery:Node3D=game.level.get_node("Scenery")
 for name in game.level.ROAD_CONTACTS:
  var piece:=scenery.get_node(name) as MeshInstance3D
  var contact:float=game.Cosart.painted_bottom(piece)
  check(absf(contact-float(game.level.ROAD_CONTACTS[name]))<0.026,"Painted base meets its plinth, path or waterline: "+str(name))
 var frontage:Node3D=scenery.get_node("RiverfrontDepth")
 var landscape_count:=0
 for piece in frontage.get_children():
  if not piece.has_meta("foreground_clearance"):continue
  landscape_count+=1
  check(piece.position.z>=2.2 and piece.position.z<=4.6,"Foreground props occupy the near bank.")
  var bottom:float=game.Cosart.painted_bottom(piece)
  check(absf(bottom-(0.0 if piece.position.z<4.12 else -0.48))<0.026,"Foreground props meet the path or waterline.")
  for point in game.level.get_node("Landmarks").get_children():
   if not point.spawn and not point.action.is_empty():
    check(absf(point.position.x-piece.position.x)>=float(piece.get_meta("foreground_clearance")),"Foreground placement leaves landmarks clear.")
 check(landscape_count>=3,"The road has several grounded foreground groups.")
 var plank:MeshInstance3D=game.renderer.rig.get_node("Ground/WalkablePlane")
 check(is_equal_approx(plank.position.z-plank.mesh.size.y*0.5,-17.88),"The topsoil continues underneath the far-side walls and tree roots.")
 var post:=scenery.get_node("LandingLampPost") as MeshInstance3D
 check(absf(game.Cosart.painted_bottom(post))<0.02,"The landing lantern is held by a ground-mounted bollard.")
 var camera=game.renderer
 for edge in [Vector2(-100,0),Vector2(100,0)]:
  camera.road_opening_weight=1.0
  var framing:float=camera.focus_clamp(edge.x,2.35)
  var half_width:=tan(deg_to_rad(37.0*0.5))*2.0*(19.5+52.0)
  var bounds:Vector2=game.level.visual_bounds(-52.0)
  check(framing-half_width>=bounds.x and framing+half_width<=bounds.y,"The widened lens stays inside the scenery band on either side.")
 camera.road_opening_weight=0.0
 var previous_x:float=game.state.x
 for endpoint:float in [0.0,game.level.width]:
  game.place_player(endpoint,1)
  check(absf(game.state.x-endpoint)==32.0,"An edge checkpoint spawns inside the path instead of intersecting the boundary wall.")
 game.place_player(previous_x,1)

func rope_first_route() -> void:
 game.state.step=5
 for fact in ["rope","guard","alarm","gate_closed"]:game.state.facts.erase(fact)
 game.state.traces.get("ancient",{}).erase("boat_mooring")
 game.travel("ancient","home_return")
 await finish_travel()
 act("rope")
 press(KEY_ESCAPE)
 check(game.state.step==5 and not game.state.facts.has("rope") and game.player.controllable,"Leaving before the rope review restores control and keeps the job available.")
 act("rope")
 for i in range(54):game.update_activity(1.0)
 press(KEY_T)
 check(game.mooring.run.reviewing,"The mooring challenge reaches its real review.")
 press(KEY_ESCAPE)
 check(game.state.step==5 and game.state.facts.get("rope") and game.player.controllable,"Leaving from the finished review records the rope and restores control.")
 check("已系船绳" in game.Story.objective(game.state) and game.Story.waiting_destination(game.state)=="guard","The rope-first objective and marker point to the remaining guard.")
 check(not game.available_landmark(game.level.marker("rope")),"The settled rope cannot reopen.")
 act("home")
 await finish_travel()
 check(game.Story.waiting_destination(game.state)=="exit","The innermost objective leads back outside if the guard is still outstanding.")
 act("exit")
 await finish_travel()
 game.open_journal()
 press(KEY_ESCAPE)
 check(game.state.step==5 and game.state.facts.get("rope"),"An indoor detour and optional journal preserve the recorded half.")
 act("guard")
 game.daily_check()
 check(game.state.step==6 and game.player.controllable,"The guard completes Step 5 once even with a duplicate reconciliation check.")
 act("home")
 await finish_travel()
 act("dinner")
 await finish_travel()
 check(game.state.step==7 and game.state.facts.get("alarm") and game.state.map_id=="ancient" and game.player.controllable,"Rope-first dinner raises the alarm and returns full control to the street.")
