extends RefCounted

const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const Sea=preload("res://scripts/ancient/night_watch/nw_sea_grid.gd")
const ARMOR:={"T16":10,"T25":14,"T28":12,"T35":14}
const FLEET:=["T03","T07","T08","T13","T15","T16","T18","T22","T24","T25","T26","T27","T28","T30","T31","T32","T33","T34","T35","T36","T37","T38"]

static func intent(card:Dictionary,state:Dictionary) -> Dictionary:
 if card.get("stun",0)>0:return _act("skip","破盾眩晕 · 跳过行动")
 if card.get("delay",0)>0:return _act("skip","暂缓 · 跳过行动")
 var id:String=card.id
 var clock:int=card.get("phase",card.get("age",0))
 var row:Array=D.INTENTS.get(id,[])
 if card.get("shifted",false):row=D.BOSS_PHASES[id][1]
 if id=="T12":row=D.FLOOD_INTENTS[clampi(int(state.p3),1,3)-1]
 if row.is_empty():return _act("wait","等待")
 var step:Array=row[posmod(clock,row.size())]
 var force:int=step[2]
 var flame:int=step[3]
 if id=="T23" and state.tide>=4 and force>0:force=mini(10,force+4)
 if id=="T10" and state.lights>=3:flame=0
 if id=="T11" and (state.legacy=="shade" or state.windbreak or state.get("city_shade",false)):flame=maxi(0,flame-1)
 if force>0:
  force+=int(card.get("attack_bonus",0))+int(state.get("weak_guard",0))*2
 if id!="T27" and id in FLEET and state.intent.any(func(ally):return ally.id=="T27" and ally.get("stun",0)==0):
  if force>0:force+=2
  elif flame>0:flame+=2
 if state.get("city_shade",false) and state.get("weather","")=="storm" and step[0] in ["ignite","inferno"]:
  flame=maxi(0,flame-1)
 if card.get("weak",0)>0:
  force=roundi(force*0.65)
  flame=roundi(flame*0.65)
 var action:=_act(step[0],step[1],force,flame,step[4] if step.size()>4 else 0)
 if force>0:action.label+=" −%d"%force
 if flame>0:action.label+=(" / 城灯" if force>0 else " · 城灯")+" −%d"%flame
 return action

static func _act(id:String,label:String,force:=0,flame:=0,payload:=0) -> Dictionary:
 return {"action":id,"label":label,"force":force,"snuff":flame,"amount":payload}

static func apply(rules,state:Dictionary,card:Dictionary,action:Dictionary,summons:Array) -> void:
 var amount:int=action.amount
 match action.action:
  "mark":state.weak_guard_next=mini(3,int(state.get("weak_guard_next",0))+1)
  "summon":summons.append("T03")
  "split":summons.append("T01")
  "oil":
   for i in range(amount):state.discard.append(D.card("oil"))
  "ignite","inferno":
   var count:=0
   for i in range(state.hand.size()-1,-1,-1):
    if state.hand[i].id!="oil":continue
    state.exhausted.append(state.hand.pop_at(i))
    count+=1
   action.snuff+=count
   if action.action=="inferno":
    card.scorch=int(card.get("scorch",0))+4
    card.vulnerable=int(card.get("vulnerable",0))+2
  "command":
   for ally in state.intent:
    if ally.id in FLEET:
     ally.armor=int(ally.get("armor",0))+6
     ally.command_next=3
  "armor":card.armor=int(card.get("armor",0))+amount
  "hook":
   if not state.hand.is_empty():state.pirate_hold.append(state.hand.pop_at(rules._rand(state,state.hand.size())))
  "chill":state.deck.push_front(D.card("chill"))
  "demoralize","refugee":rules._morale(state,-2)
  "snuff_fish":
   if state.lights<=0 or state.prayer or state.get("ghost_screen",false):return
   if "R49" in state.relics and not state.get("resin_used",false):
    state.resin_used=true
    return
   rules._trim_lamps(state,int(state.lights)-1)
  "smolder":
   card.scorch=int(card.get("scorch",0))+5
   card.vulnerable=int(card.get("vulnerable",0))+2
  "gust":rules._morale(state,-2)
  "squall":
   rules._trim_lamps(state,maxi(0,int(state.lights)-2))
   card.vulnerable=int(card.get("vulnerable",0))+2
  "recede":card.vulnerable=int(card.get("vulnerable",0))+2
  "undertow":
   state.gate_penalty=10
   rules._gate(state,0)


static func neighbors(state:Dictionary,index:int) -> Array:
 return Sea.protected_neighbors(state.intent,index)

static func covered(state:Dictionary,index:int) -> bool:
 if state.intent[index].id not in FLEET:return false
 return neighbors(state,index).any(func(ally):return ally.get("id","")=="T28" and ally.get("stun",0)==0)
