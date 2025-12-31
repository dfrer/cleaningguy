extends Node
class_name Reputation
## Tracks player reputation across job types

signal reputation_changed(rep_type: String, new_value: int, delta: int)
signal milestone_reached(milestone: String)

## Overall reputation (0-100)
var overall_reputation: int = 10

## Per-type reputation
var residential_rep: int = 10
var commercial_rep: int = 0
var outdoor_rep: int = 0

## Reputation thresholds for job tiers
const TIER_THRESHOLDS: Dictionary = {
	"beginner": 0,
	"amateur": 20,
	"professional": 40,
	"expert": 60,
	"master": 80
}

## Milestones reached
var milestones: Array[String] = []


func _ready() -> void:
	pass


## Add reputation
func add_reputation(rep_type: String, amount: int) -> void:
	if amount <= 0:
		return
	
	var old_value: int = _get_rep(rep_type)
	var new_value: int = min(100, old_value + amount)
	_set_rep(rep_type, new_value)
	
	_update_overall()
	reputation_changed.emit(rep_type, new_value, amount)
	_check_milestones()


## Lose reputation
func lose_reputation(rep_type: String, amount: int) -> void:
	if amount <= 0:
		return
	
	var old_value: int = _get_rep(rep_type)
	var new_value: int = max(0, old_value - amount)
	_set_rep(rep_type, new_value)
	
	_update_overall()
	reputation_changed.emit(rep_type, new_value, -amount)


## Get reputation by type
func _get_rep(rep_type: String) -> int:
	match rep_type:
		"residential":
			return residential_rep
		"commercial":
			return commercial_rep
		"outdoor":
			return outdoor_rep
		_:
			return overall_reputation


## Set reputation by type
func _set_rep(rep_type: String, value: int) -> void:
	match rep_type:
		"residential":
			residential_rep = value
		"commercial":
			commercial_rep = value
		"outdoor":
			outdoor_rep = value


## Update overall reputation from types
func _update_overall() -> void:
	overall_reputation = int((residential_rep + commercial_rep + outdoor_rep) / 3.0)


## Get overall reputation
func get_overall_reputation() -> int:
	return overall_reputation


## Get reputation tier
func get_tier() -> String:
	for tier in ["master", "expert", "professional", "amateur", "beginner"]:
		if overall_reputation >= TIER_THRESHOLDS[tier]:
			return tier
	return "beginner"


## Get tier for specific type
func get_type_tier(rep_type: String) -> String:
	var rep: int = _get_rep(rep_type)
	for tier in ["master", "expert", "professional", "amateur", "beginner"]:
		if rep >= TIER_THRESHOLDS[tier]:
			return tier
	return "beginner"


## Check if player meets reputation requirement
func meets_requirement(required: int, rep_type: String = "") -> bool:
	if rep_type == "":
		return overall_reputation >= required
	return _get_rep(rep_type) >= required


## Check for milestone achievements
func _check_milestones() -> void:
	var new_milestones: Array[String] = []
	
	# Overall milestones
	if overall_reputation >= 50 and "half_way" not in milestones:
		new_milestones.append("half_way")
	if overall_reputation >= 100 and "max_rep" not in milestones:
		new_milestones.append("max_rep")
	
	# Type milestones
	if residential_rep >= 50 and "residential_pro" not in milestones:
		new_milestones.append("residential_pro")
	if commercial_rep >= 50 and "commercial_pro" not in milestones:
		new_milestones.append("commercial_pro")
	if outdoor_rep >= 50 and "outdoor_pro" not in milestones:
		new_milestones.append("outdoor_pro")
	
	for milestone in new_milestones:
		milestones.append(milestone)
		milestone_reached.emit(milestone)


## Get all reputation values for UI
func get_all_reputation() -> Dictionary:
	return {
		"overall": overall_reputation,
		"residential": residential_rep,
		"commercial": commercial_rep,
		"outdoor": outdoor_rep,
		"tier": get_tier()
	}


## Decay reputation over time (subtle)
func apply_daily_decay() -> void:
	# Very subtle decay - 1 point per day if above 50
	if overall_reputation > 50:
		overall_reputation = max(50, overall_reputation - 1)


## Get save data
func get_save_data() -> Dictionary:
	return {
		"overall": overall_reputation,
		"residential": residential_rep,
		"commercial": commercial_rep,
		"outdoor": outdoor_rep,
		"milestones": milestones.duplicate()
	}


## Load save data
func load_save_data(data: Dictionary) -> void:
	overall_reputation = data.get("overall", 10)
	residential_rep = data.get("residential", 10)
	commercial_rep = data.get("commercial", 0)
	outdoor_rep = data.get("outdoor", 0)
	milestones.assign(data.get("milestones", []))
