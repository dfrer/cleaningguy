extends Node
class_name StatsTracker
## Tracks gameplay statistics

signal stat_updated(stat_name: String, new_value: int)

## All tracked statistics
var stats: Dictionary = {
	# Job stats
	"jobs_completed": 0,
	"jobs_failed": 0,
	"perfect_cleans": 0,
	
	# Money stats
	"money_earned": 0,
	"money_spent": 0,
	
	# Cleaning stats
	"stains_cleaned": 0,
	"surfaces_cleaned": 0,
	
	# Chemistry stats
	"chemicals_mixed": 0,
	"recipes_discovered": 0,
	
	# Time stats
	"total_play_time": 0.0,  # In seconds
	"days_played": 1,
	
	# Misc
	"tools_used": 0,
	"max_reputation": 0
}


func _ready() -> void:
	_connect_events()


## Connect to game events
func _connect_events() -> void:
	EventBus.job_completed.connect(_on_job_completed)
	EventBus.stain_cleaned.connect(_on_stain_cleaned)
	EventBus.recipe_discovered.connect(_on_recipe_discovered)
	EventBus.money_earned.connect(_on_money_earned)
	EventBus.money_spent.connect(_on_money_spent)


## Increment a stat
func increment(stat_name: String, amount: int = 1) -> void:
	if stats.has(stat_name):
		stats[stat_name] += amount
		stat_updated.emit(stat_name, stats[stat_name])


## Set a stat (for max values)
func set_max(stat_name: String, value: int) -> void:
	if stats.has(stat_name):
		if value > stats[stat_name]:
			stats[stat_name] = value
			stat_updated.emit(stat_name, stats[stat_name])


## Get a stat value
func get_stat(stat_name: String) -> int:
	return int(stats.get(stat_name, 0))


## Get all stats for display
func get_all_stats() -> Dictionary:
	return stats.duplicate()


## Event handlers
func _on_job_completed(job_id: String, success: bool, reward: int) -> void:
	if success:
		increment("jobs_completed")
		# Check for perfect clean
		# TODO: Pass cleanliness percentage
	else:
		increment("jobs_failed")


func _on_stain_cleaned() -> void:
	increment("stains_cleaned")


func _on_recipe_discovered(recipe_id: String) -> void:
	increment("recipes_discovered")


func _on_money_earned(amount: int) -> void:
	increment("money_earned", amount)


func _on_money_spent(amount: int) -> void:
	increment("money_spent", amount)


## Update play time (called from main loop)
func update_play_time(delta: float) -> void:
	stats["total_play_time"] += delta


## Get formatted play time
func get_formatted_play_time() -> String:
	var total_seconds: int = int(stats["total_play_time"])
	var hours: int = total_seconds / 3600
	var minutes: int = (total_seconds % 3600) / 60
	var seconds: int = total_seconds % 60
	
	return "%02d:%02d:%02d" % [hours, minutes, seconds]


## Get save data
func get_save_data() -> Dictionary:
	return stats.duplicate()


## Load save data
func load_save_data(data: Dictionary) -> void:
	for key in data:
		if stats.has(key):
			stats[key] = data[key]
