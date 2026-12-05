extends RefCounted

# The first two columns retain legacy slot IDs so card and saved trait references still work.
const COLUMNS := [[0,1,2],[4,5,6],[3,7,8]]
const EMPTY := [false,false,false,false,false,false,false,false,false]

static func slots(columns:int) -> Array[int]:
 var result:Array[int]=[]
 for column in range(3 if columns>=4 else 2):result.append_array(COLUMNS[column])
 return result

static func lane(cell:int) -> int:
 for column in COLUMNS:
  if cell in column:return column.find(cell)
 return -1

static func side(cell:int) -> int:
 for i in COLUMNS.size():
  if cell in COLUMNS[i]:return i
 return -1

static func opposite(cell:int) -> int:
 return COLUMNS[1-side(cell)][lane(cell)] if side(cell) in [0,1] else -1

static func scan(grid:Array,columns:int) -> Dictionary:
 var lit:=0
 var rows:Array[int]=[]
 var pairs:Array[int]=[]
 var lanes:Array[int]=[]
 for column in range(3 if columns>=4 else 2):
  var count:=0
  for cell in COLUMNS[column]:
   if grid.size()>cell and grid[cell]:
    count+=1
    if lane(cell) not in lanes:lanes.append(lane(cell))
  lit+=count
  if count==3:rows.append(column)
 for row in 3:
  if grid[COLUMNS[0][row]] and grid[COLUMNS[1][row]]:pairs.append(row)
 return {"rows":rows,"pairs":pairs,"full":pairs.size()==3,"lit":lit,"lanes":lanes}

static func place(grid:Array,columns:int,amount:int,first:=-1) -> int:
 var order:=slots(columns)
 if first in order:
  order.erase(first)
  order.push_front(first)
 var lit:=0
 while grid.size()<EMPTY.size():grid.append(false)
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
 if not info.rows.is_empty():lines.append("纵列灯桥")
 if not info.pairs.is_empty():lines.append("航道通明")
 if info.full:lines.append("百鱼游江")
 return " · ".join(lines)
