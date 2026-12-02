extends RefCounted
class_name SaveManager

const SAVE_PATH := "user://football_dynasty_save.json"

static func save_game(state: Dictionary) -> bool:
	var file := FileAccess.open(SAVE_PATH,FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(state,"\t"))
	file.close()
	return true

static func load_game() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var file := FileAccess.open(SAVE_PATH,FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed if parsed is Dictionary else {}
