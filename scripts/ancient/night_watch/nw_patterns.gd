extends RefCounted

# The first two columns retain legacy slot IDs so card and saved trait references still work.
const COLUMNS := [[0,1,2,9],[4,5,6,10],[3,7,8,11]]
const EMPTY := [false,false,false,false,false,false,false,false,false,false,false,false]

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
 var squares:Array[Vector2i]=[]
 for column in range(3 if columns>=4 else 2):
  var count:=0
  for cell in COLUMNS[column]:
   if grid.size()>cell and grid[cell]:
    count+=1
    if lane(cell) not in lanes:lanes.append(lane(cell))
  lit+=count
  if count==COLUMNS[column].size():rows.append(column)
 var sides:=3 if columns>=4 else 2
 for row in COLUMNS[0].size():
  if lane_lights(grid,columns,row)>=2:pairs.append(row)
 for side_index in range(sides-1):
  for row in range(COLUMNS[0].size()-1):
   if is_lit(grid,COLUMNS[side_index][row]) and is_lit(grid,COLUMNS[side_index+1][row]) and is_lit(grid,COLUMNS[side_index][row+1]) and is_lit(grid,COLUMNS[side_index+1][row+1]):
    squares.append(Vector2i(side_index,row))
 return {"rows":rows,"pairs":pairs,"full":pairs.size()==COLUMNS[0].size(),"lit":lit,"lanes":lanes,"squares":squares}

static func is_lit(grid:Array,cell:int) -> bool:
 return cell>=0 and cell<grid.size() and bool(grid[cell])

static func lane_lights(grid:Array,columns:int,row:int) -> int:
 if row<0 or row>=COLUMNS[0].size():return 0
 var count:=0
 for column in range(3 if columns>=4 else 2):
  count+=int(is_lit(grid,COLUMNS[column][row]))
 return count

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
 if not info.squares.is_empty():lines.append("聚光震敌")
 if info.full:lines.append("百鱼游江")
 return " · ".join(lines)
