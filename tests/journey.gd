extends SceneTree

const FutureData=preload("res://scripts/ancient/future_puzzle_data.gd")
const Echoes=preload("res://scripts/ancient/three_era_echoes.gd")
const Watch=preload("res://scripts/ancient/night_watch/nw_rewards.gd")
const WatchRules=preload("res://scripts/ancient/night_watch/nw_engine.gd")
const ModernData=preload("res://scripts/ancient/modern_puzzle_data.gd")
const Save=preload("res://scripts/ancient/save_state.gd")
var failures:=0
var shell
var game
var v17b_record:Dictionary

func _initialize() -> void:
 call_deferred("run")

func check(ok:bool, reason:String) -> void:
 if ok:return
 failures+=1
 push_error(reason)

func pages_until_choice() -> void:
 for index in range(160):
  if game.mode!=game.Mode.DIALOGUE or game.hud.choices.visible:return
  game.next_page()
 check(false,"Dialogue terminates in a bounded number of pages.")

func choose(index:int) -> void:
 check(game.hud.choices.visible,"A choice is visible.")
 if game.hud.choices.visible:
  game.hud.choices.get_child(index).pressed.emit()
  pages_until_choice()

func wait_transition() -> void:
 var deadline:=Time.get_ticks_msec()+5000
 while game.mode==game.Mode.TRANSITION and Time.get_ticks_msec()<deadline:
  await process_frame
 check(game.mode==game.Mode.EXPLORE,"Transition returns control to the player.")

func go(id:String) -> void:
 var marker=game.level.marker(id)
 check(marker!=null,"Map has landmark "+id)
 if marker==null:return
 check(game.journey.floor_at(game.state.map_id,marker)==game.state.floor_id,"Reached the correct floor for "+id)
 game.player.teleport_to(Vector2(marker.position.x*40.0,364-game.level.floor_height*40.0))
 game.state.x=game.player.position.x
 var nearest=game.nearest()
 check(nearest==marker,"Interaction is reachable from the intended location: "+id)
 game.interact(marker)
 pages_until_choice()

func key(id:int, down:=true) -> void:
 var event:=InputEventKey.new()
 event.physical_keycode=id
 event.pressed=down
 game.journey.activities.input(event)

func puzzle_key(id: Key,down:=true) -> void:
 var event:=InputEventKey.new()
 event.physical_keycode=id
 event.pressed=down
 root.push_input(event,true)

func click(at:Vector2,down:=true) -> void:
 var event:=InputEventMouseButton.new()
 event.button_index=MOUSE_BUTTON_LEFT
 event.pressed=down
 event.position=game.puzzle.stage.get_global_transform_with_canvas()*at
 root.push_input(event,true)

func slide(at:Vector2) -> void:
 var event:=InputEventMouseMotion.new()
 event.position=game.puzzle.stage.get_global_transform_with_canvas()*at
 root.push_input(event,true)

func match_cards(source:Rect2,target:Rect2) -> void:
 click(source.get_center())
 slide(target.get_center())
 click(target.get_center(),false)

func test_modern_archive() -> void:
 go("modern.watergate")
 var plaque=game.puzzle
 check(plaque.kind=="heritage" and plaque.carving.is_empty() and plaque.groove_y()==plaque.WATERLINE,"A version 1 save shows the default weathered cut.")
 check("rubbing" in game.state.trace("modern","archive_evidence",[]),"The fallback plaque still provides usable evidence.")
 check(ModernData.watch_epigraphy(game.state).is_empty() and Echoes.secret_monologue(game.state).is_empty(),"Missing war records are silent across exhibits.")
 v17b_record=test_v17b_cross_era()
 puzzle_key(KEY_ESCAPE)
 check(game.state.set_ancient_trace("waterline_carving",{"height_offset":7.25,"completion":1.0,"points":5,"inscription":"鱼灯同渡"}),"A Batch 1 carving can be supplied.")
 go("modern.watergate")
 plaque=game.puzzle
 check(plaque.carving.inscription=="鱼灯同渡" and is_equal_approx(plaque.groove_y(),plaque.WATERLINE+7.25),"Plaque preserves the exact hand-carved height and inscription.")
 puzzle_key(KEY_ENTER)
 go("modern.echo_probe")
 var echo=game.puzzle
 for i in range(27):
  puzzle_key(KEY_D);puzzle_key(KEY_D,false)
 game.update_activity(1.1)
 check(not echo.locked and echo.held==0.0,"An aligned frequency alone never locks a mismatched reflection.")
 click(echo.KNOBS[1])
 slide(echo.KNOBS[1]+Vector2(-67,0))
 click(echo.KNOBS[1]+Vector2(-67,0),false)
 game.update_activity(0.55)
 check(not echo.locked and echo.held>0.5,"The recorder needs a sustained two-parameter lock.")
 puzzle_key(KEY_D,true)
 game.update_activity(0.32)
 puzzle_key(KEY_D,false)
 check(not echo.locked and echo.held==0.0,"Leaving resonance resets the dwell timer.")
 for i in range(6):
  puzzle_key(KEY_A);puzzle_key(KEY_A,false)
 for i in range(63):game.update_activity(1.0/60.0)
 check(echo.locked and game.state.trace("modern","echo_relic_found",false),"The acoustic lock registers the copper relic.")
 puzzle_key(KEY_ENTER)
 go("modern.archive_box")
 check(game.state.trace("modern","archive_evidence",[]).size()==3,"The plaque, old things and acoustic relic supply three independent clues.")
 puzzle_key(KEY_J)
 puzzle_key(KEY_DOWN);puzzle_key(KEY_ENTER)
 var archive=game.puzzle
 check(archive.kind=="archive","The journal opens the same archive desk as the world.")
 match_cards(archive.evidence_card(0),archive.question_card(0))
 check(archive.links.is_empty() and not archive.locked,"The wrong evidence cannot support a conclusion.")
 for pair in [[0,2],[1,1],[2,0]]:
  match_cards(archive.evidence_card(pair[0]),archive.question_card(pair[1]))
 check(archive.locked and game.state.trace("modern","archive_solved",false),"Three valid links close the case.")
 puzzle_key(KEY_ESCAPE)
 check(game.current_action=="journal","Escape restores the journal from a nested archive desk.")
 puzzle_key(KEY_3)
 puzzle_key(KEY_J)

func position_slider(area:Rect2,mix:float) -> void:
 var value:=area.position+Vector2(area.size.x*mix,area.size.y*0.5)
 click(value)
 click(value,false)

func test_future_start() -> void:
 var state = game.state
 var before: Dictionary = state.traces.duplicate(true)
 state.traces.erase("ancient")
 state.traces.erase("modern")
 go("future.cabinet")
 check(game.puzzle.kind=="cabinet" and "漫漶" in FutureData.carving_text(state) and "待考" in FutureData.archive_text(state),"A direct future save displays coherent defaults.")
 check(Echoes.ancient(state).size()==6 and Echoes.modern(state).size()==5,"The blank journey has readable era cards.")
 puzzle_key(KEY_ESCAPE)
 state.traces=before
 go("future.cabinet")
 check("鱼灯同渡" in FutureData.carving_text(state) and "沈安" in FutureData.archive_text(state),"Cabinet joins the real carving and solved archive.")
 puzzle_key(KEY_ENTER)
 go("future.box")
 var quiet=game.puzzle
 click(quiet.object_control(0).get_center())
 click(quiet.object_control(1).get_center())
 click(quiet.object_control(1).get_center())
 click(quiet.object_control(2).get_center())
 check(not game.journey.quiet(),"Moving all three props does not by itself satisfy both targets.")
 position_slider(quiet.lamp_control(2),0.1)
 position_slider(quiet.lamp_control(0),0.24)
 position_slider(quiet.lamp_control(1),0.37)
 check(not FutureData.comfort(quiet.settings).public_ok,"Over-dimming the east side breaks the shared-space requirement.")
 position_slider(quiet.lamp_control(2),0.79)
 var meters:=FutureData.comfort(quiet.settings)
 check(game.journey.quiet() and meters.seat_ok and meters.public_ok,"Adjusted wind, sound and all three lights meet both goals.")
 game.journey_visuals.future(state.facts,0.0)
 var chair:Node3D=game.level.get_node("Scenery/QuietBench")
 check(chair.position!=chair.get_meta("quiet_position") and float(state.results["future.dim1"])<0.55,"Scene transforms and stored light levels match the tuner.")
 puzzle_key(KEY_ESCAPE)
 puzzle_key(KEY_J);puzzle_key(KEY_DOWN);puzzle_key(KEY_ENTER)
 check(game.puzzle.kind=="quiet" and game.journey.quiet(),"The journal can reopen persisted tuning.")
 puzzle_key(KEY_ESCAPE);puzzle_key(KEY_J)

func inspect_branch(number: int) -> void:
 go("future.breaker%d"%number)
 check(game.puzzle.kind=="meter" and game.puzzle.branch==number,"The meter opens for the chosen branch.")
 if number==2:
  puzzle_key(KEY_ENTER)
  check(FutureData.power(game.state).isolated.is_empty(),"An unmeasured box cannot be switched.")
 puzzle_key(KEY_SPACE)
 game.update_activity(0.42)
 check(game.puzzle.readout and number in game.state.trace("future","power_diagnosis",{}).measured,"Readings require measurement and are saved.")

func test_bay_power() -> void:
 var state = game.state
 check(not game.journey.available("future.main_switch"),"The master switch is locked before exact isolation.")
 inspect_branch(2)
 puzzle_key(KEY_ENTER)
 check(2 in FutureData.power(state).isolated and int(FutureData.power(state).mistakes)==1,"Cutting the shared-bus decoy records a recoverable mistake.")
 puzzle_key(KEY_D);puzzle_key(KEY_ENTER)
 check(2 not in FutureData.power(state).isolated,"Reclosing restores the healthy branch.")
 puzzle_key(KEY_ESCAPE)
 inspect_branch(4)
 puzzle_key(KEY_ENTER)
 puzzle_key(KEY_ESCAPE)
 check(not game.journey.available("future.main_switch"),"One isolated fault is insufficient.")
 inspect_branch(5)
 puzzle_key(KEY_ENTER)
 puzzle_key(KEY_ESCAPE)
 go("future.main_switch")
 var balance=game.puzzle
 puzzle_key(KEY_ENTER)
 check(not state.facts.get("future.power_on",false) and "超过" in balance.note,"Overload cannot activate the riverfront.")
 for i in range(3):
  position_slider(balance.slider(i),(float([0.67,0.76,0.63][i])-0.55)/0.45)
 puzzle_key(KEY_ENTER)
 pages_until_choice()
 var power:Dictionary=state.trace("future","power_diagnosis",{})
 var output:=FutureData.balanced(power.get("power_balance",[]))
 check(state.facts.get("future.power_on",false) and output.safe and output.uniform and not power.zero_mistake,"A balanced load energizes the bay and retains the repaired error.")
 game.journey.sync_crisis_music()
 check(not game.sound.suspense_active,"Energizing the bay closes the future suspense cue.")
 check(state.save()==OK,"Future puzzle checkpoint saves.")
 var saved:=Save.new()
 saved.path=state.path
 check(saved.load_save() and int(saved.trace("future","power_diagnosis",{}).mistakes)==1 and saved.trace("future","quiet_corner_tuned",false),"Future power and quiet data survive disk reload.")

func run() -> void:
 shell=load("res://scenes/ancient/game.tscn").instantiate()
 shell.checkpoint_path="user://v33_journey_test.json"
 root.add_child(shell)
 await process_frame
 var file:=FileAccess.open(shell.checkpoint_path,FileAccess.WRITE)
 file.store_string(JSON.stringify({"version":1,"map":"ancient","x":4680,"step":17,"facts":{},"choices":{},"results":{}}))
 file.close()
 shell.start_game("continue")
 game=shell.game
 check(game.state.floor_id==1 and game.state.step==17,"A version 1 end-of-ancient checkpoint resumes.")
 go("ancient.cross");await wait_transition()
 check(game.state.map_id=="modern","The eastern ruin spawn follows the ancient finale.")
 check(game.level.marker("modern.watergate").position.x*40.0<game.player.position.x,"Modern arrival is east of the ruin.")
 check(game.journey.goal_marker()=="modern.watergate" and not game.sound.suspense_active,"A legacy checkpoint starts at the real landmark with normal music.")
 await process_frame
 var width:float=game.hud.get_viewport_rect().size.x
 game.hud.point_to_objective(-width*0.51,"旧渡")
 check(game.hud.objective_arrow.visible and game.hud.objective_arrow.text.begins_with("←"),"The objective arrow points across a long street.")
 game.hud.point_to_objective(-width*0.49,"旧渡")
 check(not game.hud.objective_arrow.visible,"The arrow hides near the screen edge.")
 test_modern_archive()
 go("modern.pier")
 go("modern.community")
 go("activity.saw")
 for pass_index in range(4):
  if game.journey.activities.id!="saw":break
  key(KEY_D)
  for step in range(126):
   if game.journey.activities.minigame.depth>=1.0:break
   game.journey.activities.tick(1.0/60.0)
  if game.journey.activities.minigame.depth>=1.0:
   key(KEY_D,false)
   key(KEY_ESCAPE)
   break
  key(KEY_D,false)
  key(KEY_A)
  for step in range(94):game.journey.activities.tick(1.0/60.0)
  key(KEY_A,false)
 check(game.state.results.has("activity.saw"),"Sawing installs the rack before the waterfront preparations.")
 go("activity.fold")
 for turn in range(4):
  key(KEY_1);key(KEY_SPACE)
  game.journey.activities.tick(0.37)
 key(KEY_ESCAPE)
 check(game.state.results.get("modern.paper_angle",0)==8,"Four folds produce a saved crease.")
 go("modern.stair_ground");await wait_transition()
 check(game.state.floor_id==2 and game.player.position.y<230,"Modern stairs reach an elevated walking surface.")
 Input.action_press("move_right")
 for index in range(22):await physics_frame
 Input.action_release("move_right")
 check(game.player.position.x>1840.0 and absf(game.player.position.y-210.0)<4.0,"Player can walk on the upper deck.")
 game.state.x=game.player.position.x
 check(game.state.save()==OK,"An elevated checkpoint saves.")
 var restored:=Save.new()
 restored.path=game.state.path
 check(restored.load_save() and restored.floor_id==2,"An elevated checkpoint reloads its floor.")
 go("activity.record")
 check(game.mode==game.Mode.ACTIVITY and game.player.controllable,"Recording can continue while walking.")
 for x in [1450,1810]:
  game.player.teleport_to(Vector2(x,210))
  key(KEY_E)
  game.journey.activities.tick(1.31)
  key(KEY_E,false)
 key(KEY_ENTER)
 check(game.journey.activities.minigame.edit,"Two recordings can enter the mixer.")
 key(KEY_ENTER)
 var recorded:Array=game.state.results.get("modern.recorded",[])
 check(recorded.size()==2 and recorded[0].source==1,"Recording keeps the chosen sources and sampled positions.")
 if not recorded.is_empty():
  var clip:AudioStreamWAV=game.sound.recording_stream(recorded[0])
  check(absf(clip.get_length()-2.0)<0.01,"Legacy recordings still resolve to a two-second sampled loop.")
 go("modern.stair_upper");await wait_transition()
 go("modern.ramp_ground");await wait_transition()
 check(absf(game.player.position.y-266)<4.0,"The accessible ramp reaches its distinct platform.")
 go("modern.ramp_upper");await wait_transition()
 go("activity.chess")
 var chess=game.journey.activities.minigame
 chess.cursor=17;key(KEY_SPACE)
 chess.cursor=8;key(KEY_SPACE)
 game.journey.activities.tick(0.25)
 check(chess.board[13]==-1,"The black king legally replies to the rook check.")
 chess.cursor=31;key(KEY_SPACE)
 chess.cursor=22;key(KEY_SPACE)
 check(game.state.results.get("modern.chess",0)==1 and chess.ending,"A legal two-move mate clears the puzzle.")
 key(KEY_ESCAPE)
 go("modern.crisis")
 game.journey.sync_crisis_music()
 check(game.sound.suspense_active,"Opening the manifest starts the shared suspense theme.")
 check(game.journey.capacity()==67 and game.current_action=="modern_puzzle","The crisis opens the empty manifest at 67.")
 puzzle_key(KEY_ESCAPE)
 for id in ["patient","motion","photos","neighbors","movers","ginger","cart"]:
  go("modern."+id)
 go("modern.ramp_ground");await wait_transition()
 go("modern.panorama")
 go("modern.ramp_upper");await wait_transition()
 check(game.state.trace("modern","crisis_requests",[]).size()==5 and game.journey.capacity()==67,"Five visits and three resources do not change the count.")
 go("modern.push")
 Input.action_press("ancient_interact")
 game.journey.activities.tick(3.0)
 Input.action_release("ancient_interact")
 go("modern.lamp1")
 go("modern.lamp2")
 go("modern.lamp3")
 check(game.journey.capacity()==67 and "table" in game.state.trace("modern","crisis_options",[]),"Lighting the table earns a resource without freeing seats.")
 puzzle_key(KEY_J);puzzle_key(KEY_ENTER)
 var manifest=game.puzzle
 match_cards(manifest.option_card(2),manifest.guest_card(0))
 check("优先上船" in manifest.note and game.journey.capacity()==67,"The elder remains protected from every resource.")
 match_cards(manifest.option_card(2),manifest.guest_card(2))
 check("拍不全" in manifest.note and game.journey.capacity()==67,"A mismatched offer yields a character-specific response.")
 match_cards(manifest.option_card(2),manifest.guest_card(1))
 match_cards(manifest.option_card(0),manifest.guest_card(2))
 match_cards(manifest.option_card(3),manifest.guest_card(3))
 check(game.journey.capacity()==38 and game.state.facts.get("modern.crisis_resolved",false),"Three fitting matches meet the safety limit.")
 game.journey.sync_crisis_music()
 check(not game.sound.suspense_active,"Resolving the modern crowd returns to scene music.")
 puzzle_key(KEY_ESCAPE);puzzle_key(KEY_J)
 go("modern.crisis")
 manifest=game.puzzle
 match_cards(manifest.option_card(1),manifest.guest_card(4))
 check(game.journey.capacity()==34 and game.state.trace("modern","crisis_board",{}).all_settled and game.state.trace("modern","crisis_comment")=="every_group_cared_for","The optional fourth match gives the perfect 34-seat outcome.")
 puzzle_key(KEY_ESCAPE)
 check(game.state.save()==OK,"Modern puzzle state writes a checkpoint.")
 var reopened:=Save.new()
 reopened.path=game.state.path
 check(reopened.load_save() and reopened.trace("modern","crisis_board",{}).boarding==34 and reopened.trace("modern","archive_solved",false),"Puzzle matches and the solved archive survive reload.")
 go("activity.ticket")
 for code in [KEY_SPACE,KEY_F,KEY_R,KEY_SPACE,KEY_R,KEY_SPACE]:
  key(code);key(KEY_ENTER)
 check(game.state.facts.get("modern.ticket",false),"Ticket decisions wrap up before the boarding choice.")
 go("modern.board")
 choose(1)
 go("modern.shore_lamps")
 go("modern.shore_kitchen")
 check(game.state.facts.get("modern.branch_done",false),"The shore branch unlocks dinner.")

 # Revisit the same capacity checkpoint to exercise the alternative route.
 game.state.choices.erase("modern.ferry")
 game.state.facts.erase("modern.branch_done")
 go("modern.board");choose(0);await wait_transition()
 check(game.state.map_id=="ferry_deck","The volunteer ticket boards the separate ferry deck.")
 go("ferry.helm")
 go("ferry.bench")
 go("ferry.stern")
 go("ferry.arrive");await wait_transition()
 go("modern.dinner")
 check(game.pages.any(func(page):return "晚一步到岸" in page),"The solved archive adds the dinner reaction.")
 go("modern.dawn");choose(1)
 check(game.pages.any(func(page):return "沈安的名字" in page),"The solved archive adds the dawn reaction.")
 go("modern.cross");await wait_transition()
 check(game.state.map_id=="future" and game.state.floor_id==2,"The future chapter opens on the second floor.")
 go("future.restaurant")
 go("future.street")
 go("future.console")
 go("future.east2");choose(1);await wait_transition()
 check(game.state.floor_id==3,"East lift reaches the glass skybridge.")
 go("future.west3");choose(0);await wait_transition()
 check(game.state.floor_id==1,"The glass skybridge has a reachable west lift.")
 test_future_start()
 go("future.east1");choose(0);await wait_transition()
 go("future.dim3")
 check(game.puzzle.kind=="quiet" and game.puzzle.focus==5,"The upstairs lamp opens the same tuner on its own slider.")
 puzzle_key(KEY_ESCAPE)
 go("future.alarm")
 game.journey.sync_crisis_music()
 check(game.sound.suspense_active and game.sound.suspense.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,"Future crisis uses the shared looping score.")
 check(game.puzzle.kind=="topology" and FutureData.BRANCH[1][1]>1.0,"The console distinguishes a high-current healthy branch from a failed one.")
 puzzle_key(KEY_ESCAPE)
 go("future.east2");choose(0);await wait_transition()
 test_bay_power()
 go("future.farewell")
 go("activity.dog");key(KEY_SPACE)
 game.journey.activities.tick(1.4)
 key(KEY_D);key(KEY_ENTER)
 check(game.mode==game.Mode.EXPLORE,"The dog activity finishes without losing exploration.")
 go("activity.remote")
 check(is_instance_valid(game.journey.activities.minigame.stage),"Remote control opens a dedicated night bay.")
 key(KEY_ESCAPE)
 check(game.state.set_ancient_trace("night_watch",v17b_record),"Future receives the same test archive as the modern exhibit.")
 go("ending.gaze")
 check(game.puzzle.kind=="echoes","The personal review appears after the river dialogue.")
 check(Echoes.secret_monologue(game.state).size()==3 and "望台火铳" in Echoes.secret_monologue(game.state)[1],"The real riverside ending unlocks the three-line inscription with the player's graft.")
 check(Echoes.ancient(game.state).any(func(line):return "西埠船行" in line),"The burned district stays visible in the future's ancient column.")
 puzzle_key(KEY_4)
 check(game.puzzle.page==3 and Echoes.future(game.state)[0].contains("修正 1 次"),"Future card reflects actual repair history.")
 click(game.puzzle.tab(0).get_center())
 check(game.puzzle.page==0,"Mouse returns to the three-era overview.")
 puzzle_key(KEY_ENTER);choose(0)
 check(game.mode==game.Mode.EXPLORE and not game.gaze_active,"Stay a while restores free exploration.")
 game.open_journal()
 puzzle_key(KEY_5)
 check(game.puzzle.tab==4 and game.puzzle.watch_records().any(func(line):return "望台火铳 · 拓" in line),"J then 5 opens the real war folio and shows the archived graft.")
 puzzle_key(KEY_ESCAPE)
 var all_traces:Dictionary=game.state.traces.duplicate(true)
 game.state.traces.erase("ancient")
 game.state.traces.erase("modern")
 go("ending.gaze")
 check(game.puzzle.kind=="echoes" and "字迹漫漶" in Echoes.ancient(game.state)[2] and "仍待印证" in Echoes.modern(game.state)[1],"The ending can render both missing eras while preserving current future progress.")
 game.state.traces=all_traces
 puzzle_key(KEY_ENTER);choose(1)
 var deadline:=Time.get_ticks_msec()+5200
 while shell.screen!="credits" and Time.get_ticks_msec()<deadline:await process_frame
 check(shell.screen=="credits" and game.state.facts.get("game.ended",false),"Ending reaches the credits and preserves completion.")
 shell.return_to_title()
 shell.queue_free()
 await process_frame
 await create_timer(0.25).timeout
 print("JOURNEY_RESULT failures=%d"%failures)
 quit(1 if failures else 0)

func test_v17b_cross_era() -> Dictionary:
 var battle:=WatchRules.new(1,false,34,{"route":true})
 battle.set_pact("fog");battle.set_pact("march");battle.set_pact("fire");battle.set_pact("stand")
 battle.start();battle.pick_starter(2)
 battle.s.watch=4
 battle.s.ruined_seals=[3]
 battle.s.lamp=18
 battle.s.closure="cleared"
 battle.s.grafted_cards=["望台火铳 · 拓"]
 battle._finish("won","试验")
 var original:Dictionary=game.state.traces.duplicate(true)
 check(Watch.settle(game.state,battle.outcome,[]),"The playable archive accepts the eight-star battle report.")
 var first:Array[String]=game.watch_morning_lines()
 check(first.size()==1 and "老周头" in first[0] and "西埠船行" in first[0],"Morning dialogue targets the actual damaged neighborhood.")
 var inscriptions:=ModernData.watch_epigraphy(game.state)
 check(inscriptions.size()==3 and "灯匠陈伯" in inscriptions[0] and "18" in inscriptions[0] and "西埠船行" in inscriptions[1] and inscriptions[2]==Echoes.EIGHT_STAR_INSCRIPTION,"The plaque and archive evidence agree on commander, lamps, soot and seal.")
 check("西埠船行" in ModernData.album_testimony(game.state) and "西埠船行" in Echoes.transition_text(game.state,1),"The old album and first crossing use the same damage record.")
 check("末班船" in Echoes.transition_text(_crossing_choice("boat"),2) and "岸上" in Echoes.transition_text(_crossing_choice("shore"),2),"The future crossing reflects both real ferry choices.")
 check(Echoes.watch_lines(game.state).any(func(line):return "望台火铳 · 拓" in line),"The dedicated journal folio receives the graft name.")
 var record:Dictionary=game.state.ancient_trace("night_watch",{}).duplicate(true)
 game.state.traces=original
 return record

func _crossing_choice(id:String):
 var state:=Save.new()
 state.choices["modern.ferry"]=id
 return state
