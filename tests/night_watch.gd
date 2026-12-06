extends SceneTree

const Grid=preload("res://scripts/ancient/night_watch/nw_grid_rules.gd")
const Sea=preload("res://scripts/ancient/night_watch/nw_sea_grid.gd")
const Rules=preload("res://scripts/ancient/night_watch/nw_engine.gd")
const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const Store=preload("res://scripts/ancient/night_watch/nw_rewards.gd")
const Save=preload("res://scripts/ancient/save_state.gd")
const Life=preload("res://scripts/ancient/life_loop.gd")
const Pattern=preload("res://scripts/ancient/night_watch/nw_patterns.gd")
const Presentation=preload("res://scripts/ancient/night_watch/nw_presentation.gd")
const Stage=preload("res://scripts/ancient/minigames/closeup_stage.gd")
var failures:=0

func _initialize() -> void:
 call_deferred("run")

func check(flag:bool,detail:String) -> void:
 if flag:return
 failures+=1
 push_error(detail)

func run() -> void:
 check_overhaul()
 check_overhaul_guarantees()
 check_odd_variants()
 check_v13_cards()
 check_v13_transactions()
 check(D.CARDS.size()==204 and D.BASE_RELICS.size()==60 and D.BREAKERS.size()==12 and D.THREATS.size()==44 and D.GADGETS.size()==10 and D.EVENTS.size()==24,"The catalog contains 204 main entries, ten derived cards, 60 ordinary relics plus 12 breakers, 44 threats and 24 events.")
 check_v12_motion()
 check_presentation()
 check_juice_timeline()
 check_combat_ecology()
 check_formations_and_phases()
 check_city_exchange()
 check_v17a_city_bonds()
 check_v17b_watch_archive()
 check_sea_battle()
 check_grid_deployables()
 check_grid_geometry()
 check_grid_fleet()
 check_v11_battle_resolution()
 check_v14_mechanics()
 check_v16_crisis()
 check_v16b_depth()
 check_remaining_mutators()
 check_playable_routes()
 check_route_and_builds()
 var e:=Rules.new(1,false,27,{"seals":[0,1,2,3]})
 check(e.start() and e.s.hand.size()==5 and e.s.ap==4 and e.s.lamp==20,"An old save has the intended teaching start.")
 e.s.hand=[D.card("stone"),D.card("bread"),D.card("step"),D.card("shout")]
 e.s.morale=14
 var snap:=e.s.duplicate(true)
 var ghost:=e.simulate_play(0,-1)
 check(e.s==snap and ghost.ok and ghost.progress==12 and ghost.gate==8,"Preview uses instantaneous ×2.4 without mutating live state.")
 check(e.play(0,-1)==ghost and e.s==ghost.state,"Commit is the very same resolution as preview.")
 var ap:int=e.s.ap
 check(e.mobilize(0) and not e.mobilize(1) and e.s.ap==ap and e.s.morale==9 and e.s.boost==1.4,"Mobilization spends exactly five morale and one watch charge.")
 e.s.lamp=12
 check(e.stamp(0,-1) and e.s.lamp==15 and e.s.morale==11,"Axiu seal restores three lamps and two morale.")
 e.s.intent=[{"id":"T03","force":14,"age":0,"delay":0,"up":false,"bonus_age":0}]
 check(e.stamp(1,0) and e.s.intent[0].force==2,"Shen applies twelve targeted removal.")
 check(e.stamp(2,-1) and e.s.lights==2,"Chen lights two fish lamps.")
 check(e.stamp(3,-1) and e.s.ap==ap+1 and e.s.seals.is_empty(),"Zhou provides one AP and each seal is one-use.")
 var hit:=e.impact(7,14,0.3,3)
 check(is_equal_approx(hit.blocked,7) and is_equal_approx(hit.loss,10),"Piercing, block and direct extinguishing share the documented impact formula.")
 e.s.intent=[]
 e._new_threat(e.s,"T09")
 e.s.progress=8
 check(e.escort_ship(0) and e.s.progress==25 and e.s.escorts==1,"Escorting pays eight progress and gives back twenty-five plus one protected boat.")
 var low:=Rules.new(0,false,7)
 low.start()
 low.s.intent=[]
 low.s.hand=[D.card("step")]
 low.s.ap=0
 check(low.burn(0) and low.s.ap==1 and not low.burn(0),"Burn is a once-per-turn AP escape.")
 var water:Array=[]
 for i in range(4):
  low.s.intent=[]
  low.s.wave_schedule.append(["T01"])
  low.end_round()
  water.append(low.s.tide)
 check(water.all(func(level):return level>=0 and level<=5),"The tide stays within the displayed range.")
 var changes:=Rules.new(1,false,51)
 changes.start()
 changes.s.watch=1
 changes._prepare_watch()
 changes.s.intent=[]
 changes._new_threat(changes.s,"T03")
 changes.s.intent[0].sea_cell=Vector2i(Sea.GATE_COL-2,1)
 changes.s.terrain={}
 changes.s.lamp=20
 var hits:Array=[]
 for i in range(3):
  changes.s.gate=40
  changes._resolve_threats(hits)
 check(changes.s.intent.size()==1 and changes.s.intent[0].id=="T03" and changes.s.intent[0].age==0 and hits[0].blocked==9,"The scout marks, attacks at face value, then summons a new scout.")
 var full:=Rules.new(1,false,89)
 full.start()
 for i in range(5):
  check(full.s.watch==i and full.goal()==D.GOALS[i],"Each watch starts at its design goal.")
  if i==4:
   for round_no in range(4):
    full.s.intent=[]
    full.end_round()
   check(full.s.p3==3,"The peak has three timed phases including a final new forecast.")
  full.s.progress=full.goal()+4
  full.s.intent=[]
  full.s.wave_index=full.s.wave_schedule.size()
  full.end_round()
  if i==4:break
  check(full.mode=="reward" and full.rewards.size()>=2,"A passed watch has actionable rewards.")
  full.pick_reward(0)
  check(full.mode=="event" and D.EVENTS.has(full.event_id),"Each intermission offers a real event.")
  full.skip_event()
 check(full.outcome.result=="won" and full.outcome.watch==5,"Full five-watch loop reaches the dawn result.")
 var early:=Rules.new(1,false,19)
 early.start()
 early.retreat()
 check(early.outcome.result=="exit" and early.outcome.coins==0,"Opening exit grants no farmable rewards.")
 var retreat:=Rules.new(1,false,24)
 retreat.start()
 retreat.s.progress=37
 retreat.retreat()
 check(retreat.outcome.grade=="守成" and retreat.outcome.score==44 and retreat.outcome.coins==48 and D.RELICS.has(retreat.outcome.reward_relic),"Eligible retreat grants the guarded score, sixty percent coins and one relic.")
 var shop:=Rules.new(1,false,33)
 shop.start()
 shop.mode="event"
 shop.event_id="E06"
 shop.s.bank=80
 check(shop.choose_event(1) and shop.mode=="shop" and shop.s.bank==80 and shop.rewards.size()==10,"The private stall lists all ten items with individual prices.")
 check(shop.pick_reward(1) and shop.s.gadgets==[1] and shop.s.watch==1 and shop.s.bank==30,"The purchased tool uses the stated price and goes in the live slot.")
 var save:=Save.new()
 save.path="user://night_watch_test.json"
 check(save.ancient_trace(Store.KEY,{}).is_empty() and Store.carry(save).legacy.is_empty(),"A legacy save opens the game without invented relics.")
 var life:=Life.empty()
 life["goodwill"]=9
 life.upgrades["shade"]=true
 life.recipes_unlocked["shrimp"]=true
 life.items["egg_doubao"]={"count":1,"large":0}
 check(save.set_ancient_trace(Life.KEY,life),"The state accepts the single journey wallet.")
 var carry:=Store.carry(save)
 check(carry.legacy.has("shade") and carry.legacy.has("shrimp") and carry.oddities.has("egg_doubao") and carry.seals.size()==2,"Tools, recipe, friendship and rare catch feed the run.")
 check(Store.settle(save,retreat.outcome,["egg_doubao"]) and save.life_loop().coins==48 and save.life_loop().goodwill==12,"The reward reaches the real street-shop wallet.")
 check(Store.carry(save).legacy.has(retreat.outcome.reward_relic),"A relic brought home can be carried into a later run.")
 check(GameRoundtrip(save),"One SaveState round-trips the score and keepsake commendation.")
 check_stele_and_pattern()
 check_v23_tutorial()
 check_pirate_and_gadgets()
 await check_win_and_pad(full.outcome)
 for suffix in ["",".bak",".tmp"]:
  var path:=ProjectSettings.globalize_path(save.path+suffix)
  if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
 print("NIGHT_WATCH_RESULT failures=%d"%failures)
 quit(1 if failures else 0)

func GameRoundtrip(save) -> bool:
 if save.save()!=OK:return false
 var restored:=Save.new()
 restored.path=save.path
 if not restored.load_save():return false
 return int(restored.life_loop().coins)==48 and "egg_doubao" in restored.ancient_trace(Store.KEY).oddities

func check_presentation() -> void:
 for id in D.CARDS:
  var path:=Presentation.card_art(D.card(id))
  check(ResourceLoader.exists(Stage.ASSET_ROOT.path_join(path[0]).path_join(path[1]+".png")),"Every card resolves a real illustration for "+id)
 for id in D.THREATS:
  var art:=Presentation.threat_art(id)
  var illustration:=Stage.ASSET_ROOT.path_join(art[0]).path_join(art[1]+".png")
  check(ResourceLoader.exists(illustration),"Every threat resolves a real illustration for "+id)
 var e:=Rules.new(1,false,991)
 e.start()
 e.s.terrain={}
 e.s.intent[0].sea_cell=Vector2i(Sea.GATE_COL-1,1)
 e.s.gate=12
 var before:=e.s.duplicate(true)
 check(Presentation.incoming(e)=={"blocked":12,"leak":0,"force":12,"snuff":0} and e.s==before,"The green warning uses real collision resolution and leaves all live state unchanged.")
 e.s.gate=3
 before=e.s.duplicate(true)
 check(Presentation.incoming(e)=={"blocked":3,"leak":9,"force":12,"snuff":0} and e.s==before,"The red warning predicts shield overflow without spending the turn.")
 check(Presentation.target_delta([{"id":"T03","age":0,"force":8},{"id":"T03","age":0,"force":14}],[{"id":"T03","age":0,"force":8},{"id":"T03","age":0,"force":12}],1,false)==2,"Duplicate threats keep their own preview stamp.")

func check_stele_and_pattern() -> void:
 var e:=Rules.new(1,false,117)
 e.start()
 e.mode="reward"
 e.s.bank=40
 var uid:int=e.s.cards[0].uid
 check(e.carve(0) and e.s.cards.size()==D.START.size()-1 and e.s.bank==0,"Carving spends forty and removes the actual card from the deck template.")
 check(not e.carve(0),"A second stele cannot be carved without paying.")
 e.s.relics=["R22","R29"]
 check(e.stele_capacity()==3 and e.stele_price()==0,"The two carving relics modify the intended limits.")
 e._next_watch()
 check(e.s.stele_hits==1 and e.s.gate==5 and e.s.progress>=3,"The stone applies round(8 × 60%) gate and scaled progress at turn opening.")
 check(e.s.deck.all(func(card):return card.get("uid",0)!=uid) and e.s.hand.all(func(card):return card.get("uid",0)!=uid),"The carved card does not reappear in the new watch.")
 e.s.grid=Pattern.EMPTY.duplicate()
 e._light(e.s,2)
 e.s.hand=[D.card("ribs")]
 e.s.ap=3
 var ghost:=e.simulate_play(0,-1,2)
 check(ghost.ok and ghost.patterns.rows.is_empty() and e.pattern(e.s).rows.is_empty(),"A selected-cell ghost does not complete the four-light column without touching the current grid.")
 check(e.play(0,-1,2)==ghost,"Placement commits exactly the hover calculation.")
 e._light(e.s,1,4)
 check(e.pattern(e.s).pairs==[0],"An aligned upper and lower lamp earn a pair.")
 e.s.hand=[D.card("torch")]
 check(e.play(0,-1,5,4).ok and e.pattern(e.s).pairs==[1],"Torch relay moves rather than duplicating the occupied cell.")
 e._light(e.s,4)
 check(e.pattern(e.s).full and e.s.lights==8,"Eight occupied cells activate the double effect.")
 e.s.intent=[]
 e.s.lamp=10
 e.s.progress=0
 e.s.watch=0
 e.s.chamber=["calm","ebb"]
 var ship:=e.ship_value()
 var result:=e.end_round()
 check(result.ship==ship and e.s.lamp>=14 and e.s.progress>=ship+6,"End of turn grants doubled row warmth and paired-boat progress.")
 e.s.relics.append("R26")
 e._light(e.s,2)
 check(e.columns(e.s)==4 and Pattern.slots(4).size()==12,"The oil barrel gives each lane a third rack without moving legacy slots.")
 e.s.grid=Pattern.EMPTY.duplicate();e.s.parade_pending=false;e.s.fog={Vector2i(0,1):true}
 e._light(e.s,1,1)
 check(Vector2i(0,1) in Sea.lit_cells(e.s) and Vector2i(0,2) not in Sea.lit_cells(e.s),"One lamp illuminates only its full lane.")
 e._light(e.s,1,5)
 check(e.pattern(e.s).pairs==[1],"Both lamps link their own lane.")
 e._new_threat(e.s,"T03",Vector2i(2,1))
 var target:Dictionary=e.s.intent.back()
 var force:int=target.force
 e._disperse(e.s,e.s.intent.find(target),4)
 check(int(target.force)==force-8,"A linked lane doubles drive-off damage.")
 e._light(e.s,10)
 check(e.s.get("parade_pending",false) and e.s.fog.is_empty(),"Four paired lanes clear the fog and start the parade.")
 check(e.s.get("bridge_discount",false),"A completed vertical bridge discounts the hand.")
 e._reset_parade(e.s)
 check(e.s.lights==0,"The next lighting cycle clears the completed parade.")

func check_v23_tutorial() -> void:
 var tutorial=preload("res://scripts/ancient/night_watch/nw_tutorial.gd").new()
 var board:Rules=tutorial.make_board()
 check(board.play(0,0,-1,-1,Vector2i(2,1)).ok and tutorial.card_done(board),"Tutorial one sinks the marked vessel with real cannon resolution.")
 tutorial.advance()
 board=tutorial.make_board()
 check(Presentation.incoming(board).leak==6,"Tutorial two previews six damage before shielding.")
 check(board.play(0,-1).ok and tutorial.card_done(board),"Tutorial two can prevent all incoming leak.")
 tutorial.advance()
 board=tutorial.make_board()
 check(board.play(0,0,-1,-1,tutorial.TARGET).ok and tutorial.card_done(board) and board.s.ap==3,"Tutorial three uses the real mine, sinking two vessels and refunding one point.")
 tutorial.advance()
 board=tutorial.make_board()
 check(tutorial.seal(board) and board.s.closure=="evacuated","Tutorial four uses the actual gate closure.")
 for step in 4:
  var replay=preload("res://scripts/ancient/night_watch/nw_tutorial.gd").new()
  replay.step=step
  replay.skip()
  check(replay.finished and replay.skipped,"Tutorial can be skipped at each step.")

func check_pirate_and_gadgets() -> void:
 var e:=Rules.new(1,false,24)
 e.start()
 e.s.watch=3
 e._prepare_watch()
 var target:=e._find(e.s,D.PIRATE)
 check(target>=0 and e.s.intent[target].force==44 and e.threat_intent(e.s.intent[target]).action=="hook","The 44-health boss telegraphs the hook before taking a card.")
 e._resolve_threats([])
 check(e.s.pirate_hold.size()==1 and e.s.hand.size()==4,"The telegraphed hook removes one actual hand card.")
 if e.s.pirate_hold.is_empty():return
 var hostage:int=e.s.pirate_hold[0].uid
 check(e.threat_intent(e.s.intent[target]).force==10 and e.threat_intent(e.s.intent[target]).snuff==3,"The next salvo openly announces its two damage types.")
 e.s.hand.append(D.card("signal",true))
 e.s.intent[target].force=8
 check(e.play(e.s.hand.size()-1,target).ok and e.s.pirate_defeated and e.s.pirate_hold.is_empty(),"Dispersal returns the stolen set.")
 check(e.s.hand.any(func(card):return card.get("uid",0)==hostage) and e.s.hand.size()>=6,"The exact stolen card returns and draws two more.")
 var flee:=Rules.new(1,false,90)
 flee.start()
 flee.s.watch=3
 flee._prepare_watch()
 for i in range(D.THREATS[D.PIRATE][6]):
  flee.s.intent=flee.s.intent.filter(func(threat):return threat.id==D.PIRATE)
  flee.s.gate=35
  flee.s.progress=flee.goal()
  flee.end_round()
 flee.seal_gate_now()
 var stolen_count:int=flee.s.ransom.size()
 check(flee.mode=="ransom" and stolen_count>0 and flee.s.cards.size()==D.START.size()-stolen_count,"A retreat removes the exact instances held as ransom.")
 if flee.s.ransom.is_empty():return
 flee.s.bank=30
 var restored:int=flee.s.ransom[0].uid
 check(flee.redeem(0) and flee.s.bank==0 and flee.s.cards.any(func(card):return card.uid==restored),"Thirty coins restore one exact card.")
 check(not flee.redeem(0),"A second ransom cannot be paid with no money.")
 if stolen_count>1:check(flee.leave_ransom(),"The player can abandon unpaid ransom.")
 check(flee.mode=="reward" and flee.s.cards.size()==D.START.size()-stolen_count+1,"Skipping ransom leaves unredeemed cards behind.")
 e.s.gadgets=[0,1,2]
 e.s.hand=[D.card("chill"),D.card("chill"),D.card("step")]
 e.s.lamp=10
 var points:int=e.s.ap
 check(e.gadget(0) and e.s.hand.size()==1 and e.s.lamp==12,"Ginger clears the full hand of damp cards without discard damage.")
 check(e.gadget(0) and e.s.fortify==12 and e.gadget(0) and e.s.lights==1 and e.s.ap==points,"Full gadget belt consumes one item per use with no change to AP.")
 e.s.gadgets=[8,9,6]
 e.s.played=0
 check(not e.gadget(0) and e.gadget(0,-1,0),"The family letter requires an actual card to discard.")
 check(e.gadget(0) and e.card_cost(e.s,D.card("step"))==0 and e.gadget(0) and e.s.leak_guard==3,"Lotus stew and salve set their single-round protections.")

func pad(button:JoyButton,down:=true) -> void:
 var event:=InputEventJoypadButton.new()
 event.button_index=button
 event.pressed=down
 root.push_input(event,true)

func check_win_and_pad(won:Dictionary) -> void:
 var save:=Save.new()
 save.path="user://night_watch_v2_street.json"
 save.map_id="ancient"
 save.x=4320.0
 save.facts["chapter.seen.ancient"]=true
 check(Store.settle(save,won,[]) and save.save()==OK,"An independent victory writes a durable record through the real store.")
 var chapter=load("res://scenes/ancient/chapter.tscn").instantiate()
 chapter.state.path=save.path
 root.add_child(chapter)
 await process_frame
 var row:Node3D=chapter.level.get_node_or_null("NightWatchLanterns")
 check(row!=null and row.get_child_count()==6 and row.get_children().all(func(lantern):return lantern.visible),"Reloading the real ancient street creates six additional visible 3D lanterns.")
 chapter.open_night_watch(1,false)
 var hud=chapter.watch_stage
 check(hud.world.bay.scene_file_path=="res://scenes/ancient/night_watch_bay.tscn" and hud.world.bay.get_viewport().find_world_3d()!=chapter.renderer.viewport.find_world_3d(),"An independent bay and camera are used from the chapter entry point.")
 check(hud.world.bay.guns.size()==Sea.ROWS and hud.world.bay.banners.size()==Sea.ROWS,"The independent bay provides one 3D gun port for every lane.")
 var enter:=InputEventKey.new()
 enter.physical_keycode=KEY_ENTER
 enter.pressed=true
 var starting_mode:String=hud.rules.mode
 hud.intro_left=hud.INTRO_DURATION
 hud.input(enter)
 check(hud.intro_left==0.0 and hud.rules.mode==starting_mode,"Skipping the curtain does not also commit a setup choice.")
 if hud.rules.mode=="setup":hud.rules.start()
 pad(JOY_BUTTON_DPAD_RIGHT)
 pad(JOY_BUTTON_A)
 check(hud.rules.mode=="map" and hud.rules.s.starter==1,"Controller selects a starter pack in the real scene.")
 pad(JOY_BUTTON_DPAD_DOWN)
 pad(JOY_BUTTON_A)
 check(hud.rules.route.floor==0 and hud.rules.mode!="map","Controller chooses a reachable map location in the real scene.")
 hud.rules.mode="play"
 hud._tick_micro_guide()
 check(hud.guide_step==-1 and not chapter.nw_guide_done(),"Headless entry skips the guide without consuming the first-time fact.")
 hud.guide_enabled=true
 hud._tick_micro_guide()
 check(hud.guide_step==0 and hud.overlay.is_empty(),"First-turn hint appears without taking modal input.")
 hud.rules.s.ap=5
 hud.rules.s.hand=[D.card("ribs"),D.card("step")]
 pad(JOY_BUTTON_DPAD_RIGHT)
 pad(JOY_BUTTON_A)
 pad(JOY_BUTTON_DPAD_DOWN)
 pad(JOY_BUTTON_A)
 check(hud.rules.s.grid[1] and hud.rules.s.hand.size()==1,"Controller selects a hand card, navigates the grid and confirms a placement.")
 hud._tick_micro_guide()
 check(hud.guide_step==1,"The first legal move advances the hint without interrupting controller placement.")
 hud.rules.s.gate_ready=true
 hud._tick_micro_guide()
 check(hud.guide_step==2 and hud.overlay.is_empty(),"Gate hint stays nonmodal.")
 hud.rules.s.gate_ready=false
 hud._finish_micro_guide()
 check(chapter.state.facts.get("nw_guide_done",false) and hud.guide_step==-1,"Dismissing the hint records the fact.")
 hud.rules.s.intent=[]
 hud.rules.s.hand=[D.card("salvo")]
 hud.rules.s.ap=5
 hud.rules.s.mutator=""
 hud.rules._new_threat(hud.rules.s,"T26")
 hud.rules.s.intent[0].sea_cell=Vector2i(1,0)
 pad(JOY_BUTTON_DPAD_RIGHT)
 pad(JOY_BUTTON_DPAD_UP)
 check(hud.sea_cursor==Vector2i(1,0) and hud.target==0,"The controller enters the projected sea grid and chooses the intended vessel.")
 pad(JOY_BUTTON_A)
 check(hud.rules.last.get("sea_area",[]).size()==4 and hud.rules.s.intent[0].force==14,"The console gamepad confirms the cannon attack at the edge of the grid.")
 pad(JOY_BUTTON_Y)
 check(hud.overlay=="deck","Y opens the deck in the world input route.")
 pad(JOY_BUTTON_B)
 var space:=InputEventKey.new()
 space.physical_keycode=KEY_SPACE
 space.pressed=true
 var before_round:int=hud.rules.s.round
 hud.input(space)
 check(hud.rules.s.round==before_round and not hud.rules.last.get("round",false),"Space with nothing selected cannot spend a turn.")
 hud.rules.s.ap=3
 pad(JOY_BUTTON_START)
 pad(JOY_BUTTON_START,false)
 check(hud.rules.s.round==before_round and hud.end_confirm>0.0,"Start warns before spending unused energy.")
 pad(JOY_BUTTON_START)
 pad(JOY_BUTTON_START,false)
 check(hud.rules.last.get("round",false) and hud.resolving==0 and not hud.juice.busy(),"Confirmed Start resolves immediately in headless.")
 await check_v11_stage_lock(hud)
 check_v15_menus(hud)
 chapter.queue_free()
 await process_frame
 await create_timer(0.35).timeout
 for suffix in ["",".bak",".tmp"]:
  var file:=ProjectSettings.globalize_path(save.path+suffix)
  if FileAccess.file_exists(file):DirAccess.remove_absolute(file)

func check_route_and_builds() -> void:
 var Map=preload("res://scripts/ancient/night_watch/nw_map.gd")
 var map=Map.new(702)
 check(map.layers==Map.new(702).layers and map.layers!=Map.new(703).layers,"Night patrol maps are seeded and other seeds change the layout.")
 check(map.layers.size()==10 and map.layers[4][0].boss in Map.BOSSES[4] and map.layers[7][0].boss in Map.BOSSES[7] and map.layers[9][0].boss=="T12","The three boss layers converge at 5, 8 and 10.")
 for depth in range(1,10):
  for lane in range(map.layers[depth].size()):
   check(map.layers[depth-1].any(func(node):return lane in node.links),"Every location is reachable through a connected predecessor.")
 for starter in range(4):
  var run:=Rules.new(1,false,702,{"route":true})
  check(run.start() and run.mode=="starter" and run.pick_starter(starter) and run.mode=="map","Independent mode starts with a real starter choice.")
  check(run.s.cards.size()==D.START.size()+(7 if starter==3 else 6) and run.s.surprises.size()==2 and D.STARTERS[starter][4] in run.s.relics,"A starter supplies signature cards, two enchanted surprises and a relic.")
  check(not run.choose_node(99) and run.route.floor==-1,"An invalid route choice changes neither layer nor lane.")
  run.choose_node(0)
  check(run.route.floor==0 and not run.node.is_empty(),"A valid choice consumes exactly one route layer.")
  check(not run.choose_node(0),"You must resolve the chosen node before selecting another.")
 var narrative:=Rules.new(0,true,702,{"route":true})
 check(narrative.start() and narrative.route==null and narrative.max_watches==3 and narrative.mode=="play","Story mode still starts directly in the three-watch battle.")
 var e:=Rules.new(1,false,21)
 e.start()
 e.s.ap=5
 e.s.gate=12
 e.s.intent=[]
 e._new_threat(e.s,"T16")
 e._new_threat(e.s,"T22")
 e.s.hand=[D.card("gate_cannon")]
 var before:=e.s.duplicate(true)
 var ghost:=e.simulate_play(0,-1)
 check(ghost.ok and ghost.state.gate==0 and ghost.state.intent[0].force==18 and ghost.state.intent[0].stun==1 and ghost.state.intent[1].force==13 and e.s==before,"The gate cannon spends all shield, respects armor and fog caps, and previews without side effects.")
 check(e.play(0,-1)==ghost,"The expanded effects commit the exact same preview.")
 e.s.hand=[D.card("triple"),D.card("grow",true)]
 e.s.played=0
 e.s.ap=5
 e.play(0,-1)
 e.play(0,-1)
 check(e.s.gate==27 and e.s.next_repeat==1,"Watergate triple triggers the specification-upgraded nine-shield card three times.")
 e.s.hand=[D.card("fire_chain"),D.card("shout"),D.card("grow")]
 e.s.ap=5
 e.play(0,-1)
 e.play(0,-1)
 check(e.card_cost(e.s,e.s.hand[0])==0,"A zero cost card lets chain fire make the remaining card free for the turn.")
 e.s.hand=[D.card("burn_lamps")]
 e._light(e.s,3)
 e.play(0,-1)
 check(e.s.lights==0 and e.s.progress>=45,"Lamp inferno consumes all lights and gains passage.")
 e.s.hand=[D.card("grow"),D.card("stone"),D.card("grow"),D.card("step")]
 e.s.hand[0].enchant="speed"
 e.s.hand[1].enchant="double"
 e.s.hand[2].enchant="crit"
 e.s.hand[3].enchant="retain"
 e.s.gate=0
 e.s.ap=5
 check(e.card_cost(e.s,e.s.hand[0])==0,"Speed discounts the previewed fee.")
 e.play(1,-1)
 check(e.s.gate==16,"Echo repeats the card effects.")
 e.play(1,-1)
 check(e.s.gate==25,"Critical rounds a fifty percent increase in output.")
 e._discard_hand(e.s)
 check(e.s.hand.size()==1 and e.s.hand[0].enchant=="retain","Guard retains exactly the tagged hand card.")
 e.s.intent=[]
 e._new_threat(e.s,"T16")
 e._new_threat(e.s,"T17")
 var logs:Array=[]
 e._new_threat(e.s,"T03")
 e._resolve_threats(logs)
 check(e.s.intent[2].armor==6 and e.s.intent[2].command_next==3,"Command reinforces each enemy vessel for the next turn.")
 e.s.intent.remove_at(2)
 e.s.intent[1].phase=0
 e._resolve_threats(logs)
 check(e._find(e.s,"T01")>=0,"Living driftwood spawns in a free slot.")
 e.s.intent=[]
 e._new_threat(e.s,"T20")
 e.s.gate=8
 e.s.progress=0
 e.s.bank=0
 check(e.rescue_fire() and e.s.gate==2 and e.s.progress==45 and e.s.bank==30,"An emergency ship rescue uses shield and grants both rewards.")
 var service:=Rules.new(1,false,51,{"route":true})
 service.s.mutator=""
 service.start()
 service.pick_starter(3)
 service.mode="workshop"
 service.s.bank=20
 check(service.choose_service(1) and service.service_card(0) and service.s.bank==0 and service.s.steles.size()==1,"Workshop carving costs twenty and removes the card.")
 service.mode="workshop"
 check(service.choose_service(0) and service.service_card(0) and D.ENCHANTS.has(service.s.cards[0].enchant),"Forge applies a single persistent enchantment.")
 service.mode="market"
 service.s.bank=80
 check(service.choose_service(2) and service.pick_reward(0) and service.s.bank==15,"Market buys a relic at its displayed cost.")
 check(service.skip_event() and service.mode=="market" and service.skip_event() and service.mode=="map","Leaving a shelf returns to the market and leaving the market reopens the route.")
 service.mode="camp"
 service.s.lamp=6
 check(service.choose_service(0) and service.s.lamp==14,"Camp restores eight city lights.")

 check_route_completion_and_weather()

func check_route_completion_and_weather() -> void:
 var game:=Rules.new(1,false,8675,{"route":true})
 game.start()
 game.pick_starter(0)
 var bosses:Array=[]
 var expected:Array=[game.route.layers[4][0].title,game.route.layers[7][0].title,game.route.layers[9][0].title]
 for depth in range(10):
  var options:=game.route.available()
  check(game.mode=="map" and not options.is_empty(),"Resolving each site reopens the connected frontier.")
  if options.is_empty():return
  game.choose_node(options[0])
  check(game.route.floor==depth,"The route advances exactly one layer after a valid choice.")
  if game.mode=="play":
   if game.node.kind=="boss":bosses.append(game.node.title)
   game.s.intent=[]
   game.s.progress=game.goal()
   game.s.wave_index=game.s.wave_schedule.size()
   game.s.p3=3 if depth==9 else game.s.p3
   game.end_round()
   if game.mode=="reward":
    check(game.rewards.size()==3 and game.pick_reward(0),"Winning a defense gives three distinct reward choices.")
  else:game.skip_event()
 check(bosses==expected and game.outcome.get("result","")=="won","The full route can finish only after all three boss layers.")
 var elite:=Rules.new(1,false,521,{"route":true})
 elite.start()
 elite.pick_starter(0)
 elite.choose_node(elite.route.available()[0])
 elite.node.kind="elite"
 elite.node.weather="storm"
 elite._prepare_watch()
 elite.s.intent=[]
 elite._new_threat(elite.s,"T16")
 var raw:int=elite.s.intent[0].force
 var lit:float=elite.s.lamp
 elite.s.lightning_cell=elite.s.intent[0].sea_cell
 elite.s.intent[0].delay=1
 elite.s.gate=30
 elite._resolve_threats([])
 check(elite.s.intent[0].force==raw-10 and elite.s.lamp==lit-1,"Storm strikes the enemy for ten through its armor and costs a city lamp.")
 elite.node.weather="moon"
 elite._prepare_watch()
 elite.s.hand=[D.card("reverse")]
 elite.s.ap=4
 var preview:=elite.simulate_play(0,-1)
 check(preview.ok and preview.state.tide==5 and elite.tide_forecast().all(func(level):return level==5),"The blood-moon lock is consistent in play and tide forecast.")
 elite.s.intent=[]
 elite.s.progress=elite.goal()
 var old_cards:int=elite.s.cards.size()
 elite.s.wave_index=elite.s.wave_schedule.size()
 elite.end_round()
 check(elite.mode=="reward" and elite.s.cards.size()==old_cards+1 and elite.s.bank>=55 and D.RELICS[elite.s.relics[-1]][2]>=3 and D.ENCHANTS.has(elite.s.cards[-1].enchant),"An elite win awards coins, a rare relic, an enchanted card and a three-choice card reward.")


class TimelineProbe extends RefCounted:
 var dragging:=false
 var calls:Array=[]
 func _play_fx(kind:String,data:Dictionary) -> void:
  calls.append([kind,data.get("index",-1)])

func check_juice_timeline() -> void:
 var Juice=preload("res://scripts/ancient/night_watch/nw_juice.gd")
 var animation=Juice.new()
 var probe:=TimelineProbe.new()
 animation.beats(0.09,[{"kind":"base"},{"kind":"total"}])
 check(not animation.busy(),"Headless bypasses presentation scheduling.")
 animation.silent=false
 animation.queue(0.24,"impact")
 animation.beats(0.09,[{"kind":"base"},{"kind":"total"}])
 animation.tick(probe,0.095)
 check(probe.calls==[["beat",0]],"The presentation queue preserves time order even when strikes are queued first.")
 animation.hit_stop=0.045
 animation.tick(probe,0.045)
 check(is_equal_approx(animation.time,0.095) and probe.calls.size()==1,"Hit-stop freezes presentation time without pausing the rules.")
 animation.accelerate()
 animation.tick(probe,0.08)
 check(probe.calls==[["beat",0],["beat",1],["impact",-1]] and not animation.busy(),"Double speed still plays every cue in causal order.")
 var e:=Rules.new(1,false,23)
 e.start()
 e.s.ap=5
 e.s.morale=12
 e.s.intent=[]
 e._new_threat(e.s,"T16")
 e.s.intent[0].force=9
 e.s.hand=[D.card("signal",true)]
 e.s.hand[0].enchant="double"
 e.s.relics=["R24"]
 var before:=e.s.duplicate(true)
 var preview:=e.simulate_play(0,0)
 var calls:=Presentation.card_beats(e.s.hand[0],preview)
 check(preview.ok and e.s==before and e.play(0,0)==preview,"The visible chain is read from the same pure preview as commit.")
 check(calls.any(func(beat):return beat.kind=="relic") and calls.any(func(beat):return beat.kind=="enchant") and calls[-1].gain==preview.progress,"The chain identifies actual relic and repeat triggers and ends on the real committed gain.")
 var hits:=Presentation.removals(before.intent,e.s.intent)
 check(hits.size()==1 and hits[0].retired and hits[0].slot==0,"A retired target leaves a positional cue even after its slot is gone.")


func check_combat_ecology() -> void:
 var Map=preload("res://scripts/ancient/night_watch/nw_map.gd")
 var weather:Dictionary={}
 var fourth:Dictionary={}
 var third:Dictionary={}
 for seed in range(1,151):
  var route=Map.new(seed)
  check(route.layers[0].all(func(node):return node.kind=="battle"),"The first floor contains only guard battles.")
  weather[route.mutator]=true
  third[route.layers[4][0].boss]=true
  fourth[route.layers[7][0].boss]=true
 check(weather.size()==5 and third.size()==2 and fourth.size()==2,"Seeds span five mutators and both independent boss pools.")
 var e:=Rules.new(1,false,552)
 e.start()
 e.s.intent=[]
 e._new_threat(e.s,"T26")
 var ram:Dictionary=e.s.intent[0]
 ram.sea_cell=Vector2i(Sea.GATE_COL-2,1)
 e.s.terrain={}
 check(ram.force==22 and e.threat_intent(ram).force==0,"The ram telegraphs a non-attacking charge.")
 e._resolve_threats([])
 check(e.threat_intent(ram).force==18,"Full ram attack uses its printed value at every watch.")
 ram.weak=1
 check(e.threat_intent(ram).force==12,"Weakened attacks round 65 percent of the displayed value.")
 e.s.intent=[]
 e._new_threat(e.s,"T16")
 var flagship:Dictionary=e.s.intent[0]
 flagship.vulnerable=2
 flagship.phase=1
 e.s.ap=0
 check(not e._disperse(e.s,0,7) and flagship.armor==0 and flagship.force==31 and e.s.ap==1 and e.threat_intent(flagship).action=="skip","Vulnerable drives eleven damage through ten armor, refunds energy and stuns.")
 flagship.armor=6
 flagship.scorch=5
 e.s.gate=0
 var lamps:float=e.s.lamp
 e._resolve_threats([])
 check(flagship.force==26 and flagship.armor==6 and flagship.scorch==4 and e.s.lamp==lamps,"Burn ignores plate, loses one stack and the stunned cannon does not fire.")
 e.s.hand=[D.card("ginger")]
 e.s.ap=3
 e.play(0,-1)
 e._begin_round()
 e.s.hand=[D.card("stone")]
 var gain:=e.simulate_play(0,-1)
 check(gain.cost==0 and gain.gate==12 and not gain.state.prepared,"Prepare discounts and amplifies one card on the next round.")
 e.s.hand=[D.card("gate_cannon"),D.card("market_lights")]
 e.s.discard=[D.card("oil")]
 e.s.ap=4
 e.play(0,-1)
 e.play(0,-1)
 check(e.s.exhausted.any(func(c):return c.id=="gate_cannon") and e.s.exhausted.any(func(c):return c.id=="oil") and e.s.hand.any(func(c):return c.id=="ember" and e.card_cost(e.s,c)==0),"One-use cannon and cleansed oil enter exhaust while Ember is a free hand token.")
 e.s.mutator="market"
 e.s.intent=[]
 e._new_threat(e.s,"T16")
 check(e.market_price(65)==39 and e.s.intent[0].armor==16,"The market mutator provides the six-tenths discount and six additional plates.")
 e.s.mutator="tide"
 check(e._tide_step(0)==2 and e._tide_step(3)==-2,"Surge moves the tide twice as far.")
 e.s.mutator="fire"
 e._disperse(e.s,0,1)
 check(e.s.intent[0].scorch==2,"Starfire adds burn even when the hit is fully absorbed.")



func check_remaining_mutators() -> void:
 var e:=Rules.new(1,false,5,{"route":true})
 e.s.mutator="fire"
 e.start()
 check(e.s.max_lamp==16 and e.s.lamp==16,"Starfire visibly lowers the maximum and starting lamps.")
 e.pick_starter(0)
 e.choose_node(0)
 e.s.mutator="forge"
 e._offer_rewards()
 check(e.rewards.any(func(prize):return D.ENCHANTS.has(prize.get("enchant",""))),"Forge guarantees a selectable enchanted reward.")
 e.s.mutator="last_stand"
 e.s.watch=1
 e.s.lamp=10
 e.node={"kind":"battle","weather":""}
 e._prepare_watch()
 check(e.s.hand.size()==6 and e.s.ap==5 and e.s.lamp==10,"Last Stand adds one opening card and energy without recovering lamps.")
 e.s.intent=[]
 e._new_threat(e.s,"T08")
 e._resolve_threats([])
 check(e.s.discard.filter(func(card):return card.id=="oil").size()==2,"The first oil action pollutes the discard pile.")
 e.s.hand=[D.card("oil"),D.card("oil"),D.card("step")]
 e._resolve_threats([])
 check(e.s.lamp==4 and e.s.hand.size()==1 and e.s.exhausted.size()==2,"The telegraphed fire pot burns four lamps plus two oil cards.")

func check_playable_routes() -> void:
 # These runs only choose legal moves. They never replace the hand, shields, boss health or progress.
 for seed_value in [4,8,10,14]:
  var outcome:=play_complete_route(seed_value,1,{4:2,8:1,10:3,14:0}[seed_value])
  check(outcome.won and outcome.floor==10 and outcome.path.size()==10,"Full standard route from seed %d completes via real plays: %s"%[seed_value,outcome])
  var effects:Dictionary=outcome.world_effects
  check(effects.get("highest_cleared_layer")==10 and effects.get("visited_sites",[]).size()==10 and (("T12" in effects.get("boss_ids",[]))==bool(outcome.peak_defeated)),"Winning reports all ten stops and records a peak defeat only if it was actually defeated.")

func play_complete_route(seed_value:int,tier:int,starter:int) -> Dictionary:
 var run:=Rules.new(tier,false,seed_value,{"route":true})
 run.start()
 run.set_pact("fire" if starter%2==0 else "fog")
 run.pick_starter(starter)
 var path:Array=[]
 for action in range(150):
  match run.mode:
   "map":
    var choice:=-1
    var best:=-100
    for lane in run.route.available():
     var node:Dictionary=run.route.layers[run.route.floor+1][lane]
     var rank:int={"camp":8 if run.s.lamp<=13 else 4,"workshop":6,"market":5 if run.s.bank>=35 else 1,"unknown":4,"battle":2,"elite":-3,"boss":0}[node.kind]
     if node.weather=="storm":rank-=1
     if rank>best:best=rank;choice=lane
    if not run.choose_node(choice):break
    path.append(run.node.get("boss",run.node.kind) if run.node.kind=="boss" else run.node.kind)
   "play":
    play_turn(run)
    if run.mode=="play" and not run.seal_gate_now():run.end_round()
   "reward":
    var choice:=0
    var best:=-1000.0
    for i in range(run.rewards.size()):
     var prize:Dictionary=run.rewards[i]
     var quality:={"gate_cannon":12,"salvo":12,"grow":5,"united":3,"steal":6,"fire_chain":5,"jack":5,"counter":7,"burn_lamps":11,"triple":8,"red_river":4,"prayer":4,"swim":4,"hearths":4}
     var offer:Dictionary=D.card(prize.id).effects
     var score:float=float(quality.get(prize.id,1))+float(offer.get("warm",0))*3+float(offer.get("morale",0))*1.5+float(offer.get("gate",0))*0.3+float(offer.get("light",0))*2+int(prize.has("enchant"))*3
     if score>best:best=score;choice=i
    run.pick_reward(choice)
   "ransom":run.leave_ransom()
   "camp":
    if run.s.lamp<run.s.max_lamp-3:run.choose_service(0)
    else:
     run.choose_service(1)
     var upgraded:=false
     for i in range(run.s.cards.size()):
      if run.s.cards[i].id in ["signal","stone","ribs","bread"] and run.service_card(i):upgraded=true;break
     if not upgraded:run.skip_event()
   "market":
    if run.s.bank>=run.market_price(65):run.choose_service(2)
    else:run.skip_event()
   "shop":
    if run.rewards.is_empty() or not run.pick_reward(0):run.skip_event()
   "event":
    if not run.choose_event(0):run.skip_event()
   "workshop":
    if run.s.get("grafts_made",0)==0:
     var donor:int=run.s.cards.find_custom(func(card):return card.id=="stone")
     var target:int=run.s.cards.find_custom(func(card):return card.id=="bread")
     if run.graft_cards(donor,target):continue
    run.choose_service(0)
    var etched:=false
    for i in range(run.s.cards.size()-1,-1,-1):
     if D.SPECIAL_NOTES.has(run.s.cards[i].id) and run.service_card(i):etched=true;break
    if not etched:run.skip_event()
   "ending":break
 return {"won":run.outcome.get("result","")=="won","peak_defeated":run.s.broke_peak,"world_effects":run.outcome.get("world_effects",{}),"floor":run.route.floor+1,"path":path,"reason":run.outcome.get("reason",""),"closure":run.outcome.get("closure",""),"mutator":run.route.mutator,"progress":run.s.progress}

func play_turn(run:Rules) -> void:
 for index in range(run.s.gadgets.size()-1,-1,-1):
  var item:int=run.s.gadgets[index]
  if item in [0,2,3] and run.s.lamp<run.s.max_lamp-2:run.gadget(index)
  elif item in [4,9]:run.gadget(index)
  elif item==6 and danger(run,run.s)>0:run.gadget(index)
 if run.s.lamp<run.s.max_lamp-8 and 0 in run.s.seals:run.stamp(0,-1)
 for move in range(18):
  if run.mode!="play":return
  if run._find(run.s,"T20")>=0 and run.rescue_fire():continue
  var refugee:=run._find(run.s,"T09")
  if refugee>=0 and run.s.progress>=8 and run.s.progress<run.goal() and run.escort_ship(refugee):continue
  var before:=run.s
  var risk:=danger(run,before)
  var best:=-1
  var best_target:=-1
  var best_cell:=Sea.NONE
  var best_other:=Sea.NONE
  var best_lamp:=-1
  var best_source:=-1
  var best_choices:Dictionary={}
  var merit:=0.15
  var boss_health:=force_total(before,true)
  for i in range(before.hand.size()):
   var card:Dictionary=before.hand[i]
   var spatial:bool=Sea.CARD_RANGES.get(card.id,"") in ["cross","lane"] or (card.effects.has("grid") and card.effects.grid!="global")
   var targets:=range(Sea.ROWS*Sea.COLS) if spatial else (range(before.intent.size()) if run.requires_target(card) else [-1])
   for choice in targets:
    var aim:=Vector2i(choice%Sea.COLS,choice/Sea.COLS) if spatial else Sea.NONE
    var target:int=Sea.at(before.intent,aim) if spatial else choice
    var other:=Sea.NONE
    if card.id in Grid.RETARGET:
     for point in Sea.cells(aim,"all"):
      if Grid.placement_error(before,card,aim,point).is_empty():other=point;break
    var lamp:=-1
    var source:=-1
    for pos in Pattern.slots(run.columns(before)):
     if before.grid[pos]:source=pos
     elif lamp<0:lamp=pos
    if card.id=="mirror_lamp":
     lamp=-1
     for pos in Pattern.slots(run.columns(before)):
      if before.grid[pos] and not before.grid[(pos+4)%8]:lamp=pos;break
    var picks:Dictionary={}
    var next:=run.simulate_play(i,target,lamp,source,aim,other)
    if next.has("choice"):
     var indices:Array=[]
     for n in range(next.choice.cards.size()):indices.append(n)
     indices.sort_custom(func(a,b):return int(next.choice.cards[a].cost)>int(next.choice.cards[b].cost))
     picks["order" if next.choice.kind=="order" else "discard"]=indices.slice(0,int(next.choice.count))
     next=run.simulate_play(i,target,lamp,source,aim,other,picks)
    if not next.get("ok",false):continue
    var remaining:Dictionary=next.state
    var value:=(risk-danger(run,remaining))*(7.0 if before.lamp<=10 else 3.4)+float(next.lamp)*6.0+float(next.morale)*3.4
    value+=minf(maxf(0.0,run.goal()-before.progress),float(next.progress))*0.6
    value+=(boss_health-force_total(remaining,true))*2.55+(force_total(before,false)-force_total(remaining,false))*0.43
    value+=(remaining.lights-before.lights)*7.2+(remaining.hand.size()-before.hand.size()+1)*1.3
    value+=(remaining.ap-before.ap)*0.8+minf(15.0,remaining.gate)*0.26-minf(15.0,before.gate)*0.26
    if card.id=="triple" and before.ap>=3 and before.hand.size()>=2:value+=8
    if card.id=="gate_cannon" and force_total(before,false)==0:value-=40
    if card.id=="burn_lamps" and remaining.lights+3<before.lights and boss_health<next.progress:value-=9
    if card.id=="red_river" and before.lamp>12 and before.hand.size()>=3 and run.goal()-before.progress>40:value+=25
    if value>merit:
     merit=value;best=i;best_target=target;best_cell=aim;best_other=other;best_lamp=lamp;best_source=source;best_choices=picks
  if best>=0:run.play(best,best_target,best_lamp,best_source,best_cell,best_other,best_choices)
  elif before.ap==0 and before.hand.size()>=2 and not before.burn:
   var burn:=-1
   for i in range(before.hand.size()):
    if before.hand[i].id in ["chill","oil","step","release"]:burn=i;break
   if burn<0:
    if risk<run.s.lamp:break
    burn=before.hand.find_custom(func(card):return float(card.effects.get("gate",0))<=0)
    if burn<0:break
   run.burn(burn)
  else:
   var swap:int=run.s.hand.find_custom(func(card):return card.id in D.BASIC or card.id in ["chill","oil"])
   if swap<0 or not run.redraw_card(swap):break
 if run.s.gate<14 and run.s.morale>=run.mobilize_cost() and danger(run,run.s)>3:
  run.mobilize(1)
 var keep:=-1
 var armor:=0
 for i in range(run.s.hand.size()):
  var shield:int=run.s.hand[i].effects.get("gate",0)
  if shield>armor:armor=shield;keep=i
 if keep>=0:run.retain_card(keep)


func force_total(state:Dictionary,bosses:bool) -> float:
 var total:=0.0
 for foe in state.intent:
  if bosses and D.THREATS[foe.id][1]!="主":continue
  total+=float(foe.force)+0.65*float(foe.get("armor",0))-0.60*float(foe.get("scorch",0))
 return total

func danger(run:Rules,world:Dictionary) -> float:
 var sum:=0
 var direct:=0
 for foe in world.intent:
  var action:=run.Enemy.intent(foe,world)
  sum+=int(action.force)*(2 if action.action=="double" else 1)
  direct+=int(action.snuff)
 return maxf(0.0,sum-float(world.gate))+direct



func check_formations_and_phases() -> void:
 var run:=Rules.new()
 run.start()
 run.s.intent=[]
 for i in range(4):
  run._new_threat(run.s,["T26","T28","T27","T30"][i])
  run.s.intent[-1].sea_cell=[Vector2i(3,0),Vector2i(3,1),Vector2i(1,2),Vector2i(4,1)][i]
 var foes:Array=run.s.intent
 check(foes.size()==4 and foes[1].armor==12,"A four-boat formation has space for every ship and the turtle starts plated.")
 foes[0].phase=1
 check(run.threat_intent(foes[0]).force==20 and run.threat_intent(foes[3]).snuff==5,"The horn changes both the ram and fire forecast.")
 run._disperse(run.s,0,10)
 check(foes[0].force==17,"Only the adjacent vessel takes half dispersal.")
 run.s.ap=1
 run.s.relics.append("R46")
 run._disperse(run.s,1,12)
 check(foes[1].stun==1 and run.s.ap==2,"Breaking turtle armor stuns the vessel and refunds energy.")
 check(run.threat_intent(foes[1]).action=="skip","The broken turtle skips its advertised move.")
 run._disperse(run.s,0,10)
 check(foes[0].force==7,"The broken turtle no longer shields its neighbor.")
 run.s.hand=[D.card("horn_shot")]
 var horn:=run.simulate_play(0,2)
 check(horn.ok and horn.retired and horn.state.intent[0].weak==1 and horn.state.intent[-1].weak==1 and foes[2].force==14,"The horn goes down in preview without touching live state and applies fleet-wide Weak.")
 check(run.play(0,2)==horn,"Preview and commit agree on formation-wide effects.")
 run.s.intent=[]
 for id in ["T28","T30","T27"]:run._new_threat(run.s,id)
 run.s.intent[0].sea_cell=Vector2i(0,0)
 run.s.intent[1].sea_cell=Vector2i(1,1)
 run.s.intent[2].sea_cell=Vector2i(2,2)
 run.s.intent[1].force=2
 run.s.hand=[D.card("powder_fuse")]
 var blast:=run.play(0,1)
 check(blast.ok and blast.retired and run.s.intent.size()==1 and run.s.intent[0].force==10 and run.s.intent[0].armor==12,"A lit fuse explodes through neighboring armor and can kill the horn in the same resolution.")
 check(blast.beats.any(func(beat):return beat.kind=="detonation"),"The same calculation emits a detonation beat.")
 run.s.intent=[]
 run._light(run.s,2)
 run._new_threat(run.s,"T29")
 var lit:int=run.s.lights
 run.s.relics.append("R49")
 run.s.morale=6
 run._resolve_threats([])
 check(run.s.lights==lit and run.s.resin_used,"Resin absorbs the first lamp snuff.")
 run._resolve_threats([])
 check(run.s.morale==4,"The water ghost alternates from snuffing to demoralizing.")
 run._resolve_threats([])
 check(run.s.lights==lit-1,"The next snuff is no longer absorbed.")
 for id in D.BOSS_PHASES:
  run.s.intent=[]
  run._new_threat(run.s,id)
  var boss:Dictionary=run.s.intent[0]
  boss.armor=0
  run.s.pirate_hold=[D.card("rope"),D.card("bread")]
  var half:=floori(float(boss.force)/2.0)
  run._disperse(run.s,0,int(boss.force)-half,false,true)
  check(not boss.get("shifted",false),"Exactly half health does not switch phase.")
  run._disperse(run.s,0,1,false,true)
  check(boss.shifted and boss.vulnerable==2 and run.threat_intent(boss).action==D.BOSS_PHASES[id][1][0][0],"Each boss changes to the correct vulnerable phase.")
  if id==D.PIRATE:check(run.s.pirate_hold.size()==1 and boss.armor==12,"Black Sail returns one captive and gains twelve armor.")
  run.s.effects_log=[]
  run._disperse(run.s,0,1,false,true)
  check(run.s.effects_log.is_empty(),"Phase transition is emitted just once.")
 var dawn:=Rules.new(1,false,23,{"route":true})
 dawn.start()
 dawn.pick_starter(0)
 dawn.route.floor=9
 dawn.node=dawn.route.layers[9][0]
 dawn.s.watch=4
 dawn._prepare_watch()
 dawn.s.round=2
 dawn._begin_round()
 dawn.s.round=4
 dawn.s.intent=dawn.s.intent.filter(func(ship):return ship.id=="T12")
 dawn.s.steles=[D.card("stone")]
 dawn._begin_round()
 check(dawn.s.p3==3 and dawn.s.lights==Pattern.slots(dawn.columns(dawn.s)).size() and dawn.s.stele_hits>0 and dawn.opening.any(func(beat):return beat.kind=="phase"),"Flood phase three lights the city and fires the steles in the same opening timeline.")
 check(D.COUNTER_CARDS.size()==12 and D.COUNTER_CARDS.all(func(id):return Presentation.SHORT_RULES[id].size()==2),"Each counter card has two lines of plain Chinese text.")

func check_city_exchange() -> void:
 var save:=Save.new()
 check(save.night_watch_world_effects().is_empty(),"Old saves expose an empty world-effects table.")
 check(save.visit_night_watch_site("fish") and not save.visit_night_watch_site("daily.rope"),"Both real wharf actions share one location record.")
 save.visit_night_watch_site("teahouse")
 save.visit_night_watch_site("workshop.rubbing")
 save.set_ancient_trace("hydrology_deduced",true)
 var life:Dictionary=save.life_loop()
 life.upgrades["shade"]=true
 life.recipes_unlocked["shrimp"]=true
 check(save.set_ancient_trace(Life.KEY,life),"City fixtures use the normal trace setter.")
 var carry:=Store.carry(save)
 carry.route=true
 check(carry.city_support.sites.size()==6 and carry.city_support.lines.size()==6,"All six genuine city sites contribute to the opening brief.")
 var run:=Rules.new(1,false,14,carry)
 run.start()
 run.pick_starter(1)
 check(run.s.gadgets.has(0) and run.s.city_shade and run.s.city_shrimp and run.s.cards.any(func(item):return item.id=="rope" and item.get("enchant","")=="speed"),"Starting pack applies the city aid it describes.")
 run.choose_node(run.route.available()[0])
 check(run.s.lights>=1 and run.s.gate>=6,"The first battle receives the workshop lamp and guard shield.")
 run.s.intent=[]
 run._new_threat(run.s,D.PIRATE)
 run._disperse(run.s,0,70,false,true)
 run.s.progress=run.goal()
 run.end_round()
 run.seal_gate_now()
 check(run.retreat(),"A completed guard point permits a banked retreat.")
 check(Store.settle(save,run.outcome,[]),"The new writeback commits through PlayerTraceData.")
 var checkpoint:="user://qa_nw_city_exchange.json"
 save.path=checkpoint
 var restored:=Save.new()
 restored.path=checkpoint
 var written:=save.save()
 var read_back:=restored.load_save()
 var loaded:=restored.night_watch_world_effects()
 check(written==OK and read_back and loaded.get("abandoned",false) and int(loaded.get("highest_cleared_layer",0))==1 and loaded.get("boss_ids",[])==[D.PIRATE] and loaded.get("visited_sites",[]).size()==1,"City writeback survives a regular save and load: %s / %s / %s"%[written,read_back,loaded])
 if FileAccess.file_exists(checkpoint):DirAccess.remove_absolute(ProjectSettings.globalize_path(checkpoint))
 var effects:=save.night_watch_world_effects()
 check(effects.abandoned and effects.highest_cleared_layer==1 and effects.boss_ids==[D.PIRATE] and effects.visited_sites.size()==1 and "全员撤入内城" in effects.inscriptions,"Writeback includes the real chosen location, cleared layer, defeated boss, and retirement inscription.")
 effects.boss_ids.clear()
 check(save.night_watch_world_effects().boss_ids==[D.PIRATE],"Readers cannot mutate the saved writeback by editing the returned data.")
 var service:=Rules.new(0,false,21,{"route":true})
 service.start()
 service.pick_starter(0)
 service.mode="event"
 service.event_id="E23"
 check(not service.choose_event(1),"The lantern procession refuses an offer of a fish lamp if none is lit.")
 service._light(service.s,1)
 check(service.choose_event(1) and service.s.lights==0 and service.s.cards.any(func(card):return card.id=="paired_watch"),"The procession exchanges an actual fish lamp for its counter card.")

func check_sea_battle() -> void:
 var run:=Rules.new(1,false,29)
 run.start()
 var state:=run.s
 check(state.terrain.size()>=2 and state.terrain.size()<=3 and state.terrain.keys().all(func(cell):return Sea.inside(cell)),"Every battle gets two or three legal terrain tiles.")
 check(Sea.cells(Vector2i(1,1),"all").size()==20 and Sea.cells(Vector2i(1,1),"lane").size()==5,"The bay has twenty cells and every lane spans five columns.")
 state.terrain={}
 state.intent=[]
 state.reserve=[]
 for id in ["T26","T28","T27","T03","T30"]:run._new_threat(state,id)
 check(state.intent.size()==4 and state.reserve==["T30"],"A full offshore column queues the fifth vessel.")
 run._sail_and_drift(state)
 run._deploy_reserve(state)
 check(state.intent.size()==5 and state.intent[-1].sea_cell.x==0 and state.reserve.is_empty(),"Reinforcements enter only through the cleared offshore column.")
 state.intent=[]
 for id in ["T01","T26"]:run._new_threat(state,id)
 check(state.intent.all(func(foe):return foe.sea_cell.x==0) and state.intent[0].sea_cell!=state.intent[1].sea_cell,"Threats use separate offshore starting tiles.")
 var ram:Dictionary=state.intent[0]
 var first:Vector2i=ram.sea_cell
 state.gate=40
 var hits:Array=[]
 run._resolve_threats(hits)
 check(ram.sea_cell==first+Sea.RIGHT and hits.is_empty(),"A raft is harmless while it travels to the harbor.")
 for round_no in range(Sea.GATE_COL-1):run._resolve_threats(hits)
 check(ram.sea_cell.x==Sea.GATE_COL and not state.intent.has(ram) and not hits.is_empty(),"The raft reaches the harbor, hits, and breaks apart.")
 state.intent=[]
 for i in range(4):
  run._new_threat(state,["T26","T26","T08","T16"][i])
  state.intent[-1].sea_cell=[Vector2i(1,1),Vector2i(0,1),Vector2i(1,0),Vector2i(2,2)][i]
 state.hand=[D.card("salvo")]
 state.ap=5
 var snapshot:=state.duplicate(true)
 var result:=run.simulate_play(0,0,-1,-1,Vector2i(1,1))
 check(result.ok and result.sea_area.size()==5 and run.s==snapshot,"A cross reveals five squares without mutating the battle.")
 check(result.state.intent[0].force==14 and result.state.intent[1].force==17 and result.state.intent[2].force==13 and result.state.intent[3].armor==10,"Center takes eight, orthogonal neighbors take five, and the diagonal is untouched.")
 check(run.play(0,0,-1,-1,Vector2i(1,1))==result,"Cross preview and settlement share the same resolution.")
 state=run.s
 state.terrain={Vector2i(1,2):{"kind":"reef"}}
 state.intent=[]
 for id in ["T16","T26","T16"]:run._new_threat(state,id)
 state.intent[0].sea_cell=Vector2i(0,1)
 state.intent[1].sea_cell=Vector2i(1,1)
 state.intent[2].sea_cell=Vector2i(2,2)
 state.hand=[D.card("release")]
 state.ap=5
 var wave:=run.play(0,1,-1,-1,Vector2i(3,1))
 check(wave.ok and wave.sea_area.size()==5 and wave.state.intent[0].force==26 and wave.state.intent[0].armor==10 and wave.state.intent[1].force==16 and wave.state.intent[2].force==32,"Only the chosen row is pushed and both colliding vessels take six through armor.")
 state=run.s
 run._sea_push(state,state.intent[2],Vector2i.LEFT)
 check(state.intent[2].sea_cell==Vector2i(1,2) and state.intent[2].force==18 and state.intent[2].armor==4,"A push onto a reef strips six armor and deals fourteen independent true damage.")
 state.intent=[]
 state.terrain={Vector2i(2,1):{"kind":"current","dir":Vector2i.DOWN}}
 for id in ["T26","T09"]:run._new_threat(state,id)
 state.intent[0].sea_cell=Vector2i(1,1)
 state.intent[1].sea_cell=Vector2i(1,0)
 run._light(state,3)
 run._sail_and_drift(state)
 check(state.intent.size()==1 and state.intent[0].sea_cell==Vector2i(2,2) and state.escorts>0,"Current drifts a ship into the next lane while a lit channel safely escorts the refugee.")

 state.terrain={}
 state.intent[0].sea_cell=Vector2i(2,0)
 run._resolve_threats([])
 var light_foe:Dictionary=state.intent[0]
 var before_light_hit:int=light_foe.force
 run._disperse(state,0,2,false)
 check(light_foe.force==before_light_hit-3,"A ship entering a single-lamp lane receives the advertised fifty percent damage bonus.")

func grid_battle() -> Rules:
 var run:=Rules.new(1,false,29)
 run.start()
 run.s.intent=[]
 run.s.reserve=[]
 run.s.terrain={}
 run.s.devices={}
 run.s.fire={}
 run.s.fog={}
 run.s.ap=5
 run.s.lamp=20
 run.s.round=1
 return run

func grid_foe(run:Rules,id:String,tile:Vector2i) -> Dictionary:
 run._new_threat(run.s,id,tile)
 return run.s.intent[-1]

func grid_card(run:Rules,id:String,tile:=Sea.NONE,second:=Sea.NONE) -> Dictionary:
 run.s.hand=[D.card(id)]
 run.s.ap=5
 return run.play(0,Sea.at(run.s.intent,tile),-1,-1,tile,second)

func check_grid_deployables() -> void:
 var run:=grid_battle()
 var origin:=Vector2i(0,1)
 var site:=Vector2i(1,1)
 check(grid_card(run,"lay_stake",site).ok and run.s.devices[site].hp==16,"A stake deploys onto a free tile with its printed durability.")
 check(not grid_card(run,"lay_net",site).ok,"A second device cannot share the same grid tile.")
 var foe:=grid_foe(run,"T26",origin)
 run._sail_and_drift(run.s)
 check(foe.sea_cell==origin and foe.force==16 and run.s.devices[site].hp==8,"The stake blocks sailing, damages the ram and absorbs its impact.")
 check(grid_card(run,"repair_grid").ok and run.s.gate==6 and run.s.devices[site].hp==16,"Repair fully restores device durability and adds six shield.")
 run=grid_battle()
 grid_card(run,"lay_mine",site)
 var near:=grid_foe(run,"T31",origin)
 var adjacent:=grid_foe(run,"T34",Vector2i(2,2))
 var far:=grid_foe(run,"T34",Vector2i(4,2))
 run._sea_push(run.s,near,Sea.RIGHT)
 check(not run.s.devices.has(site) and near.force==2 and near.scorch==4 and adjacent.force==6 and far.force==20,"Entering a mine detonates exactly the nine-cell neighborhood with true damage and scorch.")
 run=grid_battle()
 grid_card(run,"lay_raft",Vector2i(2,1))
 var rear:=grid_foe(run,"T34",Vector2i(0,1))
 var lead:=grid_foe(run,"T34",Vector2i(3,1))
 Grid.round_devices(run,run.s)
 check(lead.force==14 and rear.force==20 and Vector2i(2,1) in Sea.lit_cells(run.s),"The lantern raft lights its tile and fires at the leading enemy.")
 run=grid_battle()
 grid_card(run,"lay_net",site)
 foe=grid_foe(run,"T31",origin)
 run._sea_push(run.s,foe,Sea.RIGHT)
 check(foe.delay==1 and foe.vulnerable==2 and not run.s.devices.has(site),"The consumed net pins a ship and exposes two vulnerability.")
 run=grid_battle()
 grid_card(run,"lay_straw",site)
 grid_foe(run,"T34",Vector2i(1,0))
 run.s.hand=[]
 run.s.relics.append("R56")
 run._resolve_threats([])
 check(run.s.lamp==20 and run.s.devices[site].hp==14 and run.s.hand.size()==2 and run.s.hand[-1].id=="ember" and run.card_cost(run.s,run.s.hand[-1])==0 and run.s.straw_ap==1,"Straw ships redirect cannon damage, draw one card, generate a free arrow and use their relic.")
 run._discard_hand(run.s)
 check(run.s.hand.size()==2,"Both straw-boat rewards stay for the upcoming player turn.")

func check_grid_geometry() -> void:
 var run:=grid_battle()
 var start:=Vector2i(0,0)
 var second:=Vector2i(1,1)
 var end:=Vector2i(2,2)
 for tile in [start,second,end]:grid_foe(run,"T34" if tile!=end else "T31",tile)
 run.s.hand=[D.card("ricochet")]
 var before:=run.s.duplicate(true)
 var preview:=run.simulate_play(0,0,-1,-1,start,second)
 check(preview.ok and preview.sea_area==[start,second,end] and run.s==before and preview.state.intent.map(func(foe):return foe.force)==[8,12,12],"Diagonal aiming has three decreasing hits and preview keeps live state intact.")
 check(run.play(0,0,-1,-1,start,second)==preview,"The geometric chain commits exactly what the preview computed.")
 run=grid_battle()
 for row in range(3):grid_foe(run,["T31","T32","T34"][row],Vector2i(2,row))
 var hit:=grid_card(run,"column_barrage",Vector2i(2,1))
 check(hit.ok and hit.sea_area.size()==4 and run.s.intent.map(func(foe):return foe.force)==[6,5,10],"Barrage damages all three occupied tiles in the chosen column.")
 run=grid_battle()
 grid_foe(run,"T31",Vector2i(2,1))
 grid_foe(run,"T26",Vector2i(2,0))
 var shove:=grid_card(run,"lane_shift",Vector2i(2,1),Vector2i(2,0))
 check(shove.ok and run.s.intent.map(func(foe):return foe.force)==[10,16],"Lateral shoves trigger grid collision.")
 run=grid_battle()
 for tile in [Vector2i(1,0),Vector2i(1,2),Vector2i(2,1)]:grid_foe(run,"T31" if tile!=Vector2i(2,1) else "T26",tile)
 run.s.relics.append("R59")
 var pull:=grid_card(run,"vortex_pull",Vector2i(2,1))
 check(pull.ok and pull.sea_area.size()==9 and pull.sea_events.filter(func(event):return event.kind=="collision").size()==2,"The vortex causes multiple independent center collisions.")
 run=grid_battle()
 grid_foe(run,"T31",Vector2i(0,0))
 grid_foe(run,"T26",Vector2i(0,1))
 run.s.relics.append("R60")
 var oil:=grid_card(run,"burn_row",Vector2i(2,1))
 check(oil.ok and oil.sea_area.size()==5 and run.s.fire.size()==5 and run.s.fire[Vector2i(4,1)]==3 and run.s.intent[1].scorch==8 and not run.s.intent[0].has("scorch"),"Fire covers five tiles and a relic adds one turn and doubles scorch.")

func check_grid_fleet() -> void:
 var run:=grid_battle()
 var sail:=grid_foe(run,"T31",Vector2i(0,0))
 var jumper:=grid_foe(run,"T32",Vector2i(0,2))
 Grid.deploy(run.s,"lay_stake",Vector2i(1,2))
 run._sail_and_drift(run.s)
 check(sail.sea_cell==Vector2i(1,1) and jumper.sea_cell==Vector2i(2,2) and run.s.devices[Vector2i(1,2)].hp==16,"The diagonal sails and jumpers use real separate occupancy.")
 run=grid_battle()
 grid_foe(run,"T33",Vector2i(0,1))
 run._resolve_threats([])
 check(run.s.intent.size()==2 and run.s.intent[0].sea_cell==Vector2i(0,1) and run.s.intent[1].id=="T38" and run.s.intent[1].sea_cell==Vector2i(0,0),"The supply ship stays offshore and launches a fast skiff into an adjacent free tile.")
 run=grid_battle()
 var turtle:=grid_foe(run,"T35",Vector2i(1,1))
 var frog:=grid_foe(run,"T36",Vector2i(2,0))
 run.s.round=2
 check(Sea.at(run.s.intent,Vector2i(1,1))==Sea.at(run.s.intent,Vector2i(2,1)) and turtle.armor==14,"The warship has two clickable cells and fourteen armor.")
 run._disperse(run.s,run.s.intent.find(frog),30)
 check(frog.force==14 and Grid.submerged(run.s,frog),"Even-round diving blocks ordinary single-target damage.")
 run._sea_cross(run.s,Vector2i(2,1),10)
 check(turtle.force==38 and turtle.armor==0 and frog.force==8 and not Grid.submerged(run.s,frog),"Cross damage doubles once for the shared warship and surfaces the diving boat.")
 run=grid_battle()
 var armored:=grid_foe(run,"T35",Vector2i(1,1))
 var column:=grid_card(run,"column_barrage",Vector2i(1,0))
 check(column.ok and run.s.intent[0].force==38 and run.s.intent[0].armor==0 and armored.force==44,"The column doubles damage to one underlying two-tile ship and does not mutate the pre-play state.")
 grid_card(run,"burn_row",Vector2i(2,1))
 check(run.s.intent[0].scorch==8,"Fire applies double scorch to the two-tile warship.")
 run=grid_battle()
 grid_foe(run,"T40",Vector2i(3,2))
 var before:int=run.s.progress
 run._sail_and_drift(run.s)
 check(run.s.intent.is_empty() and run.s.progress==before+65 and run.s.relics.size()==1,"A living merchant reaching the gate grants sixty-five passage and a real relic.")

func check_v11_battle_resolution() -> void:
 var route:=Rules.new(1,false,412,{"route":true})
 route.start()
 route.pick_starter(0)
 route.choose_node(0)
 check(route.s.wave_schedule.size()==2 and route.s.intent.size()==1,"The opening encounter stages two waves without crowding the first turn.")
 route.s.intent=[]
 route.s.reserve=[]
 route._new_threat(route.s,"T03",Vector2i(2,1))
 route.s.intent[0].force=1
 route.s.mutator=""
 var first:=grid_card(route,"sniper",Vector2i(2,1))
 check(first.ok and route.mode=="play" and route.s.wave_index==1,"Clearing the first wave retains its advertised offshore lanes until the next turn.")
 var preview:Array=route.s.next_wave_preview.duplicate(true)
 route.end_round()
 check(route.s.wave_index==2 and preview.all(func(item):return route.s.intent.any(func(ship):return ship.id==item.id and ship.sea_cell==Vector2i(0,item.row))),"The next wave arrives in its promised lanes.")
 route.s.intent=[]
 route.s.reserve=[]
 route._new_threat(route.s,"T03",Vector2i(2,1))
 route.s.intent[0].force=1
 var card:=grid_card(route,"sniper",Vector2i(2,1))
 check(card.get("closure")=="cleared" and route.mode=="reward" and route.s.progress==route.goal(),"The last hostile tops up all missing passage and completes the battle immediately.")

 var escorted:=Rules.new(1,false,412,{"route":true})
 escorted.start()
 escorted.pick_starter(0)
 escorted.choose_node(0)
 escorted.s.progress=escorted.goal()-1
 escorted.s.intent=[]
 escorted._new_threat(escorted.s,"T26",Vector2i(1,1))
 var safe:=grid_card(escorted,"bread")
 check(safe.ok and escorted.s.gate_ready and escorted.s.intent.size()==1 and escorted.mode=="play","Reaching the passage target leaves the player in control.")
 check(escorted.seal_gate_now() and escorted.s.closure=="evacuated" and escorted.mode=="reward","The player can seal the gate manually.")

 var terrains:Array=[]
 for configuration in [["battle","",0,"clear"],["elite","",2,"reef"],["battle","storm",2,"storm"],["boss","moon",4,"moon"]]:
  var run:=Rules.new(1,false,412,{"route":true})
  run.start()
  run.pick_starter(0)
  run.choose_node(0)
  run.node={"kind":configuration[0],"weather":configuration[1],"boss":"T12"}
  run.s.watch=configuration[2]
  run._prepare_watch()
  check(run.s.biome==configuration[3],"Rules choose the bay profile from the site and night weather.")
  terrains.append(run.s.terrain)
  if configuration[3]=="storm":check(Sea.inside(run.s.lightning_cell),"Storm publishes a valid strike cell before attack resolution.")
 check(terrains[1].values().filter(func(tile):return tile.kind=="reef").size()==3 and terrains[2].size()==4 and terrains[0]!=terrains[3],"The four bay types have meaningful terrain profiles.")
 var map_a:=route.DefenseMap.new(412)
 var map_b:=route.DefenseMap.new(412)
 var modifiers:Dictionary={}
 for layer in map_a.layers:
  for site in layer:
   if not site.modifier.is_empty():modifiers[site.modifier]=true
 check(map_a.layers==map_b.layers and not modifiers.is_empty(),"Node traits stay seeded across route construction.")
 var neutral:=grid_battle()
 for row in [0,1]:
  grid_foe(neutral,"T09" if row==0 else "T40",Vector2i(0,row))
  Grid.deploy(neutral.s,"lay_stake",Vector2i(1,row))
 var plan:=Sea.advance_plan(neutral.s.intent,neutral.s.devices,neutral.s.round)
 neutral._sail_and_drift(neutral.s)
 check(plan.size()==2 and neutral.s.intent.all(func(ship):return ship.sea_cell.x==1),"Both neutral ship types and their previews cross allied stakes.")

func check_v11_stage_lock(hud) -> void:
 hud.overlay=""
 hud.rules.mode="play"
 hud.rules.s.intent=[]
 hud.rules.s.reserve=[]
 hud.rules.s.wave_index=hud.rules.s.wave_schedule.size()
 hud.rules.s.progress=0
 hud.rules.s.mutator=""
 hud.rules._new_threat(hud.rules.s,"T03",Vector2i(1,1))
 hud.rules.s.intent[0].force=1
 hud.rules.s.hand=[D.card("signal")]
 hud.rules.s.ap=3
 hud.juice.silent=false
 hud._aim_sea(Vector2i(1,1))
 hud._act_card(0,0)
 check(hud.rules.mode=="reward" and hud._presentation_locked() and hud.turn_phase==hud.TurnPhase.CARD_ANIM and hud.frame_intents[0].force==1,"The deep copy retains the vessel and suppresses reward presentation after the rule state advances.")
 var button:=InputEventKey.new()
 button.physical_keycode=KEY_ENTER
 button.pressed=true
 hud.input(button)
 check(hud.rules.mode=="reward" and hud.juice.speed==2.0,"A confirm during animation fast-forwards without taking the reward.")
 for step in range(170):
  hud.tick(0.02)
  if not hud._presentation_locked():break
 check(hud.turn_phase==hud.TurnPhase.TRANSITION_POPUP and not hud._presentation_locked(),"The reward becomes available after the complete presentation.")
 hud.rules.mode="play"
 hud.rules.s.intent=[]
 hud.rules._new_threat(hud.rules.s,"T26",Vector2i(2,1))
 hud.rules.s.hand=[D.card("lane_shift")]
 hud._select_hand(0)
 hud._aim_sea(Vector2i(2,1))
 hud._act_card(0,0)
 check(hud.sea_origin==Vector2i(2,1) and hud.rules.s.hand.size()==1,"First step locks the source without spending the card.")
 button.physical_keycode=KEY_ESCAPE
 hud.input(button)
 check(hud.sea_origin==Sea.NONE and hud.selected<0 and hud.overlay.is_empty(),"Escape cancels a two-step card before it can open the pause menu.")
 hud.rules.mode="play"
 hud.rules.s.intent=[]
 hud.rules.s.lamp=2.0
 hud.rules.s.gate=0
 hud.rules.s.watch=0
 hud.rules.s.chamber=["calm","ebb"]
 hud.rules._new_threat(hud.rules.s,"T34",Vector2i(4,1))
 hud._end_turn()
 check(hud.rules.mode=="ending" and hud.turn_phase==hud.TurnPhase.ENEMY_ANIM and not hud._summary_ready(),"A fatal enemy round cannot reveal the summary before the animations.")
 for step in range(280):
  hud.tick(0.02)
  if hud._summary_ready():break
 check(hud._summary_ready() and not hud.rules.outcome.loss_cause.is_empty(),"The summary becomes available with the cause of the defeat.")
 hud.juice.silent=true
 await process_frame

func check_v12_motion() -> void:
 var motion=load("res://scripts/ancient/night_watch/nw_motion.gd")
 check(motion.sail(0.06)<0.0,"Sailing anticipates against motion before accelerating.")
 check(motion.sail(0.80)>1.0 and is_equal_approx(motion.sail(1.0),1.0),"Sailing overshoots then settles exactly into its logical cell.")
 check(motion.lightning(0.02)==0 and motion.lightning(0.06)>0.9,"Cloud lead precedes HDR main stroke.")
 check(motion.lightning(0.13)==0 and motion.lightning(0.17)>0.70,"Lightning dark interval and 75 percent restrike remain distinct.")
 check(motion.lightning(0.30)>motion.lightning(0.47) and motion.lightning(0.47)>0 and motion.lightning(0.59)==0,"Afterimage decays through 0.58 seconds, without an abrupt early hide.")

func check_odd_variants() -> void:
 check(D.DERIVED.size()==10,"The reconciled derived catalog has ten unique IDs.")
 var expected:Dictionary={"odd":{"base":15},"odd_song":{"base":15},"odd_dispel":{"disperse":10},"odd_soup":{"warm":4},"odd_cheer":{"morale":2}}
 for id in expected:
  var card:Dictionary=D.card(id,true)
  check(card.effects==expected[id] and card.cost==0 and card.temporary and not card.upgraded,"Odd variant values are explicit, free and not upgradeable: "+id)
  check(not D.CARDS.has(id),"Derived variants never enter the main reward pool: "+id)
 var soup:Dictionary=D.card("odd_soup")
 soup.effects.warm=99
 check(D.card("odd_soup").effects.warm==4,"Derived instances cannot mutate the source catalog.")
 var e:=Rules.new(1,false,13118)
 e.start()
 e.s.hand=[D.card("odd_soup")]
 e.s.lamp=10
 var before:Dictionary=e.s.duplicate(true)
 var preview:Dictionary=e.simulate_play(0,-1)
 check(preview.ok and e.s==before,"Variant preview does not mutate state.")
 var committed:Dictionary=e.play(0,-1)
 check(committed==preview and e.s.lamp==14,"Hot soup restores four lamps through the shared preview/commit path.")
 var old_discard:int=e.s.discard.size()
 e._discard(e.s,D.card("odd_cheer"),true)
 check(e.s.discard.size()==old_discard,"Temporary variants disappear instead of entering the discard cycle.")

func check_v13_cards() -> void:
 check(D.CARDS.size()==204 and D.DERIVED.size()==10,"The main and derived catalogs have 214 unique IDs.")
 for id in D.Catalog.ROWS:
  for upgraded in [false,true]:
   var e:=Rules.new(1,false,13118)
   e.start()
   e.s.intent=[];e.s.terrain={};e.s.fire={};e.s.devices={};e.s.grid=Pattern.EMPTY.duplicate();e.s.lights=0
   e.s.ap=5;e.s.lamp=4;e.s.morale=8
   e._new_threat(e.s,"T09" if id=="rescue_hook" else ("T01" if id=="salvage_crew" else "T16"),Vector2i(0,0))
   var card:Dictionary=D.card(id,upgraded)
   check(card.name==D.SPEC[id].name and card.cost==D.SPEC[id].cost and card.face.length()<=28,"Spec identity, cost and 28-character face: "+id)
   e.s.hand=[card,D.card("chill"),D.card("step"),D.card("rope")]
   e.s.deck=[D.card("stone"),D.card("bread"),D.card("rope"),D.card("signal"),D.card("shout")]
   var tile:=Vector2i(2,1)
   var other:=Vector2i(3,1)
   if id=="island_hop":Grid.deploy(e.s,"lay_stake",tile)
   if id=="mirror_lamp":e._light(e.s,1,0)
   if id=="move_lamp":e._light(e.s,1,1)
   var before:Dictionary=e.s.duplicate(true)
   var result:Dictionary=e.simulate_play(0,0,0,1,tile,other)
   var picks:Dictionary={}
   if result.has("choice"):
    var indices:Array=[]
    for i in range(int(result.choice.count)):indices.append(i)
    picks["order" if result.choice.kind=="order" else "discard"]=indices
    result=e.simulate_play(0,0,0,1,tile,other,picks)
   check(result.ok,"Every new card has a legal executable base/upgraded effect: "+id)
   check(e.s==before,"Preview leaves the live run untouched: "+id)
   if result.ok:check(e.play(0,0,0,1,tile,other,picks)==result,"Preview and actual resolution match: "+id)
 var e:=Rules.new(1,false,501)
 e.start();e.s.intent=[];e.s.devices={};e.s.terrain={};e.s.fire={};e.s.ap=5
 e.s.hand=[D.card("stake_wall")]
 var initial:Dictionary=e.s.duplicate(true)
 check(not e.play(0,-1,-1,-1,Vector2i(2,1),Vector2i(4,1)).ok and e.s==initial,"Nonadjacent twin-stake placement refunds the entire transaction.")
 check(e.play(0,-1,-1,-1,Vector2i(2,1),Vector2i(3,1)).ok and e.s.devices.size()==2 and e.s.devices[Vector2i(2,1)].hp==8,"Twin stakes occupy precisely two neighboring empty cells.")
 e.s.devices={};e._new_threat(e.s,"T03",Vector2i(1,1))
 Grid.deploy(e.s,"powder_keg",Vector2i(2,1))
 e.s.intent[0].force=40
 e._sea_push(e.s,e.s.intent[0],Vector2i.RIGHT)
 check(e.s.intent[0].force==24 and e.s.intent[0].stun==1 and not e.s.devices.has(Vector2i(2,1)),"Powder keg inflicts sixteen true damage and stun, then disappears.")
 Grid.deploy(e.s,"guard_post",Vector2i(0,1))
 e.s.intent[0].stun=0
 Grid.round_devices(e,e.s)
 check(e.s.intent[0].force==21,"Guard post attacks the foremost hostile in its own lane for three.")
 e.s.ap=5;e.s.intent[0].armor=20;e.s.hand=[D.card("armor_pick"),D.card("borrow_plate")]
 check(e.play(0,0).ok and e.s.intent[0].armor==12,"Armor pick siphons eight armor.")
 initial=e.s.duplicate(true)
 check(not e.play(0,0).ok and e.s==initial,"Shared per-target round guard prevents a second armor siphon.")
 e.s.hand=[D.card("gong"),D.card("chill")];e.s.ap=3
 var hp:float=e.s.lamp
 initial=e.s.duplicate(true)
 var pending:Dictionary=e.play(0,-1)
 check(pending.has("choice") and e.s==initial,"Unconfirmed discard keeps both cost and hand unchanged.")
 check(e.play(0,-1,-1,-1,Sea.NONE,Sea.NONE,{"discard":[0]}).ok and e.s.lamp==hp and e.s.ap==4,"Voluntary chill discard grants gong AP without extinguishing a lamp.")
 e.s.hand=[D.card("river_map")];e.s.ap=5
 e.s.deck=[D.card("stone"),D.card("bread"),D.card("rope")]
 check(e.play(0,-1,-1,-1,Sea.NONE,Sea.NONE,{"order":[2,0,1]}).ok and e.s.deck[-1].id=="stone" and e.s.deck[-2].id=="rope","River map preserves all cards and applies the chosen next-draw order.")
 e.s.hand=[D.card("beacon_run")];e.s.deck=[D.card("chill"),D.card("bread"),D.card("rope")];e.s.discard=[]
 hp=e.s.lamp
 check(e.play(0,-1,-1,-1,Sea.NONE,Sea.NONE,{"discard":[0,2]}).ok and e.s.hand.size()==1 and e.s.lamp==hp,"Beacon run draws three then discards exactly two, with safe voluntary chill discard.")
 var rhythm=load("res://scripts/ancient/night_watch/nw_rhythm.gd")
 check(rhythm.sample(0.0)==Vector2(0,1) and rhythm.sample(0.25).y<0.01,"118 BPM clock pulses on the beat and decays between beats.")


func check_v13_transactions() -> void:
 for id in D.CARDS:
  var c:=D.card(id)
  check(D.SPEC.has(id) and c.cost==D.SPEC[id].cost and c.has("type"),"All main cards expose the authoritative cost and type: "+id)
  var art:Array=Presentation.card_art(c)
  check(ResourceLoader.exists("res://art/cosart/"+art[0]+"/"+art[1]+".png"),"Every card has an imported portrait: "+id)
 for id in D.THREATS:
  var art:Array=Presentation.threat_art(id)
  check(ResourceLoader.exists("res://art/cosart/"+art[0]+"/"+art[1]+".png"),"All forty enemy roles map to a real sprite: "+id)
 var e:=Rules.new(1,false,13119)
 e.start();e.s.intent=[];e.s.ap=5;e.s.relics=[];e.s.terrain={};e.s.devices={};e.s.hand=[]
 e._new_threat(e.s,"T16",Vector2i(1,0));e.s.intent[0].armor=0;e.s.intent[0].force=100
 var c:=D.card("burn_boat");c.enchant="crit"
 e.s.hand=[c]
 var result:=e.play(0,0)
 check(result.ok and e.s.intent[0].force==87 and e.s.intent[0].scorch==8,"Critical scales numerical damage, not burn stacks.")
 e.s.hand=[D.card("rope")];e.s.hand[0].enchant="double";e.s.ap=5
 e.s.deck=[D.card("stone"),D.card("bread"),D.card("step"),D.card("ribs")];e.s.discard=[]
 var before:int=e.s.drawn
 result=e.play(0,-1,-1,-1,Vector2i(4,2))
 check(result.ok and e.s.drawn-before==int(D.card("rope").effects.draw),"Double enchant repeats effects but not the Step 7 card draw.")
 check(result.state.pipeline[0]==0 and result.state.pipeline[-1]==8 and result.state.pipeline.find(6)<result.state.pipeline.find(7),"Death resolution precedes the final draw step.")
 e.s.hand=[D.card("signal")];e.s.hand[0].enchant="double";e.s.ap=5;e.s.intent=[]
 e._new_threat(e.s,"T03",Vector2i(2,0));e.s.intent[0].force=1
 e._new_threat(e.s,"T03",Vector2i(3,0))
 var spared:int=e.s.intent[1].force
 result=e.play(0,0)
 check(result.ok and e.s.intent.size()==1 and e.s.intent[0].force==spared,"Repeat does not retarget a new ship after its original target sinks.")
 e.s.grid=Pattern.EMPTY.duplicate();e.s.lights=0;e.s.lamp_traits={}
 e._light(e.s,1,0);e._light(e.s,1,4);e.s.lamp_traits[0]="beacon"
 var old_progress:int=e.s.progress
 e._pattern_rewards(e.s)
 check(e.s.progress-old_progress==12,"Beacon doubles its completed paired-light reward without inventing extra occupied slots.")
 e.s.hand=[D.card("move_lamp")];e.s.ap=5
 check(e.play(0,-1,1,0).ok and e.s.lamp_traits.get(1)=="beacon" and not e.s.lamp_traits.has(0),"Moving a special lantern carries its trait with it.")
 var rhythm=load("res://audio/bgm/night_watch_rhythm_118bpm_guide.wav") as AudioStreamWAV
 check(rhythm!=null and absf(rhythm.get_length()-32.0*60.0/118.0)<0.001,"Local battle rhythm contains exactly eight bars at 118 BPM.")

func check_v14_mechanics() -> void:
 var run:=grid_battle()
 run.s.hand=[]
 run.s.deck=[D.card("lay_stake"),D.card("salvo"),D.card("stone"),D.card("stone"),D.card("bread")]
 run._draw(run.s,4,false,true)
 var ids:Array=run.s.hand.map(func(card):return card.id)
 check(ids.has("lay_stake") and ids.has("salvo") and ids.count("stone")==1,"Opening favors two spotlight cards and unique IDs.")
 run.s.hand[0].uid=731
 check(run.retain_card(0),"A regular hand card can be manually retained.")
 run._discard_hand(run.s)
 check(run.s.hand.size()==1 and run.s.hand[0].uid==731 and not run.s.hand[0].has("manual_retain"),"Manual retain protects one discard and then clears.")
 run.s.deck=[D.card("signal")]
 check(run.redraw_card(0) and run.s.hand[0].id=="signal" and not run.redraw_card(0),"Free redraw takes a different ID and is once per turn.")
 run.s.hand=[]
 run.s.deck=[D.card("bread")]
 run.s.turn_kills=0
 run.s.ap=2
 run.s.morale=0
 run.s.wave_index=run.s.wave_schedule.size()
 for position in [Vector2i(0,0),Vector2i(0,1),Vector2i(0,2),Vector2i(1,0)]:
  grid_foe(run,"T03",position)
  run.s.intent[-1].force=1
  run._disperse(run.s,run.s.intent.size()-1,1,false,true)
 check(run.s.turn_kills==4 and run.s.ap==3 and run.s.morale==2 and run.s.hand.size()==1,"Four sinks trigger both combo tiers exactly once.")
 check(run.s.effects_log.filter(func(beat):return beat.kind=="first_sink").size()==1,"A multi-sink turn announces only the first enemy ship.")
 var pay:int=run.s.bank
 run._battle_closure()
 check(run.s.closure=="cleared" and run.s.bank==pay+30 and run.rewards[0].upgraded,"A clean sweep adds 30 and guarantees the primary offer is upgraded.")
 var offers:Array=run.rewards.map(func(offer):return offer.id)
 var dominant:=Store.dominant_school(run.s.cards)
 pay=run.s.bank
 check(D.card(offers[0]).school==dominant and run.reroll_reward() and not run.reroll_reward(),"The primary offer is on-school and rewards can be rerolled once.")
 check(run.s.bank==pay-10 and run.rewards[0].upgraded and run.rewards.all(func(offer):return offer.id not in offers),"The reroll costs ten and contains three new offers.")
 run.mode="workshop"
 var index:int=run.s.cards.find_custom(func(card):return card.id in D.BASIC)
 var school:int=run.s.cards[index].school
 check(run.choose_service(3) and run.service_card(index) and Store.feature(run.s.cards[index].id) and run.s.cards[index].school==school,"Workshop transforms a basic card into same-school specialty.")

 var next_battle:=grid_battle()
 next_battle.s.ships_sunk=4
 next_battle._prepare_watch()
 next_battle.s.intent=[]
 grid_foe(next_battle,"T03",Vector2i(0,1))
 next_battle.s.intent[0].force=1
 next_battle._disperse(next_battle.s,0,1,false,true)
 check(next_battle.s.ships_sunk==5 and next_battle.s.effects_log.any(func(beat):return beat.kind=="first_sink"),"Starting another fight resets the stamp without resetting the run's sink total.")

 var final_turn:=grid_battle()
 final_turn.s.progress=final_turn.goal()
 final_turn.s.round=final_turn.budget()
 final_turn.s.wave_index=final_turn.s.wave_schedule.size()
 final_turn.s.hand=[]
 grid_foe(final_turn,"T26",Vector2i(0,1))
 var finish:=final_turn.end_round()
 check(finish.get("closure")=="evacuated" and final_turn.s.grace==0,"At the budget, reaching the goal closes safely before overtime penalties.")
 var flood:=grid_battle()
 flood.s.watch=4
 flood._prepare_watch()
 flood.s.progress=flood.goal()
 flood._battle_closure()
 check(flood.s.gate_ready and not flood.can_seal_gate(),"Passage alone cannot skip the opening flood waves.")
 var boss:int=flood._find(flood.s,"T12")
 flood._disperse(flood.s,boss,21,false,true)
 check(flood.s.flood_break and flood.s.intent[boss].vulnerable==2,"Breaking the flood below half opens a vulnerability and announces the next surge.")

func menu_key(hud,key:Key) -> void:
 var input:=InputEventKey.new()
 input.pressed=true
 input.physical_keycode=key
 hud.input(input)

func menu_click(hud,point:Vector2) -> void:
 var input:=InputEventMouseButton.new()
 input.button_index=MOUSE_BUTTON_LEFT
 input.pressed=true
 input.position=hud.get_global_transform_with_canvas()*point
 hud.input(input)
 input.pressed=false
 hud.input(input)

func check_v15_menus(hud) -> void:
 hud.juice.silent=true
 hud.juice.begin()
 hud.overlay="difficulty"
 hud.pad_choice=1
 menu_click(hud,hud.menus.option_box(0).get_center())
 check(hud.rules.difficulty==0 and hud.overlay.is_empty(),"Clicking the first vertical difficulty card starts Easy.")
 hud.overlay="difficulty"
 hud.pad_choice=1
 menu_key(hud,KEY_RIGHT)
 menu_key(hud,KEY_ENTER)
 check(hud.rules.difficulty==2,"Right and Enter activate the Hard difficulty card.")
 hud.overlay="difficulty"
 menu_key(hud,KEY_2)
 check(hud.rules.difficulty==1,"A numeric key can select Standard from the three vertical cards.")
 if hud.rules.mode=="setup":hud.rules.start()
 hud.rules.pick_starter(0)
 hud.rules.choose_node(hud.rules.route.available()[0])
 hud.selected=-1
 check(hud.tactical_cells(Sea.NONE).is_empty(),"Idle water has no outlined target cells.")
 hud.rules.s.hand=[D.card("lay_stake")]
 hud.rules.s.ap=5
 hud.rules.s.terrain={Vector2i(2,0):{"kind":"reef"}}
 hud.selected=0
 var untouched:Dictionary=hud.rules.s.duplicate(true)
 var tactical:Dictionary=hud.tactical_cells(Vector2i(2,0))
 check(not tactical.has(Vector2i(2,0)) and tactical.has(Vector2i(4,2)) and hud.rules.s==untouched,"The deploy wash uses pure legal-placement checks and skips reef cells.")
 hud.selected=-1
 var settings=preload("res://scripts/ui/player_settings.gd").new()
 settings.path="user://qa_watch_volume_v15.cfg"
 hud.menus.preferences=settings
 var music:=AudioServer.get_bus_index("Music")
 var sfx:=AudioServer.get_bus_index("SFX")
 var rain:=AudioServer.get_bus_index("Ambience")
 var buses:=[music,sfx,rain]
 var before:Array=[]
 for bus in buses:before.append([AudioServer.get_bus_volume_db(bus),AudioServer.is_bus_mute(bus)])
 menu_key(hud,KEY_ESCAPE)
 menu_click(hud,Vector2(514,281))
 check(hud.overlay=="menu" and is_equal_approx(settings.volumes.Music,0.5) and AudioServer.get_bus_volume_db(music)<float(before[0][0]),"Pause music slider sets its actual AudioServer bus.")
 menu_click(hud,Vector2(764,330))
 check(AudioServer.is_bus_mute(sfx) and AudioServer.is_bus_mute(rain),"The SFX mute includes the weather ambience bus.")
 menu_key(hud,KEY_ESCAPE)
 menu_key(hud,KEY_TAB)
 menu_key(hud,KEY_2)
 check(hud.overlay=="deck" and hud.menus.tab==1 and hud.menus._collection(hud,"deck")==hud.rules.s.deck,"Tab opens the real deck and 2 selects the draw pile.")
 var shoulder:=InputEventJoypadButton.new()
 shoulder.button_index=JOY_BUTTON_RIGHT_SHOULDER
 shoulder.pressed=true
 hud.input(shoulder)
 check(hud.menus.tab==2,"The gamepad shoulder reaches the discard tab.")
 menu_key(hud,KEY_ESCAPE)
 hud.rules.s.closure="cleared"
 hud.rules.s.bank=60
 hud.rules.mode="reward"
 hud.rules._offer_rewards()
 var old:Array=hud.rules.rewards.map(func(prize):return prize.id)
 menu_key(hud,KEY_R)
 check(hud.rules.s.bank==50 and hud.rules.rewards.all(func(prize):return prize.id not in old),"R rerolls the three reward cards.")
 var size_before:int=hud.rules.s.cards.size()
 var pick:String=hud.rules.rewards[1].id
 menu_click(hud,hud.menus.option_box(1).get_center())
 check(hud.rules.mode=="map" and hud.rules.s.cards.size()==size_before+1 and hud.rules.s.cards[-1].id==pick,"The second vertical reward adds the correct card.")
 for i in range(buses.size()):
  AudioServer.set_bus_volume_db(buses[i],before[i][0])
  AudioServer.set_bus_mute(buses[i],before[i][1])
 var path:=ProjectSettings.globalize_path(settings.path)
 if FileAccess.file_exists(path):DirAccess.remove_absolute(path)

func check_v16_crisis() -> void:
 var run:=grid_battle()
 run.s.seals=[0,1,2,3]
 var first:=run._record_loss("试验：第一次漏伤",2.25)
 check(first.seal==-1 and not first.text.is_empty() and run.s.ruined_seals.is_empty(),"Every hit records a city dispatch without ruining a seal below four total leak.")
 var second:=run._record_loss("试验：第二次漏伤",1.75)
 var ruined:int=second.seal
 var third:=run._record_loss("试验：同回合后续漏伤",5.0)
 check(ruined in run.s.ruined_seals and third.seal==-1 and run.s.ruined_seals.size()==1,"Four cumulative leak burns exactly one available seal per round.")
 check(not run.stamp(ruined,-1) and run.s.city_reports.size()==3,"A ruined seal cannot activate and dispatches are retained.")
 run.mode="camp"
 run.s.bank=run.REPAIR_PRICE-1
 check(not run.choose_service(3) and ruined in run.s.ruined_seals,"Unaffordable camp repair leaves the seal ruined.")
 run.s.bank=run.REPAIR_PRICE
 check(run.choose_service(3) and run.s.bank==0 and ruined not in run.s.ruined_seals and ruined in run.s.seals,"Camp repair restores the exact seal and charges the stated amount.")
 run._finish("lost","试验")
 check(run.outcome.city_crisis.districts.size()==1 and run.outcome.city_crisis.lamps_saved==roundi(run.s.lamp),"The final inscription remembers a repaired district and the actual surviving lamps.")
 var real:=grid_battle()
 real.s.seals=[0]
 grid_foe(real,"T34",Vector2i(2,1))
 var attacks:=real.end_round()
 check(attacks.hits.any(func(hit):return hit.get("crisis",{}).get("seal",-1)==0) and real.s.ruined_seals==[0],"Actual trebuchet leakage carries the dispatch and seal loss in the animation log.")

func check_v16b_depth() -> void:
 var workshop:=Rules.new(1,false,51,{"route":true})
 workshop.start()
 workshop.pick_starter(0)
 workshop.mode="workshop"
 var donor:int=workshop.s.cards.find_custom(func(card):return card.id=="stone")
 var receiver:int=workshop.s.cards.find_custom(func(card):return card.id=="bread")
 var size:int=workshop.s.cards.size()
 check(not workshop.graft_cards(donor,donor) and workshop.s.cards.size()==size,"An invalid graft changes neither card.")
 check(workshop.graft_cards(donor,receiver) and workshop.s.cards.size()==size-1,"Grafting atomically consumes the donor.")
 var grafted:Dictionary=workshop.s.cards.filter(func(card):return card.id=="bread")[0]
 var arena:=grid_battle()
 arena.s.hand=[grafted]
 var preview:=arena.simulate_play(0,-1)
 check(preview.ok and preview.gate==6 and arena.play(0,-1)==preview,"Graft adds six shield through the same pure preview and commit.")
 arena.s.commander=0
 var point:=Vector2i(2,1)
 Grid.deploy(arena.s,"lay_stake",point)
 var hostile:=grid_foe(arena,"T03",Vector2i(1,1))
 var before:int=hostile.force
 check(Grid.stake(arena,arena.s,hostile,point) and hostile.force==before-10,"The commander adds four to the stake's six counterdamage.")
 arena.s.intent=[]
 arena.s.commander=1
 var dying:=grid_foe(arena,"T03",Vector2i(0,1))
 var near:=grid_foe(arena,"T03",Vector2i(1,1))
 dying.scorch=4
 arena._sea_damage(arena.s,dying,100)
 check(near.get("scorch",0)==4,"Axiu spreads remaining scorch to the orthogonally adjacent ship.")
 arena.s.commander=2
 arena.s.grid=Pattern.EMPTY.duplicate()
 arena._light(arena.s,4,0)
 check(arena.s.chen_discount and arena.card_cost(arena.s,D.card("bread"))==0,"Chen Bo discounts the hand when the first pattern forms.")
 arena.s.commander=3
 arena.s.deck=[D.card("bread"),D.card("signal"),D.card("stone")]
 arena.s.hand=[]
 arena._impact_commander(arena.s)
 arena._impact_commander(arena.s)
 arena._impact_commander(arena.s)
 check(arena.s.hand.size()==2,"Zhou draws at most twice per round.")
 var night:=Rules.new(1,false,81,{"route":true,"seals":[0,1]})
 night.start()
 for id in D.PACTS:check(night.set_pact(id),"Pact can be toggled before setting out.")
 night.pick_starter(3)
 night.choose_node(night.route.available()[0])
 check(night.pact_stars()==12 and night.s.ruined_seals.size()==1 and night.s.lamp==16,"Opening pacts add twelve stars, damage a seal and remove four city lamps.")
 check(night.s.fog.size()==8 and night.s.fire.size()==5 and night.s.wave_schedule[0].has("T31"),"Fog, fire and forced march modify the real battle opening.")
 night.s.progress=night.goal()
 night._battle_closure()
 check(not night.can_seal_gate(),"Last-lamp pact prohibits evacuation.")
 night.s.terrain={Vector2i(4,2):{"kind":"current","dir":Vector2i.RIGHT}}
 night._sail_and_drift(night.s)
 check(night.s.terrain[Vector2i(4,2)].dir==Vector2i.DOWN,"The rotating current changes direction at end of round.")
 arena=grid_battle()
 var hulk:=grid_foe(arena,"T35",Vector2i(0,1))
 arena._sea_damage(arena.s,hulk,100)
 Grid.deploy(arena.s,"lay_stake",Vector2i(4,2))
 arena.s.devices[Vector2i(4,2)].hp=8
 arena.s.wave_index=arena.s.wave_schedule.size()
 arena._battle_closure()
 arena._next_watch()
 check(arena.s.terrain[Vector2i(0,1)].get("wreck")=="T35" and arena.s.terrain[Vector2i(1,1)].kind=="reef","A two-cell warship carries its wreck into the next fight as reefs.")
 check(arena.s.devices[Vector2i(4,2)].hp==8 and arena.s.devices[Vector2i(4,2)].carried,"A surviving device retains its exact durability across fights.")
 arena.s.relics=["X01"]
 arena.s.gate=0
 arena._gate(arena.s,20)
 check(arena.ap_cap(arena.s)==6 and arena.s.gate==0,"The breaker increases the AP cap while denying new shields.")
 arena.s.relics=["X03"]
 check(arena.hand_cap(arena.s)==8,"The eight-slot artifact expands the hand.")
 arena.s.relics=["X02"]
 arena.s.intent=[]
 var blast_target:=grid_foe(arena,"T03",Vector2i(2,1))
 arena.device_destroyed(arena.s,Vector2i(2,0))
 check(blast_target.force==4,"The powder heirloom adds ten genuine damage in a nine-cell blast.")
 var result:=Rules.new(1,false,543,{"route":true})
 result.start()
 for pact in ["fog","march","fire","stand"]:result.set_pact(pact)
 result.pick_starter(1)
 result._finish("won","试验",true)
 var save:=Save.new()
 check_v16b_breaker_effects()
 var written:=Store.settle(save,result.outcome,[])
 check(written and save.ancient_trace(Store.KEY,{}).has("true_ending"),"Eight stars store the true-ending record and unlock heirlooms through the actual save trace. %s %s"%[written,result.outcome])

func check_v16b_breaker_effects() -> void:
 var run:=grid_battle()
 run.s.relics=["X04"]
 var foe:=grid_foe(run,"T03",Vector2i(2,1))
 run._disperse(run.s,0,7)
 check(foe.force==9 and foe.sea_cell==Vector2i(1,1),"The reduced single hit pushes a surviving target.")
 run.s.relics=["X05"]
 run.s.lamp=10
 run.s.hand=[]
 run.s.deck=[D.card("signal"),D.card("bread")]
 run._lamp(run.s,2)
 run._lamp(run.s,2)
 check(run.s.lamp==12 and run.s.hand.size()==1,"Each heal is weaker and only the first heal draws.")
 run.s.relics=["X06"]
 run.s.progress=0
 run.s.tide=2
 run._light(run.s,1)
 check(run.s.progress==3 and run.s.tide==3,"Lighting a lamp earns passage and raises tide.")
 run.s.relics=["X07"]
 Grid.deploy(run.s,"lay_stake",Vector2i(4,2))
 check(run.s.devices[Vector2i(4,2)].hp==20 and foe.armor==2,"A durable deployment also armors the lead enemy.")
 run.s.relics=["X08"]
 run.s.gate=2
 var second:=grid_foe(run,"T03",Vector2i(2,1))
 foe.force=14
 run._sea_push(run.s,foe,Sea.RIGHT)
 check(foe.force==4 and second.force==4 and second.stun==1 and run.s.gate==1,"The collision charm adds four true damage and spends shield.")
 run.s.relics=["X09"]
 run.s.intent=[]
 run.s.tide=1
 run.s.progress=0
 grid_foe(run,"T03",Vector2i(1,0))
 run._disperse(run.s,0,30,false,true)
 check(run.s.progress==13 and run.s.tide==2,"A kill earns extra passage in exchange for rising tide.")
 run.s.relics=["X10"]
 run.s.progress=0
 run.s.morale=2
 run.s.grid=Pattern.EMPTY.duplicate()
 run._light(run.s,4)
 run._pattern_rewards(run.s)
 check(run.s.progress==3 and run.s.morale==1,"A lit row adds passage and spends morale.")
 run.s.relics=["X11"]
 run.s.hand=[]
 run.s.deck=[D.card("stone"),D.card("signal"),D.card("bread"),D.card("ribs")]
 run._draw(run.s,1)
 run._draw(run.s,1)
 check(run.s.hand.size()==3,"Only the first draw of a round gains the extra card.")
 run.s.relics=["X12"]
 run.s.ap=1
 run.s.gate=8
 foe=grid_foe(run,"T16",Vector2i(1,0))
 run._strip_enemy_armor(run.s,foe,40)
 check(run.s.ap==3 and run.s.gate==5 and foe.stun==1,"Armor break grants two AP while shedding three shield.")

func check_v17a_city_bonds() -> void:
 var save:=Save.new()
 var empty:=Store.carry(save)
 var blank:=Rules.new(1,true,11,empty)
 check(blank.start() and not blank.commander_bond(0) and blank.s.max_lamp==20 and blank.s.revealed_waves.is_empty(),"An empty checkpoint opens the story fight without phantom support.")
 var life:Dictionary=save.life_loop()
 life.coins=15
 life.recipes_unlocked["shrimp"]=true
 life.upgrades["shade"]=true
 check(save.set_ancient_trace(Life.KEY,life),"Daylight profile is validated by the real trace API.")
 check(save.set_ancient_trace("bamboo_frame",{"stability":0.95,"tilt_angle":0.0,"knot_positions":[0.0,0.0,0.0]}),"The bamboo grade is a real carving trace.")
 save.set_ancient_trace("hydrology_deduced",true)
 save.choices["route"]="dock"
 var carry:=Store.carry(save)
 check(carry.city_support.commanders==[true,true,true,true] and carry.city_support.cards.size()==6,"Each daytime relationship issues the corresponding commander badge.")
 for narrative in [true,false]:
  carry.route=not narrative
  var run:=Rules.new(1,narrative,11,carry)
  check(run.start(),"A supported run accepts the usual setup.")
  if not narrative:
   run.pick_starter(1)
   run.choose_node(run.route.available()[0])
  check(run.s.max_lamp==22 and run.s.bank==40 and run.s.lights>=1 and run.s.gate>=6,"Both entry paths apply lamp, fish-lamp, shield and coin aid.")
  for id in ["bread","ribs","lay_stake"]:
   check(run.s.cards.any(func(card):return card.id==id and card.upgraded),"Daylight grants upgraded "+id)
  check(run.s.hand.any(func(card):return card.id=="lay_stake" and card.upgraded),"Shen's upgraded barricade is guaranteed in the opening hand.")
  run.s.weather="storm"
  var oil_boat:={"id":"T08","phase":1,"sea_cell":Vector2i(1,1)}
  check(run.threat_intent(oil_boat).snuff==3,"A storm lantern shade mitigates one point of oil damage.")
  var lit:float=run.s.lamp
  run._discard(run.s,D.card("chill"),true)
  check(run.s.lamp==lit,"The same shade protects against the wet-cold card in a storm.")
  check(run.s.revealed_waves.size()==run.s.wave_schedule.size() and run.s.next_wave_preview==run.s.revealed_waves[1],"Dock forecast is the actual complete wave plan.")
  run.s.watch=1
  run._prepare_watch()
  check(run.s.revealed_waves.is_empty() and run.s.lights>=1 and run.s.gate>=6,"Dock knowledge is first-battle only while Chen and Shen help each battle.")
 life.gifts_given["zhou:crucian"]=1
 save.choices["route"]="alley"
 save.set_ancient_trace(Life.KEY,life)
 var alley:=Rules.new(1,true,11,Store.carry(save))
 alley.start()
 check(alley.s.gadgets.has(D.GADGETS.find("药囊")) and alley.s.bank==15 and alley.s.morale==1,"Zhou's gift exchanges the coin aid for medicine, and the alley starts with extra morale.")

func check_v17b_watch_archive() -> void:
 var run:=Rules.new(1,false,34,{"route":true})
 run.set_pact("fog");run.set_pact("march");run.set_pact("fire");run.set_pact("stand")
 run.start()
 run.pick_starter(3)
 run.mode="workshop"
 run.s.cards=[D.card("stone"),D.card("signal")]
 check(run.graft_cards(0,1),"The workshop records the real graft recipient.")
 run.s.ruined_seals=[2,3]
 run.s.damaged_districts=["水门值房","南街竹灯铺","西埠船行"]
 run.s.lamp=12
 run.s.max_lamp=22
 run.s.ships_sunk=18
 run.s.watch=4
 run.s.closure="cleared"
 run._finish("won","试验")
 var save:=Save.new()
 var path:="user://qa_nw_v17b_archive.json"
 save.path=path
 check(Store.settle(save,run.outcome,[]) and save.save()==OK,"The real payout writes all v17B fields to the existing save.")
 var restored:=Save.new()
 restored.path=path
 check(restored.load_save(),"The expanded archive passes the normal checkpoint validator.")
 var report:=restored.night_watch_world_effects()
 check(report.get("pact_stars")==8 and report.get("true_ending") and report.get("commander_id")=="zhou" and report.get("commander_name")=="水师老周","Eight-star victory and its actual commander survive a checkpoint round trip.")
 check(report.get("burnt_districts")==["南街竹灯铺","西埠船行"] and report.get("grafted_cards")==[D.card("signal").name+" · 拓"],"The live fire list excludes the repaired district, and the graft retains its card name.")
 check(report.get("lamps_kept")==12 and report.get("lamps_max")==22 and report.get("ships_sunk")==18 and report.get("closure")=="cleared","The archive receives actual final lamps, sinks and closure.")
 var later:=Rules.new(1,true,41)
 later.start()
 later._finish("retreat","试验")
 check(Store.settle(restored,later.outcome,[]) and Store.history(restored).result=="retreat" and Store.eight_star_history(restored).grafted_cards==report.grafted_cards,"A newer battle has its own history without erasing the eight-star archive.")
 if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func check_overhaul_guarantees() -> void:
 for build in range(5):
  for seed_value in range(1,201):
   var run:=Rules.new(0,build==4,seed_value,{"route":build!=4})
   run.start()
   if build<4:
    run.pick_starter(build)
    run.choose_node(run.route.available()[0])
   var no_attack:=false
   var no_defence:=false
   for turn in range(5):
    run.s.ap=3
    run.s.round=turn+1
    run.s.intent=[]
    run._new_threat(run.s,"T26",Vector2i(4,3))
    run.s.discard.append_array(run.s.hand.filter(func(card):return not card.get("temporary",false)))
    run.s.hand=[]
    run._draw_hand(run.s,5)
    var has_attack:bool=run.s.hand.any(func(card):return run._fits_role(run.s,card,["offense","control"]))
    var has_defence:bool=run.s.hand.any(func(card):return run._fits_role(run.s,card,["defense","control"]))
    check(not(no_attack and not has_attack) and not(no_defence and not has_defence),"Consecutive unusable hand, build %d, seed %d, turn %d."%[build,seed_value,turn+1])
    no_attack=not has_attack
    no_defence=not has_defence

func check_overhaul() -> void:
 var run:=grid_battle()
 var st:=run.s
 check(Sea.ROWS==4 and Sea.COLS==5 and Pattern.slots(3).size()==8,"Four navigable lanes and eight basic fish lamps.")
 for lane in range(4):
  var ship:=grid_foe(run,["T26","T42","T34","T31"][lane],Vector2i(1,lane))
  check(run._sea_push(st,ship,Sea.RIGHT)=="moved" and Sea.at(st.intent,Vector2i(2,lane))>=0,"Every lane supports movement and hit testing.")
  var hp:int=ship.force
  run._disperse(st,Sea.at(st.intent,Vector2i(2,lane)),1,false,true)
  check(ship.force==hp-1,"Each lane supports damage resolution.")
  run._light(st,1,Pattern.COLUMNS[0][lane])
 check(run.pattern(st).rows==[0] and st.bridge_discount,"Four lamps complete the bridge and discount the next play.")
 st.fog={Vector2i(0,3):true}
 var hp:int=st.intent[-1].force
 run._light(st,1,5)
 run._light(st,1,4)
 check(st.fog.is_empty() and st.intent[-1].force==hp-6,"A 2×2 lamp square clears fog and hits the full fleet.")
 st.chamber=["calm","ebb","surge","calm","thunder","surge"]
 st.chamber_seen=0
 run.Tactics.reveal(run,st,2)
 check(st.chamber_seen==2,"Peek exposes the next two chamber slots.")
 check(grid_card(run,"invert_tide").ok and run.s.chamber[0]=="ebb" and run.s.chamber_seen>=1,"Invert rotates and reveals.")
 check(grid_card(run,"force_tide").ok and run.s.chamber[0]=="surge","Force resolves and consumes the current tide.")
 st=run.s
 st.chamber=["calm","surge","ebb"]
 st.chamber_seen=0
 st.bet_used=false
 st.lamp=12
 st.ap=0
 var passage:int=st.progress
 check(run.wager(1) and st.lamp==13 and st.ap==2 and st.progress==passage+8 and not run.wager(1),"A matching wager pays lamp and AP and doubles calm passage exactly once.")
 st.bet_used=false
 st.ap=0
 st.deck=[D.card("bread")]
 st.hand=[]
 check(run.wager(1) and st.lamp==11 and st.ap==0 and st.hand.size()==1,"A miss still resolves the tide and draws one consolation card.")
 run=grid_battle()
 st=run.s
 var first:=grid_foe(run,"T42",Vector2i(1,0))
 var second:=grid_foe(run,"T42",Vector2i(1,1))
 run.Tactics.cast(run,st,"chain_link",first.sea_cell,second.sea_cell,1.0)
 run._sea_damage(st,first,10)
 check(first.force==16 and second.force==18,"Chain transmits eighty percent true damage.")
 check(run._sea_push(st,first,Sea.RIGHT)=="moved" and second.sea_cell==Vector2i(2,1),"Chain copies displacement.")
 run.Tactics.cast(run,st,"deflect_bow",first.sea_cell,Sea.NONE,1.0)
 check(run.Tactics.redirect(run,st,first,{"force":5,"snuff":0}) and second.force==13,"Borrowed fire lands on the intended neighbor.")
 run=grid_battle()
 st=run.s
 first=grid_foe(run,"T42",Vector2i(0,3))
 run._disperse(st,0,10,false)
 check(first.force==24,"The iron bow absorbs eighty percent of a frontal hit.")
 first.armor=6
 st.terrain[Vector2i(1,3)]={"kind":"reef"}
 run._sea_push(st,first,Sea.RIGHT)
 check(first.force==10 and first.armor==0 and first.stun==1 and run.threat_intent(first).force==0,"Reef collision breaks armor and cancels the attack.")
 run=grid_battle()
 st=run.s
 first=grid_foe(run,"T41",Vector2i(1,0))
 second=grid_foe(run,"T42",Vector2i(2,0))
 check(run._sea_push(st,first,Sea.RIGHT)=="collision" and second.force==4 and second.stun==1,"A barrel ship explodes on impact and interrupts its collision target.")
 run=grid_battle()
 st=run.s
 first=grid_foe(run,"T43",Vector2i(1,3))
 check(first.disguised,"The scout passes for a civilian in a dark lane.")
 run._light(st,1,9)
 check(not first.disguised and first.stun==1 and first.vulnerable==1,"Lighting the scout lane reveals and interrupts it.")
 st.hand=[D.card("bread"),D.card("sluice_flush")]
 second=grid_foe(run,"T44",Vector2i(2,2))
 check(second.hooked_card.id=="sluice_flush" and st.hand.size()==1,"The hook steals the highest-cost instance.")
 run._sea_damage(st,second,100)
 check(st.hand.size()==2 and run.card_cost(st,st.hand.back())==0,"A sinking hook ship returns its card at zero cost.")

 run=grid_battle()
 st=run.s
 st.hand=[D.card("signal")]
 st.deck=[D.card("bread"),D.card("stone")]
 st.discard=[D.card("ribs")]
 var choices:=run.redraw_options(0)
 check(choices.size()==3 and choices[2].card.id=="ribs" and run.redraw_card(0,2) and st.hand[0].id=="ribs" and st.deck.size()==2 and st.redraw_used,"Dispatch offers three choices across available piles and keeps both unchosen cards.")
 run.mode="reward"
 var picks:=run.engraving_options()
 check(picks.size()==3 and run.engrave(0,2) and st.cards[0].wall_trait==picks[2] and not run.engrave(1,0),"Engraving stores the selected trait on exactly one deck card per won battle.")
