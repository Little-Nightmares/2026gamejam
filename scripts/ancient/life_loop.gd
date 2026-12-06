extends RefCounted

const Fish = preload("res://scripts/ancient/minigames/river_fish_catalog.gd")
const KEY := "life_loop"
const LIMIT := 2147483647
const PRICES := {"river_shrimp":3,"crucian":4,"silver_carp":5,"grass_carp":6,"snakehead":7,"mandarin":9,"river_eel":8,"gold_carp":13}
const BREADS := {"bread_plain":"原味麦饼","bread_crisp":"焦脆麦饼","bread_shrimp":"鲜虾麦饼"}
const PEOPLE := {"axiu":"阿秀","shen":"沈安","anan":"阿囡","zhou":"老周头"}
const TOOLS := {
	"rod":["韧竹长竿",16,2,"缓冲竿线牵扯，收线略快。","mg_11_fishing_kit","bamboo_fishing_rod"],
	"float":["加宽浮标",20,3,"放钩时更容易碰到附近的鱼。","mg_11_fishing_kit","red_white_bobber"],
	"magnet":["沉箱磁坠",24,4,"古箱更容易现身，也更容易捞稳。","mg_11_fishing_kit","river_relic_chest"],
	"spatula":["熟铁好铲",17,3,"好借力，金黄翻面的火候更宽裕。","mg_01_pancake_griddle","iron_spatula"],
	"shade":["防风琉璃灯罩",18,6,"护住后巷提灯，阵风损耗减半。","prop_03_museum_cabinet","restored_fish_lantern"],
}
const ANAN_LINES := {
	"egg_doubao":"阿囡：它会唱渔歌？我给它打拍子！",
	"egg_deepseek_whale":"阿囡：它想了半天，是不是忘了自己要说啥？",
	"egg_meme_naiwa":"阿囡：它一眨眼，我也想跟着吐泡泡！",
	"egg_meme_yellow_dino":"阿囡：它叉着腰呢！我给它做个小腰带。",
}
const ITEM_NOTES := {
	"river_shrimp":"阿秀说，趁鲜撒进饼里最香。",
	"crucian":"老周头爱配一壶温酒慢慢吃。",
	"silver_carp":"茶肆煮鱼汤，几户街坊都闻得见。",
	"grass_carp":"够切一盘，给晚归的人添菜。",
	"snakehead":"从草影里拽出来，竹竿还在颤。",
	"mandarin":"急水里得来的一尾，茶肆格外珍惜。",
	"river_eel":"滑得抓不住，老周头替你包了两道。",
	"gold_carp":"离了水还闪金光，像碎了一把夕阳。",
	"bread_plain":"阿秀用纸包好，给值夜人暖手。",
	"bread_crisp":"焦边香脆，掰开还能听见一声响。",
	"bread_shrimp":"河鲜和麦香凑在同一张饼里。",
	"egg_doubao":"戴着小耳机，像要替渔人唱小调。",
	"egg_deepseek_whale":"话到嘴边还停一停，阿囡等着听呢。",
	"egg_meme_naiwa":"安静吐着泡泡，逗得岸上人笑了。",
	"egg_meme_yellow_dino":"连上岸都叉着腰，神气得很。",
	"coin":"古箱里的一文旧钱，铺主还认得。",
	"pendant":"鱼灯的小吊坠，或许曾照过归路。",
	"glass":"青釉藏着鱼纹，湿时比干时亮。",
	"reed_sandal":"晾在埠头，也许有人会回来认领。",
	"bamboo_strip":"细竹片已泡软，工坊兴许用得上。",
}

static func empty() -> Dictionary:
	return {"coins":0,"goodwill":0,"items":{},"upgrades":{},"gifts_given":{},"recipes_unlocked":{},"bait_uses":0}

static func read(state) -> Dictionary:
	return state.life_loop()

static func owned(state,id:String) -> bool:
	return read(state).upgrades.has(id)

static func shrimp_recipe(state) -> bool:
	return read(state).recipes_unlocked.has("shrimp")

static func snapshot(game) -> Dictionary:
	return read(game.state).duplicate(true)

static func save(game,data:Dictionary) -> bool:
	if not game.state.set_ancient_trace(KEY,data):return false
	game.save_pending=true
	return true

static func _add(data:Dictionary,id:String,large:=false) -> void:
	var stack:Dictionary=data.items.get(id,{"count":0,"large":0})
	if int(stack.count)>=LIMIT:return
	stack.count=int(stack.count)+1
	stack.large=int(stack.large)+int(large)
	data.items[id]=stack

static func _take(data:Dictionary,id:String,large:=false) -> void:
	var stack:Dictionary=data.items[id]
	stack.count=int(stack.count)-1
	if large or int(stack.large)>int(stack.count):stack.large=int(stack.large)-1
	if int(stack.count)>0:data.items[id]=stack
	else:data.items.erase(id)

static func _earn(data:Dictionary,coins:int,goodwill:int) -> void:
	data.coins=mini(LIMIT,int(data.coins)+coins)
	data.goodwill=mini(LIMIT,int(data.goodwill)+goodwill)

static func catch_landed(game,id:String,length:int,relic:String) -> bool:
	if id.is_empty() and relic.is_empty():return false
	if not id.is_empty() and id not in Fish.IDS and not Fish.EGGS.has(id):return false
	if not relic.is_empty() and not Fish.RELICS.has(relic):return false
	var data:=snapshot(game)
	if not id.is_empty():_add(data,id,length>=70 and PRICES.has(id))
	if not relic.is_empty():
		_add(data,relic)
		_earn(data,{"coin":8,"pendant":5,"glass":6}[relic],0)
	return save(game,data)

static func bread_served(game,mask:int,quality:float,matched:bool,combo:int) -> bool:
	var data:=snapshot(game)
	var shrimp:=bool(mask&8)
	_add(data,"bread_shrimp" if shrimp else ("bread_crisp" if quality>=0.23 else "bread_plain"))
	_earn(data,2+int(quality<=0.17)+int(matched)*2+mini(3,combo)+int(shrimp)*3,2 if shrimp else 1)
	return save(game,data)

static func use_gift_bait(game) -> bool:
	var data:=snapshot(game)
	if int(data.bait_uses)<=0:return false
	data.bait_uses=int(data.bait_uses)-1
	return save(game,data)

static func price(id:String,large:bool) -> int:
	return int(PRICES.get(id,0))+(5 if large and PRICES.has(id) else 0)

static func sell(game,id:String,large:bool) -> bool:
	var data:=snapshot(game)
	if not PRICES.has(id) or not data.items.has(id):return false
	var stack:Dictionary=data.items[id]
	var available:=int(stack.large) if large else int(stack.count)-int(stack.large)
	if available<=0:return false
	_take(data,id,large)
	_earn(data,price(id,large),0)
	return save(game,data)

static func buy(game,id:String) -> bool:
	if not TOOLS.has(id):return false
	var data:=snapshot(game)
	var gear:Array=TOOLS[id]
	if data.upgrades.has(id) or int(data.coins)<gear[1] or int(data.goodwill)<gear[2]:return false
	data.coins=int(data.coins)-gear[1]
	data.goodwill=int(data.goodwill)-gear[2]
	data.upgrades[id]=true
	return save(game,data)

static func options(state,person:String) -> Array[String]:
	var data:=read(state)
	var result:Array[String]=[]
	for id in data.items:
		var bread:=BREADS.has(id)
		var allowed:=false
		match person:
			"axiu":allowed=not data.recipes_unlocked.has("shrimp") and id in ["river_shrimp","crucian"]
			"shen":allowed=bread
			"anan":allowed=bread or (Fish.EGGS.has(id) and not data.gifts_given.has("anan:"+id))
			"zhou":allowed=bread or PRICES.has(id)
		if allowed:result.append(id)
	result.sort()
	return result

static func give(game,person:String,id:String) -> String:
	if not options(game.state,person).has(id):return ""
	var data:=snapshot(game)
	if person!="anan" or not Fish.EGGS.has(id):_take(data,id)
	var key:=person+":"+id
	data.gifts_given[key]=mini(LIMIT,int(data.gifts_given.get(key,0))+1)
	var reply:=""
	match person:
		"axiu":
			data.recipes_unlocked["shrimp"]=true
			reply="阿秀：这一口河鲜我记下了。跟我学鲜虾麦饼，虾仁留到翻面前撒。"
		"shen":
			reply="沈安：上回的饼我分给了下一班。今夜就算风再大，咱们也彼此照应。" if data.gifts_given[key]>1 else "沈安：城门风凉，这饼还暖着。值夜时，能有人想着就好。"
		"anan":
			reply=ANAN_LINES.get(id,"阿囡：掰一半给我，另一半留着你路上吃！")
		"zhou":
			data.bait_uses=mini(LIMIT,int(data.bait_uses)+3)
			reply="老周头：替我送这一口鲜，省了我的腿。拿上三份秘制奇饵，回埠头试试。"
	_earn(data,0,3 if person=="shen" else 2)
	return reply if save(game,data) else ""

static func item_name(id:String) -> String:
	if Fish.SPECIES.has(id):return Fish.SPECIES[id][0]
	if Fish.EGGS.has(id):return Fish.EGGS[id][0]
	return BREADS.get(id,Fish.RELICS.get(id,id))

static func art(id:String) -> Array:
	if Fish.SPECIES.has(id):return ["mg_11_fishing_kit",Fish.SPECIES[id][1]]
	if Fish.EGGS.has(id):return ["mg_11_fishing_kit",id]
	if id=="bread_shrimp":return ["life_loop_b1","topping_shrimp_bowl"]
	if BREADS.has(id):return ["mg_01_pancake_griddle","pancake_scorched" if id=="bread_crisp" else "pancake_golden"]
	return ["mg_11_fishing_kit","river_relic_chest"]

static func description(id:String) -> String:
	return ITEM_NOTES.get(id,"河底捎上岸的小物件。")
