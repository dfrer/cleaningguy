extends Node
class_name SaveManager
## Handles saving and loading game state

signal save_completed(slot: int)
signal load_completed(slot: int)
signal save_failed(reason: String)
signal load_failed(reason: String)

const SAVE_DIR: String = "user://saves/"
const SAVE_EXTENSION: String = ".sav"
const MAX_SAVE_SLOTS: int = 3

## Current save slot
var current_slot: int = 0


func _ready() -> void:
	_ensure_save_directory()


## Ensure save directory exists
func _ensure_save_directory() -> void:
	var dir: DirAccess = DirAccess.open("user://")
	if dir and not dir.dir_exists("saves"):
		dir.make_dir("saves")


## Get save file path for slot
func _get_save_path(slot: int) -> String:
	return SAVE_DIR + "save_" + str(slot) + SAVE_EXTENSION


## Save the game
func save_game(slot: int = -1) -> bool:
	if slot < 0:
		slot = current_slot
	
	var save_data: Dictionary = _collect_save_data()
	save_data["save_time"] = Time.get_datetime_string_from_system()
	save_data["version"] = "1.0"
	
	var path: String = _get_save_path(slot)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	
	if not file:
		save_failed.emit("Could not open save file")
		return false
	
	file.store_string(JSON.stringify(save_data, "\t"))
	file.close()
	
	current_slot = slot
	save_completed.emit(slot)
	return true


## Load the game
func load_game(slot: int) -> bool:
	var path: String = _get_save_path(slot)
	
	if not FileAccess.file_exists(path):
		load_failed.emit("Save file not found")
		return false
	
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if not file:
		load_failed.emit("Could not open save file")
		return false
	
	var content: String = file.get_as_text()
	file.close()
	
	var json: JSON = JSON.new()
	var error: int = json.parse(content)
	if error != OK:
		load_failed.emit("Invalid save file format")
		return false
	
	var save_data: Dictionary = json.data
	_apply_save_data(save_data)
	
	current_slot = slot
	load_completed.emit(slot)
	return true


## Collect all save data from game systems
func _collect_save_data() -> Dictionary:
	var data: Dictionary = {}
	var player: Node = get_tree().get_first_node_in_group("player")
	
	if player:
		# Player position
		if player is Node3D:
			data["player_position"] = {
				"x": player.global_position.x,
				"y": player.global_position.y,
				"z": player.global_position.z
			}
		
		# Inventory
		if player.has_node("Inventory"):
			data["inventory"] = player.get_node("Inventory").get_save_data()
		
		# Wallet
		if player.has_node("Wallet"):
			data["wallet"] = player.get_node("Wallet").get_save_data()
		
		# Reputation
		if player.has_node("Reputation"):
			data["reputation"] = player.get_node("Reputation").get_save_data()
		
		# Skills
		if player.has_node("PlayerSkills"):
			data["skills"] = player.get_node("PlayerSkills").get_save_data()
		
		# Stats
		if player.has_node("PlayerStats"):
			data["stats"] = player.get_node("PlayerStats").get_save_data()
	
	# Job manager
	var job_manager: Node = get_tree().get_first_node_in_group("job_manager")
	if job_manager:
		data["jobs"] = job_manager.get_save_data()
	
	# Town manager (time)
	var town: Node = get_tree().get_first_node_in_group("town_manager")
	if town:
		data["town"] = town.get_save_data()
	
	return data


## Apply save data to game systems
func _apply_save_data(data: Dictionary) -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	
	if player:
		# Player position
		if data.has("player_position"):
			var pos: Dictionary = data["player_position"]
			if player is Node3D:
				player.global_position = Vector3(pos["x"], pos["y"], pos["z"])
		
		# Inventory
		if data.has("inventory") and player.has_node("Inventory"):
			player.get_node("Inventory").load_save_data(data["inventory"])
		
		# Wallet
		if data.has("wallet") and player.has_node("Wallet"):
			player.get_node("Wallet").load_save_data(data["wallet"])
		
		# Reputation
		if data.has("reputation") and player.has_node("Reputation"):
			player.get_node("Reputation").load_save_data(data["reputation"])
		
		# Skills
		if data.has("skills") and player.has_node("PlayerSkills"):
			player.get_node("PlayerSkills").load_save_data(data["skills"])
		
		# Stats
		if data.has("stats") and player.has_node("PlayerStats"):
			player.get_node("PlayerStats").load_save_data(data["stats"])
	
	# Job manager
	if data.has("jobs"):
		var job_manager: Node = get_tree().get_first_node_in_group("job_manager")
		if job_manager:
			job_manager.load_save_data(data["jobs"])
	
	# Town manager
	if data.has("town"):
		var town: Node = get_tree().get_first_node_in_group("town_manager")
		if town:
			town.load_save_data(data["town"])


## Check if save exists
func save_exists(slot: int) -> bool:
	return FileAccess.file_exists(_get_save_path(slot))


## Get save info (for save slot display)
func get_save_info(slot: int) -> Dictionary:
	var path: String = _get_save_path(slot)
	
	if not FileAccess.file_exists(path):
		return {"exists": false}
	
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if not file:
		return {"exists": false}
	
	var json: JSON = JSON.new()
	if json.parse(file.get_as_text()) != OK:
		file.close()
		return {"exists": false}
	
	file.close()
	var data: Dictionary = json.data
	
	return {
		"exists": true,
		"save_time": data.get("save_time", "Unknown"),
		"version": data.get("version", "1.0")
	}


## Delete save
func delete_save(slot: int) -> bool:
	var path: String = _get_save_path(slot)
	
	if FileAccess.file_exists(path):
		var dir: DirAccess = DirAccess.open(SAVE_DIR)
		if dir:
			dir.remove("save_" + str(slot) + SAVE_EXTENSION)
			return true
	
	return false


## Get all save slot info
func get_all_saves_info() -> Array[Dictionary]:
	var saves: Array[Dictionary] = []
	for i in MAX_SAVE_SLOTS:
		saves.append(get_save_info(i))
	return saves
