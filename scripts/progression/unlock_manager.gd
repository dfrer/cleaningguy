extends Node
class_name UnlockManager
## Manages unlockable content based on progression

signal unlock_available(unlock_id: String, category: String)
signal unlocked(unlock_id: String)

## Unlocked content by category
var unlocked: Dictionary = {
	"tools": [],
	"ingredients": [],
	"job_types": [],
	"upgrades": [],
	"features": []
}

## Pending unlocks (available but not claimed)
var pending_unlocks: Array[String] = []

## Unlock data from JSON
var unlock_data: Dictionary = {}


func _ready() -> void:
	# Load unlock data
	unlock_data = DataManager.get_all_data("unlockables") if DataManager else {}
	
	# Connect to game events
	EventBus.job_completed.connect(_on_job_completed)
	EventBus.money_earned.connect(_on_money_earned)


## Check unlock conditions on job complete
func _on_job_completed(job_id: String, success: bool, reward: int) -> void:
	if success:
		_check_all_unlocks()


## Check unlock conditions on money earned
func _on_money_earned(amount: int) -> void:
	_check_all_unlocks()


## Check all unlock conditions
func _check_all_unlocks() -> void:
	for unlock_id in unlock_data:
		if unlock_id.begins_with("_"):
			continue
		if is_unlocked(unlock_id):
			continue
		
		if _check_conditions(unlock_id):
			_make_available(unlock_id)


## Check if unlock conditions are met
func _check_conditions(unlock_id: String) -> bool:
	var data: Dictionary = unlock_data.get(unlock_id, {})
	var conditions: Dictionary = data.get("conditions", {})
	
	var player: Node = get_tree().get_first_node_in_group("player") if get_tree() else null
	
	# Reputation check
	if conditions.has("reputation"):
		if player and player.has_node("Reputation"):
			var rep: Node = player.get_node("Reputation")
			if rep.get_overall_reputation() < conditions["reputation"]:
				return false
		else:
			return false
	
	# Money milestone check
	if conditions.has("total_earned"):
		if player and player.has_node("Wallet"):
			var wallet: Node = player.get_node("Wallet")
			if wallet.lifetime_earned < conditions["total_earned"]:
				return false
		else:
			return false
	
	# Jobs completed check
	if conditions.has("jobs_completed"):
		var job_manager: Node = get_tree().get_first_node_in_group("job_manager") if get_tree() else null
		if job_manager:
			var stats: Dictionary = job_manager.get_stats()
			if stats.get("total_jobs", 0) < conditions["jobs_completed"]:
				return false
		else:
			return false
	
	# Skill level check
	if conditions.has("skill_level"):
		var skill_check: Dictionary = conditions["skill_level"]
		if player and player.has_node("SkillManager"):
			var skills: Node = player.get_node("SkillManager")
			for skill_id in skill_check:
				if skills.get_skill_level(skill_id) < skill_check[skill_id]:
					return false
	
	return true


## Make unlock available
func _make_available(unlock_id: String) -> void:
	if unlock_id in pending_unlocks:
		return
	
	pending_unlocks.append(unlock_id)
	
	var data: Dictionary = unlock_data.get(unlock_id, {})
	var category: String = data.get("category", "features")
	
	unlock_available.emit(unlock_id, category)


## Claim an unlock
func claim_unlock(unlock_id: String) -> bool:
	if unlock_id not in pending_unlocks:
		return false
	
	pending_unlocks.erase(unlock_id)
	
	var data: Dictionary = unlock_data.get(unlock_id, {})
	var category: String = data.get("category", "features")
	
	if not unlocked.has(category):
		unlocked[category] = []
	
	unlocked[category].append(unlock_id)
	
	unlocked.emit(unlock_id)
	return true


## Check if something is unlocked
func is_unlocked(unlock_id: String) -> bool:
	for category in unlocked:
		if unlock_id in unlocked[category]:
			return true
	return false


## Get all unlocks for a category
func get_category_unlocks(category: String) -> Array:
	return unlocked.get(category, [])


## Get pending unlock info
func get_pending_unlocks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for unlock_id in pending_unlocks:
		var data: Dictionary = unlock_data.get(unlock_id, {}).duplicate()
		data["unlock_id"] = unlock_id
		result.append(data)
	return result


## Get save data
func get_save_data() -> Dictionary:
	return {
		"unlocked": unlocked.duplicate(true),
		"pending": pending_unlocks.duplicate()
	}


## Load save data
func load_save_data(data: Dictionary) -> void:
	unlocked = data.get("unlocked", unlocked).duplicate(true)
	var pending: Array = data.get("pending", [])
	pending_unlocks.clear()
	for p in pending:
		pending_unlocks.append(p)
