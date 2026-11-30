extends RefCounted

const EMPTY := [false,false,false,false,false,false,false,false]

static func slots(columns:int) -> Array[int]:
 var result:Array[int]=[]
 for row in range(2):
  for col in range(columns):result.append(row*4+col)
 return result

static func scan(grid:Array,columns:int) -> Dictionary:
 var lit:=0
 var rows:Array[int]=[]
 var pairs:Array[int]=[]
 for row in range(2):
  var count:=0
  for col in range(columns):
   if grid[row*4+col]:count+=1
  lit+=count
  if count>=3:rows.append(row)
 for col in range(columns):
  if grid[col] and grid[col+4]:pairs.append(col)
 return {"rows":rows,"pairs":pairs,"full":lit>=6,"lit":lit}

static func place(grid:Array,columns:int,amount:int,first:=-1) -> int:
 var order:=slots(columns)
 if first in order:
  order.erase(first)
  order.push_front(first)
 var lit:=0
 for cell in order:
  if lit>=amount:break
  if grid[cell]:continue
  grid[cell]=true
  lit+=1
 return lit

static func move_lamp(grid:Array,columns:int,source:int,dest:int) -> bool:
 var available:=slots(columns)
 if not source in available or not dest in available or not grid[source] or grid[dest]:return false
 grid[source]=false
 grid[dest]=true
 return true

static func caption(info:Dictionary) -> String:
 var lines:PackedStringArray=[]
 if not info.rows.is_empty():lines.append("长明")
 if not info.pairs.is_empty():lines.append("对灯")
 if info.full:lines.append("满城灯 ×2")
 return " · ".join(lines)
