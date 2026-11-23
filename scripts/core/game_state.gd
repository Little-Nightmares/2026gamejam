extends Node
signal changed
var facts: Dictionary = {}
var location: Dictionary = {"map": "ancient", "spawn": "entry"}

func has_fact(id: String) -> bool:
	return facts.get(id, false) == true

func record(id: String) -> void:
	if not has_fact(id):
		facts[id] = true
		changed.emit()

func reset() -> void:
	facts.clear()
	location = {"map": "ancient", "spawn": "entry"}
	changed.emit()

func snapshot() -> Dictionary:
	return {"schema_version": 1, "facts": facts.duplicate(true), "location": location.duplicate(true)}

func restore(data: Dictionary) -> void:
	facts = data["facts"].duplicate(true)
	location = data["location"].duplicate(true)
	changed.emit()
