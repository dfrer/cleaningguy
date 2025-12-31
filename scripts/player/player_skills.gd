extends Node
class_name PlayerSkills
## Manages player skill progression across branches

signal xp_gained(branch: String, amount: int, total: int)
signal level_up(branch: String, new_level: int)
signal skill_unlocked(skill_id: String)
signal skill_points_changed(available: int)

# XP per branch
var branch_xp: Dictionary = {
	"efficiency": 0,
	"chemistry": 0,
	"business": 0
}

# Current level per branch
var branch_levels: Dictionary = {
	"efficiency": 1,
	"chemistry": 1,
	"business": 1
}

# Unlocked skills
var unlocked_skills: Array[String] = []

# Available skill points
var skill_points: int = 0

# XP thresholds per level (from skills.json)
var xp_per_level: Array = [0, 100, 250, 500, 1000, 1500, 2500, 4000, 6000, 10000]

# Cached skill data
var skills_data: Dictionary = {}


func _ready() -> void:
	# Load skills data
	skills_data = DataManager.get_all_data("skills")
	if skills_data.has("xp_per_level"):
		xp_per_level = skills_data["xp_per_level"]


## Add XP to a specific branch
func add_xp(branch: String, amount: int) -> void:
	if not branch_xp.has(branch):
		push_warning("[PlayerSkills] Unknown branch: " + branch)
		return
	
	branch_xp[branch] += amount
	xp_gained.emit(branch, amount, branch_xp[branch])
	
	# Check for level up
	check_level_up(branch)


## Check and process level ups
func check_level_up(branch: String) -> void:
	var current_level: int = branch_levels[branch]
	var current_xp: int = branch_xp[branch]
	
	# Find what level we should be at
	var new_level: int = current_level
	for i in range(current_level, xp_per_level.size()):
		if current_xp >= xp_per_level[i]:
			new_level = i + 1
		else:
			break
	
	# Level up if needed
	if new_level > current_level:
		var levels_gained: int = new_level - current_level
		branch_levels[branch] = new_level
		skill_points += levels_gained
		
		level_up.emit(branch, new_level)
		skill_points_changed.emit(skill_points)


## Unlock a skill
func unlock_skill(skill_id: String) -> bool:
	if skill_id in unlocked_skills:
		return false  # Already unlocked
	
	var skill_data: Dictionary = get_skill_data(skill_id)
	if skill_data.is_empty():
		push_warning("[PlayerSkills] Unknown skill: " + skill_id)
		return false
	
	# Check cost
	var cost: int = skill_data.get("cost", 1)
	if skill_points < cost:
		return false
	
	# Check prerequisites
	var prereqs: Array = skill_data.get("prerequisites", [])
	for prereq in prereqs:
		if prereq not in unlocked_skills:
			return false
	
	# Unlock the skill
	skill_points -= cost
	unlocked_skills.append(skill_id)
	
	skill_unlocked.emit(skill_id)
	skill_points_changed.emit(skill_points)
	
	# Apply effects to PlayerStats if available
	apply_skill_effects(skill_id)
	
	return true


## Check if a skill is unlocked
func has_skill(skill_id: String) -> bool:
	return skill_id in unlocked_skills


## Get skill bonus/effect value
func get_skill_bonus(effect_key: String) -> float:
	var total_bonus: float = 1.0
	
	for skill_id in unlocked_skills:
		var skill_data: Dictionary = get_skill_data(skill_id)
		var effects: Dictionary = skill_data.get("effect", {})
		if effects.has(effect_key):
			var effect_value = effects[effect_key]
			if typeof(effect_value) == TYPE_FLOAT or typeof(effect_value) == TYPE_INT:
				total_bonus = effect_value  # Use latest value (not cumulative)
	
	return total_bonus


## Check if a skill effect is active (for boolean effects)
func has_skill_effect(effect_key: String) -> bool:
	for skill_id in unlocked_skills:
		var skill_data: Dictionary = get_skill_data(skill_id)
		var effects: Dictionary = skill_data.get("effect", {})
		if effects.has(effect_key) and effects[effect_key] == true:
			return true
	return false


## Apply skill effects to player stats
func apply_skill_effects(skill_id: String) -> void:
	var skill_data: Dictionary = get_skill_data(skill_id)
	var effects: Dictionary = skill_data.get("effect", {})
	
	# Find PlayerStats node and apply modifiers
	var player: Node = get_tree().get_first_node_in_group("player")
	if player and player.has_node("PlayerStats"):
		var stats: PlayerStats = player.get_node("PlayerStats")
		stats.apply_skill_effects(effects)


## Get skill data from loaded skills
func get_skill_data(skill_id: String) -> Dictionary:
	if skills_data.has("skills") and skills_data["skills"].has(skill_id):
		return skills_data["skills"][skill_id]
	return {}


## Get all skills in a branch
func get_branch_skills(branch: String) -> Array[Dictionary]:
	var branch_skills: Array[Dictionary] = []
	if skills_data.has("skills"):
		for skill_id in skills_data["skills"]:
			var skill: Dictionary = skills_data["skills"][skill_id]
			if skill.get("branch") == branch:
				var skill_copy: Dictionary = skill.duplicate()
				skill_copy["skill_id"] = skill_id
				skill_copy["unlocked"] = skill_id in unlocked_skills
				branch_skills.append(skill_copy)
	return branch_skills


## Get current XP for branch
func get_branch_xp(branch: String) -> int:
	return branch_xp.get(branch, 0)


## Get current level for branch
func get_branch_level(branch: String) -> int:
	return branch_levels.get(branch, 1)


## Get XP needed for next level in branch
func get_xp_for_next_level(branch: String) -> int:
	var current_level: int = branch_levels.get(branch, 1)
	if current_level < xp_per_level.size():
		return xp_per_level[current_level]
	return xp_per_level[-1]  # Max level


## Get save data
func get_save_data() -> Dictionary:
	return {
		"branch_xp": branch_xp.duplicate(),
		"branch_levels": branch_levels.duplicate(),
		"unlocked_skills": unlocked_skills.duplicate(),
		"skill_points": skill_points
	}


## Load save data
func load_save_data(data: Dictionary) -> void:
	branch_xp = data.get("branch_xp", branch_xp)
	branch_levels = data.get("branch_levels", branch_levels)
	unlocked_skills.assign(data.get("unlocked_skills", []))
	skill_points = data.get("skill_points", 0)
	
	# Re-apply all skill effects
	for skill_id in unlocked_skills:
		apply_skill_effects(skill_id)
