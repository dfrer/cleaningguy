extends Node
class_name AchievementManager
## Tracks and awards achievements

signal achievement_progress(achievement_id: String, current: int, target: int)
signal achievement_unlocked(achievement_id: String)

## Achievement data from JSON
var achievements_data: Dictionary = {}

## Unlocked achievements
var unlocked_achievements: Array[String] = []

## Achievement progress (for multi-step achievements)
var achievement_progress: Dictionary = {}


func _ready() -> void:
	achievements_data = DataManager.get_all_data("achievements") if DataManager else {}
	_setup_default_achievements()
	_connect_events()


## Setup default achievements if no JSON data
func _setup_default_achievements() -> void:
	if achievements_data.is_empty():
		achievements_data = {
			"first_job": {
				"display_name": "First Day on the Job",
				"description": "Complete your first cleaning job",
				"target": 1,
				"stat": "jobs_completed"
			},
			"perfect_clean": {
				"display_name": "Spotless",
				"description": "Achieve a perfect clean (100%)",
				"target": 1,
				"stat": "perfect_cleans"
			},
			"first_mix": {
				"display_name": "Chemistry 101",
				"description": "Mix your first chemical",
				"target": 1,
				"stat": "chemicals_mixed"
			},
			"earn_1000": {
				"display_name": "Making Bank",
				"description": "Earn $1,000 total",
				"target": 1000,
				"stat": "money_earned"
			},
			"reputation_50": {
				"display_name": "Known Professional",
				"description": "Reach 50 reputation",
				"target": 50,
				"stat": "max_reputation"
			},
			"jobs_100": {
				"display_name": "Veteran Cleaner",
				"description": "Complete 100 jobs",
				"target": 100,
				"stat": "jobs_completed"
			}
		}


## Connect to game events
func _connect_events() -> void:
	EventBus.job_completed.connect(_on_job_completed)
	EventBus.money_earned.connect(_on_money_earned)


## Handle job completion
func _on_job_completed(job_id: String, success: bool, reward: int) -> void:
	if success:
		_increment_stat("jobs_completed", 1)


## Handle money earned
func _on_money_earned(amount: int) -> void:
	_increment_stat("money_earned", amount)


## Increment a stat and check achievements
func _increment_stat(stat: String, amount: int) -> void:
	if not achievement_progress.has(stat):
		achievement_progress[stat] = 0
	
	achievement_progress[stat] += amount
	
	_check_achievements_for_stat(stat)


## Check achievements that use this stat
func _check_achievements_for_stat(stat: String) -> void:
	for achievement_id in achievements_data:
		if achievement_id.begins_with("_"):
			continue
		if is_unlocked(achievement_id):
			continue
		
		var data: Dictionary = achievements_data[achievement_id]
		if data.get("stat") == stat:
			var target: int = data.get("target", 1)
			var current: int = achievement_progress.get(stat, 0)
			
			achievement_progress.emit(achievement_id, current, target)
			
			if current >= target:
				_unlock_achievement(achievement_id)


## Unlock an achievement
func _unlock_achievement(achievement_id: String) -> void:
	if is_unlocked(achievement_id):
		return
	
	unlocked_achievements.append(achievement_id)
	achievement_unlocked.emit(achievement_id)
	
	# TODO: Show popup


## Check if achievement is unlocked
func is_unlocked(achievement_id: String) -> bool:
	return achievement_id in unlocked_achievements


## Get achievement info
func get_achievement_info(achievement_id: String) -> Dictionary:
	var data: Dictionary = achievements_data.get(achievement_id, {}).duplicate()
	data["achievement_id"] = achievement_id
	data["is_unlocked"] = is_unlocked(achievement_id)
	
	var stat: String = data.get("stat", "")
	data["current"] = achievement_progress.get(stat, 0)
	
	return data


## Get all achievements for UI
func get_all_achievements() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	
	for achievement_id in achievements_data:
		if achievement_id.begins_with("_"):
			continue
		result.append(get_achievement_info(achievement_id))
	
	return result


## Get unlocked count
func get_unlocked_count() -> int:
	return unlocked_achievements.size()


## Get total count
func get_total_count() -> int:
	var count: int = 0
	for achievement_id in achievements_data:
		if not achievement_id.begins_with("_"):
			count += 1
	return count


## Get save data
func get_save_data() -> Dictionary:
	return {
		"unlocked": unlocked_achievements.duplicate(),
		"progress": achievement_progress.duplicate()
	}


## Load save data
func load_save_data(data: Dictionary) -> void:
	unlocked_achievements.assign(data.get("unlocked", []))
	achievement_progress = data.get("progress", {}).duplicate()
