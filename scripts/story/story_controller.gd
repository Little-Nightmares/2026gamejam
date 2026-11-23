extends Node
var dialogues: Dictionary = {}

func _ready() -> void:
	dialogues = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogues.json"))

func resolve(action: String) -> Dictionary:
	if action == "ancient.family" and GameState.has_fact("ancient.complete"):
		action = "ancient.memory"
	if dialogues.has(action):
		return dialogues[action].duplicate()
	match action:
		"ancient.gate":
			if GameState.has_fact("ancient.complete"):
				return {"speaker": "水门守军", "text": "大家已经平安撤离。河岸又安静下来了。"}
			if not GameState.has_fact("ancient.family_ready"):
				return {"speaker": "水门守军", "text": "院落里还有家人，请先确认他们已经准备好。"}
			return {"speaker": "水门守军", "text": "前面的人停下脚步，接应最后一位居民。\n所有人通过后，水门缓缓关闭。远处的号角渐渐平息。", "fact": "ancient.complete"}
		"modern.practice":
			if GameState.has_fact("modern.complete"):
				return {"speaker": "排演队员", "text": "大家还在练，随时可以留下来看一会儿。"}
			if not GameState.has_fact("modern.started"):
				return {"speaker": "排演队员", "text": "先和组织者聊聊，我们正在讨论排演的问题。"}
			if not GameState.has_fact("knowledge.cooperation"):
				return {"speaker": "排演队员", "text": "旧院落中也许能找到如何相互配合的线索。"}
			return {"activity": "cooperation"}
		"future.sit":
			return {"speaker": "河岸长椅", "text": "你在河边坐下。水声与远处的谈笑声交织在一起。\n想继续走时，随时可以起身。"}
		"future.view":
			return {"ending": true}
	return {"speaker": "提示", "text": "这段内容还在制作中。"}

func objective(map_id: String) -> String:
	match map_id:
		"ancient", "workshop":
			if GameState.has_fact("ancient.complete"):
				return "前往现代院落，或与长辈聊聊留下的记忆"
			if GameState.has_fact("ancient.family_ready"):
				return "前往水门，协调居民撤离"
			return "与工匠家人交谈，了解撤离准备"
		"modern":
			if GameState.has_fact("modern.complete"):
				return "沿街前往未来河岸"
			if not GameState.has_fact("modern.started"):
				return "与排演组织者交谈"
			if not GameState.has_fact("knowledge.cooperation"):
				return "回望古代，与长辈交谈，理解协作"
			return "回到现代，参与协作排演"
	return ""
