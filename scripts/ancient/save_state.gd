extends RefCounted
const Catalog=preload("res://scripts/ancient/catalog.gd")
const PlayerTraceData=preload("res://scripts/ancient/minigames/player_trace_data.gd")
const LifeLoop=preload("res://scripts/ancient/life_loop.gd")
const WATCH_SITES := {
 "daily.rope":"boatyard","fish":"boatyard","market":"axiu","bread":"axiu",
 "home":"workshop","bamboo":"workshop","promise":"workshop","workshop.rubbing":"workshop","ancient.shop":"shop",
 "daily.guard":"guard","guard.rubbing":"guard","white":"guard","report":"guard",
 "teahouse":"teahouse",
}
var path="user://ancient_chapter.json"
var map_id="road"
var x=180.0
var step=0
var floor_id:=1
var facts:Dictionary={}
var choices:Dictionary={}
var results:Dictionary={}
var traces:Dictionary={}

func trace(era:String,key:String,fallback:Variant=null) -> Variant:
 return traces.get(era,{}).get(key,fallback)

func ancient_trace(key:String,fallback:Variant=null) -> Variant:
 return trace("ancient",key,fallback)

func visit_night_watch_site(action:String) -> bool:
 var id:String=WATCH_SITES.get(action,"")
 if id.is_empty() or facts.has("night_watch.site."+id):return false
 facts["night_watch.site."+id]=true
 return true

func night_watch_world_effects() -> Dictionary:
 return ancient_trace("night_watch",{}).get("world_effects",{}).duplicate(true)

func life_loop() -> Dictionary:
 return ancient_trace(LifeLoop.KEY,LifeLoop.empty())

func set_ancient_trace(key:String,value:Variant) -> bool:
 return set_trace("ancient",key,value)

func set_trace(era:String,key:String,value:Variant) -> bool:
 var updated:=traces.duplicate(true)
 var section:Variant=updated.get(era,{})
 if not section is Dictionary:return false
 section[key]=value
 updated[era]=section
 if not PlayerTraceData.valid(updated):return false
 traces=updated.duplicate(true)
 return true
func read_save(file:String) -> Dictionary:
 if not FileAccess.file_exists(file):return {}
 var data=JSON.parse_string(FileAccess.get_file_as_string(file))
 if not data is Dictionary or (data.get("version")!=1 and data.get("version")!=2):return {}
 if not Catalog.MAPS.has(data.get("map","")):return {}
 for field in ["x","step"]:
  var value=data.get(field)
  if not (value is int or value is float) or not is_finite(float(value)):return {}
 if data.step<0 or data.step>17:return {}
 var floor_value=data.get("floor",1)
 if not (floor_value is float or floor_value is int):return {}
 if not is_finite(float(floor_value)) or floor_value!=floor(floor_value):return {}
 if floor_value<1 or floor_value>Catalog.MAPS[data.map].get("floors",1):return {}
 for field in ["facts","choices","results"]:
  if not data.get(field) is Dictionary:return {}
 for value in data.facts.values():
  if not value is bool:return {}
 if data.results.has("boats"):
  if not data.results.boats is Array or data.results.boats.size()!=2:return {}
  for value in data.results.boats:
   if not (value is float or value is int) or not is_finite(float(value)) or value<80 or value>280:return {}
 if data.results.has("follower_x"):
  var value=data.results.follower_x
  if not (value is float or value is int) or not is_finite(float(value)):return {}
 var clips=data.results.get("modern.recorded",[])
 if not clips is Array or clips.size()>4:return {}
 for clip in clips:
  if clip is int or clip is float:
   if not numeric_in(clip,0,3,true):return {}
   continue
  if not clip is Dictionary or not numeric_in(clip.get("source"),0,3,true) or not numeric_in(clip.get("offset"),0,7):return {}
 for index in range(1,4):
  if not numeric_in(data.results.get("future.dim%d"%index,1.0),0.25,1.5):return {}
 var stickers=data.results.get("future.stickers",[])
 if not stickers is Array or stickers.size()>6:return {}
 for index in stickers:
  if not numeric_in(index,0,5,true):return {}
 if not numeric_in(data.results.get("modern.paper_angle",8),0,45):return {}
 if not PlayerTraceData.valid(data.get("traces",{})):return {}
 return data

func numeric_in(value,low:float,high:float,whole:=false) -> bool:
 if not (value is int or value is float):return false
 var number:=float(value)
 return is_finite(number) and number>=low and number<=high and (not whole or floor(number)==number)
func load_save(_max_step:int=17,_maps:Dictionary={}) -> bool:
 var data=read_save(path)
 if data.is_empty():data=read_save(path+".bak")
 if data.is_empty():return false
 map_id=data.map;x=clampf(float(data.x),40,float(Catalog.MAPS[map_id].width)-40);step=int(data.step)
 floor_id=int(data.get("floor",1))
 facts=data.facts;choices=data.choices;results=data.results;traces=data.get("traces",{})
 _normalize_legacy_aliases()
 return true

func _normalize_legacy_aliases() -> void:
 var ancient:Variant=traces.get("ancient")
 if not ancient is Dictionary:return
 var carving:Variant=ancient.get("waterline_carving")
 if carving is Dictionary and carving.get("inscription")=="丙寅水记":
  carving["inscription"]="己未水记"
 var nw:Variant=ancient.get("night_watch")
 if nw is Dictionary:
  _dedup_inscriptions(nw.get("inscriptions"))
  var effects:Variant=nw.get("world_effects")
  if effects is Dictionary:
   _dedup_inscriptions(effects.get("inscriptions"))
   if effects.get("commander_name","")=="戚家军总旗":
    effects["commander_name"]="水门旗手"

static func _dedup_inscriptions(entries:Variant) -> void:
 if not entries is Array:return
 var seen:Array=[]
 for item in entries:
  var mapped:String="嘉靖三十八年守夜记" if str(item)=="嘉靖三十七年水门记" else str(item)
  if mapped not in seen:seen.append(mapped)
 entries.clear()
 entries.append_array(seen)
func save() -> Error:
 if not PlayerTraceData.valid(traces):return ERR_INVALID_DATA
 var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
 if file==null:return FileAccess.get_open_error()
 file.store_string(JSON.stringify({"version":2,"map":map_id,"x":x,"step":step,"floor":floor_id,"facts":facts,"choices":choices,"results":results,"traces":traces}));file.close()
 if read_save(path+".tmp").is_empty():return ERR_FILE_CORRUPT
 if not read_save(path).is_empty():
  var backup:=ProjectSettings.globalize_path(path+".bak")
  var error:=DirAccess.copy_absolute(ProjectSettings.globalize_path(path),backup+".tmp")
  if error!=OK:return error
  error=DirAccess.rename_absolute(backup+".tmp",backup)
  if error!=OK:return error
 return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))
