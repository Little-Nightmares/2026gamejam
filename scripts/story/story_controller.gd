extends Node
var dialogues: Dictionary = {}
func _ready() -> void:
	dialogues = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogues.json"))
func resolve(action: String) -> Dictionary:
	return dialogues.get(action, {"speaker": "古代效果预览", "text": "这里仅供观察现有美术与光影；按 0 返回新旅程。"}).duplicate()
func objective(_map_id: String) -> String:
	return "古代目标效果预览 · 0 返回白盒 · L 提灯 · F 雾气 · F7 光照诊断"
