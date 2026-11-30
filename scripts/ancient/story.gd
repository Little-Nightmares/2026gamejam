extends RefCounted
const GOALS=[
 "前往城外渡口，乘早船入城","找陈顺问去外乡的船","向阿秀取给陈伯的饭","进陈家院落送饭",
 "帮阿囡扶稳竹骨","等船间隙，看看船绳和值房","回陈家院落吃晚饭","去巷口找阿秀",
 "举灯带人去高处","赶到水门高岸","把白灯交到望台守军手里","到高埠拉索接人",
 "看两盏居民灯过白线，再向沈安报平安","回陈家院落","和阿囡再扎一次竹骨","到水门石壁找沈安",
 "沿河岸继续走","古代篇已完成"
]
const ACTION_STEPS={"road.ferry":0,"arrival":1,"market":2,"home":3,"bamboo":4,"dinner":6,"escape.choice":7,"gate.arrival":9,"white":10,"rescue":11,"report":12,"morning":13,"promise":14,"waterline":15}
static func available(action:String,state) -> bool:
 if action in ["door","road.neighbours","road.stele"]:return true
 if action in ["daily.rope","daily.guard"]:return state.step==5
 return ACTION_STEPS.get(action,-1)==state.step
static func focus(text:String) -> bool:
 return text in ["home","dinner","gate.closed","morning","promise"]
