extends RefCounted
const ARRIVAL_WATCH_HOOK:="陈顺：外海倭帆探子已摸到礁口，趁天未全黑多照应城里街坊——今夜五更水门，人人都是帮手。"
const OPENING_LANDMARKS:={
 "road":[["ferry","城外渡口"]],
 "ancient":[["gate","永昌古水门"],["market","阿秀麦饼摊"]],
 "workshop":[["home","陈家鱼灯院"]],
}
const GOALS=[
 "前往城外渡口，乘早船入城","找陈顺问去外乡的船","向阿秀取给陈伯的饭","进陈家院落送饭",
 "帮阿囡扶稳竹骨","等船间隙，看看船绳和值房","回陈家院落吃晚饭","去巷口找阿秀",
 "举灯带人去高处","赶到水门高岸","在望台打白灯暗语","到高埠听号子拉索",
 "等两盏居民灯过白线，亲手落闸","回陈家院落","和阿囡再扎一次竹骨","到水门石壁凿刻今夜水线",
 "沿河岸继续走","古代篇已完成"
]
const ACTION_STEPS={"road.ferry":0,"arrival":1,"market":2,"home":3,"bamboo":4,"dinner":6,"escape.choice":7,"gate.arrival":9,"white":10,"rescue":11,"report":12,"morning":13,"promise":14,"waterline":15}
const WATCH_FORESHADOW={
 "market":["阿秀：今日摊好的饼我留两张。今晚守水门的人，吃口热的才站得住。"],
 "bamboo.after":["陈伯：这副竹骨扎得稳，入夜摆到水门边，风急也能照着归船。"],
 "daily.guard":["沈安：石上的旧水线还在。今夜若潮头高，认得它就知道该往哪儿守。"],
 "gate.arrival":["沈安：潮已逼近三号线。外河有倭舟探路，先护百姓归门。"],
}
static func available(action:String,state) -> bool:
 if action in ["alley.notch","alley.vendor","alley.lamp"]:return state.map_id=="alley"
 if action in ["door","road.neighbours","road.stele"]:return true
 if action in ["daily.rope","daily.guard"]:return state.step==5 and not state.facts.get(action.get_slice(".",1),false)
 return ACTION_STEPS.get(action,-1)==state.step

static func alley_line(action:String,crisis:bool,already:bool) -> String:
 match action:
  "alley.notch":return "最深那道是旧年涨水刻的。雨还在下，别踩巷心那块松石。" if crisis else "墙缝里刻着几道旧水痕。街坊把竹匾抬高了一层，怕今夜又涨水。"
  "alley.vendor":
   if already:return "摊主：箱子贴墙放稳了，路留给后头的人。"
   return "摊主：帮我把这箱顶到墙边。担子先搁着，让孩子过去。" if crisis else "摊主：来，搭把手把货箱靠墙。天色不好，得把巷心腾出来。"
  _:return "檐下的灯还亮着，照得见靠墙的踏石。" if already else ("点亮檐角小灯。风到这里弱些，可以让孩子缓一口气。" if crisis else "檐角挡风，把灯点上，晚回的人能看见台阶。")
static func focus(text:String) -> bool:
 return text in ["home","dinner","gate.closed","morning","promise"]

const AFTERMATH_VOICES:=[
 ["阿秀麦饼摊","阿秀：灶棚烧塌了一角。来领饼吧，大伙先吃口热的。","阿秀：火还旺着。昨夜轮守的，今早都来吃一口热饼！"],
 ["南街竹灯铺","陈伯：铺子烧黑了半面墙，竹骨还能重扎。人回来了就好。","陈伯：沿水门挂一长排鱼灯。昨夜领船靠岸，今早照大伙回家。"],
 ["西埠船行","老周头：西埠船行烧塌了半间棚，幸亏守门的人赶来接应。","老周头：船一只不少地靠了岸，等晾干绳索，咱们就开船。"],
 ["水门值房","沈安：值房只剩半壁。焦痕先留着，修好屋子也别忘记这夜。","沈安：夜里一盏城灯也没断。朝这条街看看，都是大家守下的。"],
]

static func aftermath_lines(history:Dictionary) -> Array[String]:
 var lines:Array[String]=[]
 if history.is_empty():return lines
 var burnt:Array=history.burnt_districts
 for row in AFTERMATH_VOICES:
  if row[0] in burnt:lines.append(row[1])
  elif burnt.is_empty() and history.result=="won":lines.append(row[2])
 return lines

static func watch_salute(honors:Dictionary) -> Array[String]:
 if honors.is_empty():return []
 return [
  "沈安：%s守过八星军令之夜。诸位，到水线前来，记一记这个名字。"%honors.commander_name,
  "陈伯：街上的鱼灯都点上。阿秀、老周，来替昨夜守门的人扶稳这盏灯。",
  "街坊：敬守门人。敬所有撑船、举灯、把邻人接回来的手。",
 ]

static func objective(state) -> String:
 if state.step==5:
  if state.facts.get("rope",false):return "等船间隙：已系船绳，再去东侧值房看看"
  if state.facts.get("guard",false):return "等船间隙：已看值房，再去埠头看看船绳"
 return GOALS[16 if state.step==17 else state.step]

static func waiting_destination(state) -> String:
 if state.step==6:
  return {"ancient":"home","workshop":"dinner"}.get(state.map_id,"")
 if state.step!=5:return ""
 var rope:bool=state.facts.get("rope",false)
 var guard:bool=state.facts.get("guard",false)
 if rope==guard:return ""
 if state.map_id=="workshop":return "exit"
 if state.map_id!="ancient":return ""
 return "guard" if rope else "rope"
