extends SceneTree

const Save=preload("res://scripts/ancient/save_state.gd")
var failures:=0
var shell
var game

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
 go("modern.watergate")
 go("modern.pier")
 go("modern.community")
 go("activity.saw")
 for pass_index in range(4):
  if game.journey.activities.id!="saw":break
  key(KEY_D)
  for step in range(126):game.journey.activities.tick(1.0/60.0)
  key(KEY_D,false)
  key(KEY_A)
  for step in range(94):game.journey.activities.tick(1.0/60.0)
  key(KEY_A,false)
 check(game.state.results.has("activity.saw"),"Sawing installs the rack before the waterfront preparations.")
 go("activity.fold")
 for turn in range(4):
  key(KEY_1);key(KEY_SPACE)
  game.journey.activities.tick(0.37)
 game.journey.activities.tick(1.10)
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
 check(game.journey.capacity()==67,"The crisis begins with 67 queued passengers.")
 go("modern.patient")
 check(game.journey.capacity()==67,"The elder keeps his seat.")
 go("modern.motion")
 go("modern.photos")
 check(game.journey.capacity()==58,"Motion and photography groups are counted once.")
 go("modern.push")
 Input.action_press("ancient_interact")
 game.journey.activities.tick(3.0)
 Input.action_release("ancient_interact")
 go("modern.lamp1")
 go("modern.lamp2")
 go("modern.lamp3")
 check(game.journey.capacity()==38,"Three lights finish the twenty-person shore group.")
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
 go("modern.dawn");choose(1)
 go("modern.cross");await wait_transition()
 check(game.state.map_id=="future" and game.state.floor_id==2,"The future chapter opens on the second floor.")
 go("future.restaurant")
 go("future.street")
 go("future.console")
 go("future.east2");choose(1);await wait_transition()
 check(game.state.floor_id==3,"East lift reaches the glass skybridge.")
 go("future.west3");choose(0);await wait_transition()
 check(game.state.floor_id==1,"The glass skybridge has a reachable west lift.")
 go("future.cabinet")
 go("future.box")
 go("future.speaker")
 go("future.chair")
 check(game.journey.quiet(),"Quiet zone requires all three changes.")
 go("future.east1");choose(0);await wait_transition()
 go("future.dim3");choose(1)
 go("future.alarm")
 go("future.east2");choose(0);await wait_transition()
 go("future.breaker1")
 go("future.main_switch")
 check(not game.state.facts.get("future.power_on",false),"Healthy circuit and premature master switch cannot advance.")
 go("future.breaker4")
 go("future.breaker5")
 go("future.main_switch")
 go("future.farewell")
 go("activity.dog");key(KEY_SPACE)
 game.journey.activities.tick(1.4)
 key(KEY_D);key(KEY_ENTER)
 check(game.mode==game.Mode.EXPLORE,"The dog activity finishes without losing exploration.")
 go("activity.remote")
 check(is_instance_valid(game.journey.activities.minigame.stage),"Remote control opens a dedicated night bay.")
 key(KEY_ESCAPE)
 go("ending.gaze");choose(0)
 check(game.mode==game.Mode.EXPLORE and not game.gaze_active,"Stay a while restores free exploration.")
 go("ending.gaze");choose(1)
 var deadline:=Time.get_ticks_msec()+5200
 while shell.screen!="credits" and Time.get_ticks_msec()<deadline:await process_frame
 check(shell.screen=="credits" and game.state.facts.get("game.ended",false),"Ending reaches the credits and preserves completion.")
 shell.return_to_title()
 shell.queue_free()
 await process_frame
 await create_timer(0.25).timeout
 print("JOURNEY_RESULT failures=%d"%failures)
 quit(1 if failures else 0)
