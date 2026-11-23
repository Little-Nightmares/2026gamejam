extends Node
var save_path = "user://journey.json"
var temp_path = "user://journey.tmp"
var backup_path = "user://journey.backup.json"

func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if data.get("schema_version") != 1 or not data.get("facts") is Dictionary:
		return false
	var place: Variant = data.get("location")
	return place is Dictionary and place.get("map") is String and place.get("spawn") is String

func read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var data: Variant = parser.data
	if valid(data):
		return data
	return {}

func load_game() -> bool:
	var data := read_file(save_path)
	if data.is_empty():
		data = read_file(backup_path)
	if data.is_empty():
		return false
	GameState.restore(data)
	return true

func save_game() -> Error:
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(GameState.snapshot()))
	file.close()
	if read_file(temp_path).is_empty():
		return ERR_FILE_CORRUPT
	var path := ProjectSettings.globalize_path(save_path)
	if not read_file(save_path).is_empty():
		var backup_error := DirAccess.copy_absolute(path, ProjectSettings.globalize_path(backup_path))
		if backup_error != OK:
			return backup_error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp_path), path)
