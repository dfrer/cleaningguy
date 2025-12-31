extends Node
class_name SkillManager
## Manages player skill tree progression

signal skill_unlocked(skill_id: String)
signal xp_gained(branch: String, amount: int)
signal level_up(branch: String, new_level: int)

## Skill branches
const BRANCHES: Array = ["efficiency", "chemistry", "business"]

## XP required per level (index = level)
const XP_PER_LEVEL: Array = [0, 100, 250, 500, 1000, 2000, 4000, 8000, 15000, 30000]

## Unlocked skills (skill_id -> level)
var unlocked_skills: Dictionary = {}

## Available skill points per branch
var skill_points: Dictionary = {
	"efficiency": 0,
	"chemistry": 0,
	"business": 0
}

## Current XP per branch
var branch_xp: Dictionary = {
	"efficiency": 0,
	"chemistry": 0,
	"business": 0
}

## Current level per branch
var branch_level: Dictionary = {
	"efficiency": 1,
	"chemistry": 1,
	"business": 1
}

## Skill data cache
var skills_data: Dictionary = {}


func _ready() -> void:
	skills_data = DataManager.get_all_data("skills")


## Add XP to a branch
func add_xp(branch: String, amount: int) -> void:
	if branch not in BRANCHES:
		return
	
	branch_xp[branch] += amount
	xp_gained.emit(branch, amount)
	
	# Check for level up
	_check_level_up(branch)


## Check if should level up
func _check_level_up(branch: String) -> void:
	var current_level: int = branch_level[branch]
	if current_level >= XP_PER_LEVEL.size() - 1:
		return  # Max level
	
	var required_xp: int = XP_PER_LEVEL[current_level + 1]
	
	while branch_xp[branch] >= required_xp and current_level < XP_PER_LEVEL.size() - 1:
		branch_level[branch] += 1
		skill_points[branch] += 1
		level_up.emit(branch, branch_level[branch])
		
		current_level = branch_level[branch]
		if current_level < XP_PER_LEVEL.size() - 1:
			required_xp = XP_PER_LEVEL[current_level + 1]
		else:
			break


## Unlock a skill
func unlock_skill(skill_id: String) -> bool:
	var skill: Dictionary = _get_skill_data(skill_id)
	if skill.is_empty():
		return false
	
	var branch: String = skill.get("branch", "efficiency")
	var cost: int = skill.get("cost", 1)
	
	# Check prerequisites
	var prereqs: Array = skill.get("prerequisites", [])
	for prereq in prereqs:
		if not is_skill_unlocked(prereq):
			return false
	
	# Check skill points
	if skill_points[branch] < cost:
		return false
	
	# Already unlocked?
	var current_level: int = unlocked_skills.get(skill_id, 0)
	var max_level: int = skill.get("max_level", 1)
	if current_level >= max_level:
		return false
	
	# Deduct points and unlock
	skill_points[branch] -= cost
	unlocked_skills[skill_id] = current_level + 1
	
	skill_unlocked.emit(skill_id)
	return true


## Check if skill is unlocked
func is_skill_unlocked(skill_id: String) -> bool:
	return unlocked_skills.get(skill_id, 0) > 0


## Get skill level
func get_skill_level(skill_id: String) -> int:
	return unlocked_skills.get(skill_id, 0)


## Get skill bonus multiplier
func get_skill_bonus(skill_id: String) -> float:
	var level: int = get_skill_level(skill_id)
	if level <= 0:
		return 1.0
	
	var skill: Dictionary = _get_skill_data(skill_id)
	var bonus_per_level: float = skill.get("bonus_per_level", 0.1)
	
	return 1.0 + (bonus_per_level * level)


## Get skill data
func _get_skill_data(skill_id: String) -> Dictionary:
	return skills_data.get(skill_id, {})


## Get all skills in a branch
func get_branch_skills(branch: String) -> Array[Dictionary]:
	var skills: Array[Dictionary] = []
	
	for skill_id in skills_data:
		if skill_id.begins_with("_"):
			continue
		var skill: Dictionary = skills_data[skill_id]
		if skill.get("branch") == branch:
			var skill_copy: Dictionary = skill.duplicate()
			skill_copy["skill_id"] = skill_id
			skill_copy["unlocked_level"] = get_skill_level(skill_id)
			skill_copy["is_unlocked"] = is_skill_unlocked(skill_id)
			skills.append(skill_copy)
	
	return skills


## Get branch info for UI
func get_branch_info(branch: String) -> Dictionary:
	var current_level: int = branch_level.get(branch, 1)
	var next_level_xp: int = XP_PER_LEVEL[min(current_level + 1, XP_PER_LEVEL.size() - 1)]
	var current_xp: int = branch_xp.get(branch, 0)
	
	return {
		"branch": branch,
		"level": current_level,
		"xp": current_xp,
		"xp_to_next": next_level_xp,
		"progress": float(current_xp) / next_level_xp if next_level_xp > 0 else 1.0,
		"points": skill_points.get(branch, 0)
	}


## Get total skill points
func get_total_skill_points() -> int:
	var total: int = 0
	for branch in skill_points:
		total += skill_points[branch]
	return total


## Get save data
func get_save_data() -> Dictionary:
	return {
		"unlocked_skills": unlocked_skills.duplicate(),
		"skill_points": skill_points.duplicate(),
		"branch_xp": branch_xp.duplicate(),
		"branch_level": branch_level.duplicate()
	}


## Load save data
func load_save_data(data: Dictionary) -> void:
	unlocked_skills = data.get("unlocked_skills", {}).duplicate()
	skill_points = data.get("skill_points", skill_points).duplicate()
	branch_xp = data.get("branch_xp", branch_xp).duplicate()
	branch_level = data.get("branch_level", branch_level).duplicate()
