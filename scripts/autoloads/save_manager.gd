extends Node
## SaveManager Autoload (Stub)
## Handles save/load functionality - to be fully implemented later

const SAVE_PATH := "user://saves/"
const SAVE_EXTENSION := ".sav"

signal save_completed(slot: int)
signal load_completed(slot: int)
signal save_failed(reason: String)
signal load_failed(reason: String)

var current_slot: int = 0


func _ready() -> void:
	# Ensure save directory exists
	DirAccess.make_dir_recursive_absolute(SAVE_PATH.replace("user://", OS.get_user_data_dir() + "/"))


func save_game(slot: int = 0) -> bool:
	# Stub - to be implemented
	push_warning("[SaveManager] save_game() is a stub")
	current_slot = slot
	save_completed.emit(slot)
	return true


func load_game(slot: int = 0) -> bool:
	# Stub - to be implemented
	push_warning("[SaveManager] load_game() is a stub")
	current_slot = slot
	load_completed.emit(slot)
	return true


func has_save(slot: int = 0) -> bool:
	var path := SAVE_PATH + "save_" + str(slot) + SAVE_EXTENSION
	return FileAccess.file_exists(path)


func delete_save(slot: int = 0) -> bool:
	# Stub - to be implemented
	push_warning("[SaveManager] delete_save() is a stub")
	return true


func get_save_info(slot: int = 0) -> Dictionary:
	# Stub - returns empty save info
	return {
		"exists": has_save(slot),
		"timestamp": 0,
		"playtime": 0,
		"day": 1,
		"money": 0
	}
