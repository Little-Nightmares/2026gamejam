extends RefCounted

const SPECIES := {
	"river_shrimp":["河虾","catch_river_shrimp",8,18,0],
	"crucian":["小鲫鱼","catch_crucian_carp",19,38,0],
	"silver_carp":["花鲢","catch_silver_carp",34,69,1],
	"grass_carp":["大草鱼","catch_grass_carp",41,88,1],
	"snakehead":["黑鱼","catch_snakehead",34,77,2],
	"mandarin":["桂鱼","catch_mandarin_fish",52,91,3],
	"river_eel":["河鳗","catch_river_eel",33,83,3],
	"gold_carp":["金鳞鲤","catch_gold_carp",66,100,2],
	"reed_sandal":["破草鞋","catch_reed_sandal",18,28,0],
	"bamboo_strip":["旧竹片","catch_bamboo_strip",22,34,0],
}
const IDS := ["river_shrimp","crucian","silver_carp","grass_carp","snakehead","mandarin","river_eel","gold_carp","reed_sandal","bamboo_strip"]
const JUNK := ["reed_sandal","bamboo_strip"]
const RELICS := {"coin":"古铜钱","pendant":"旧鱼灯坠","glass":"青釉鱼纹珠"}
const MISSIONS := ["两尾鲫鱼下酒","桥墩钓 ≥70 cm 桂鱼","一竿带回水底古箱"]

const EGGS := {
	"egg_doubao": ["河里捞出的豆包", "咦？这戴耳罩的圆脸丫头咋从河里冒出来了，张口还问我今晚要不要帮写段渔歌？"],
	"egg_deepseek_whale": ["深思大蓝鲸", "好家伙，一条深蓝大肥鲸！咬钩前还愣神想了半天，莫不是在河底深度思考？"],
	"egg_meme_naiwa": ["抽象 Meme 奶娃", "这奶娃的眼神怎地如此清澈又抽象……别漂远了，快抱上来擦擦脸！"],
	"egg_meme_yellow_dino": ["叉腰黄胖龙", "哪来的一只挺肚皮黄胖兽？压得我这竹竿都快弯成满月了！"],
}

static func entry(id:String) -> Array:
	if not EGGS.has(id):return SPECIES[id]
	return [EGGS[id][0],id,20,45,2 if id in ["egg_deepseek_whale","egg_meme_yellow_dino"] else 0]
