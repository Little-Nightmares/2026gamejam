extends RefCounted

const LanternPattern=preload("res://scripts/ancient/night_watch/nw_patterns.gd")

const COLS:=5
const GATE_COL:=COLS-1
const ROWS:=4
const LANES:=["北","中北","中南","南"]
const NONE:=Vector2i(-1,-1)
const RIGHT:=Vector2i(1,0)
const CARD_RANGES:={"salvo":"cross","gate_cannon":"cross","formation":"cross",
 "release":"lane","reverse":"lane","rope":"lane","rapid":"lane",
 "iron_hawser":"push","burn_lamps":"all"}
const SHORE_RAM:=["T01","T03","T13","T17","T18","T26","T27","T28","T31","T32","T35","T36","T37","T39","T42","T43","T44"]
const ENTRY:=[Vector2i(0,1),Vector2i(0,0),Vector2i(0,2),Vector2i(0,3)]

static func inside(cell:Vector2i) -> bool:
 return cell.x>=0 and cell.x<COLS and cell.y>=0 and cell.y<ROWS

static func occupied(foe:Dictionary,origin:=NONE) -> Array[Vector2i]:
 var tile:Vector2i=foe.get("sea_cell",NONE) if origin==NONE else origin
 var result:Array[Vector2i]=[]
 if not inside(tile):return result
 result.append(tile)
 if foe.id=="T35":result.append(tile+RIGHT)
 return result

static func front(foe:Dictionary) -> int:
 return foe.get("sea_cell",NONE).x+int(foe.id=="T35")

static func at(board:Array,cell:Vector2i) -> int:
 if not inside(cell):return -1
 return board.find_custom(func(foe):return cell in occupied(foe))

static func fits(board:Array,foe:Dictionary,origin:Vector2i,omit:Dictionary={}) -> bool:
 if not inside(origin):return false
 for tile in occupied(foe,origin):
  if not inside(tile):return false
  var index:=at(board,tile)
  if index>=0 and board[index]!=foe and board[index]!=omit:return false
 return true

static func entry(board:Array,id:="T01") -> Vector2i:
 for cell in ENTRY:
  if fits(board,{"id":id},cell):return cell
 return NONE

static func direction(origin:Vector2i,goal:Vector2i) -> Vector2i:
 var d:=goal-origin
 return Vector2i(signi(d.x),signi(d.y))

static func aim_cells(center:Vector2i,pattern:String,other:=NONE) -> Array[Vector2i]:
 var area:Array[Vector2i]=[]
 if not inside(center):return area
 match pattern:
  "tactic_pair":
   area.append(center)
   if inside(other):area.append(other)
  "tactic_blast":return cells(center,"blast")
  "tactic_lane":return cells(center,"lane")
  "column":
   for row in range(ROWS):area.append(Vector2i(center.x,row))
  "fan":
   for row in range(ROWS):
    var cell:=Vector2i(center.x-1,row)
    if inside(cell):area.append(cell)
  "pierce","shift","push","swap","current","diagonal":
   area.append(center)
   var step:=direction(center,other) if inside(other) else Vector2i.ZERO
   match pattern:
    "pierce":step=RIGHT
    "push":step=-RIGHT
    "shift":step=Vector2i(0,step.y if step.y!=0 else (-1 if center.y>0 else 1))
    "diagonal":step=Vector2i(1 if center.x<3 else -1,1 if center.y<1 else -1) if step.x==0 or step.y==0 else step
   if pattern=="swap" and inside(other):area.append(other)
   elif step!=Vector2i.ZERO:
    for i in range(1,3 if pattern in ["diagonal","push"] else 2):
     if inside(center+step*i):area.append(center+step*i)
  "lane_unit":return cells(center,"lane")
  _:return cells(center,pattern)
 return area

static func cells(center:Vector2i,pattern:String) -> Array[Vector2i]:
 var points:Array[Vector2i]=[]
 if not inside(center):return points
 for x in range(COLS):
  for y in range(ROWS):
   var point:=Vector2i(x,y)
   var d:=point-center
   if (pattern=="blast" and absi(d.x)<=1 and absi(d.y)<=1) or (pattern=="cross" and d.length_squared()<=1) or (pattern=="lane" and d.y==0) or (pattern=="column" and d.x==0) or (pattern=="all") or d==Vector2i.ZERO:
    points.append(point)
 points.erase(center)
 points.push_front(center)
 return points

static func protected_neighbors(board:Array,index:int,pattern:="cross") -> Array:
 if index<0 or index>=board.size():return []
 var focal:Dictionary=board[index]
 var area:Array[Vector2i]=[]
 for tile in occupied(focal):area.append_array(cells(tile,pattern))
 return board.filter(func(other):return other!=focal and occupied(other).any(func(tile):return tile in area))

static func terrain(seed_value:int,biome:="clear") -> Dictionary:
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value
 var land:Dictionary={}
 var options:Array[Vector2i]=[]
 for row in ROWS:
  for col in range(1,GATE_COL):options.append(Vector2i(col,row))
 var count:=5 if biome=="reef" else (4 if biome=="storm" else 3)
 var reefs:=3 if biome=="reef" else (2 if biome=="moon" else 1)
 for i in range(count):
  var cell:Vector2i=options.pop_at(rng.randi_range(0,options.size()-1))
  land[cell]={"kind":"reef"} if i<reefs else {"kind":"current","dir":RIGHT if i%2==0 else Vector2i(0,-1 if cell.y==ROWS-1 else 1)}
 return land

# The two rows of the city lantern array feed opposite channels. Paired lamps
# also light the middle channel at the same distance, up to the harbor mouth.
static func lit_cells(state:Dictionary) -> Array[Vector2i]:
 var points:Array[Vector2i]=[]
 var shape:=LanternPattern.scan(state.grid,4 if state.get("relics",[]).has("R26") else 3)
 for lane in shape.lanes:
  for col in COLS:points.append(Vector2i(col,lane))
 for tile in state.get("devices",{}):
  if state.devices[tile].id=="lay_raft" and tile not in points:points.append(tile)
 return points

static func adjacent(a:Dictionary,b:Dictionary) -> bool:
 for first in occupied(a):
  for second in occupied(b):
   if absi(first.x-second.x)+absi(first.y-second.y)==1:return true
 return false

static func fogged(state:Dictionary,cell:Vector2i) -> bool:
 return state.fog.has(cell) and not state.get("fog_ignore",false) and cell not in lit_cells(state)

static func ordered(board:Array) -> Array:
 var line:=board.duplicate()
 line.sort_custom(func(a,b):return front(a)>front(b))
 return line

static func sail_steps(foe:Dictionary,round_no:int) -> int:
 if foe.get("stun",0)>0 or foe.get("delay",0)>0:return 0
 var id:String=foe.id
 if id=="T33" or (id=="T34" and front(foe)>=1):return 0
 if id=="T40" and round_no%2==0:return 0
 return 2 if id=="T38" or foe.get("march",false) else 1

static func sail_target(board:Array,devices:Dictionary,foe:Dictionary,round_no:int) -> Vector2i:
 var start:Vector2i=foe.sea_cell
 var next:=start+RIGHT
 if foe.id=="T31":
  var motion:=1 if posmod(round_no-1,4)<2 else -1
  if not inside(next+Vector2i(0,motion)):motion=-motion
  var diagonal:=next+Vector2i(0,motion)
  if fits(board,foe,diagonal):return diagonal
 if foe.id=="T32" and devices.get(next,{}).get("id","") in ["lay_stake","lay_net"]:
  if fits(board,foe,next+RIGHT) and devices.get(next+RIGHT,{}).get("id","")!="lay_stake":return next+RIGHT
 return next

static func advance_plan(board:Array,devices:Dictionary={},round_no:=1) -> Dictionary:
 var projected:=board.duplicate(true)
 var moves:Dictionary={}
 for foe in ordered(projected):
  var start:Vector2i=foe.get("sea_cell",NONE)
  if not inside(start):continue
  for step in range(sail_steps(foe,round_no)):
   var next:=sail_target(projected,devices,foe,round_no)
   if not fits(projected,foe,next):break
   if foe.id not in ["T09","T20","T35","T40"] and occupied(foe,next).any(func(tile):return devices.get(tile,{}).get("id","")=="lay_stake"):break
   foe.sea_cell=next
  if foe.sea_cell!=start:moves[start]=foe.sea_cell
 return moves

static func range_text(card:Dictionary) -> String:
 match CARD_RANGES.get(card.id,""):
  "cross":return "十字溅射"
  "lane":return "整行击退"
  "push":return "击退 1 格"
  "all":return "全体"
 return ""
