extends Resource
class_name Job
## Data class representing a cleaning job

## Unique job identifier
@export var job_id: String = ""

## Job type (residential, commercial, outdoor)
@export_enum("residential", "commercial", "outdoor") var job_type: String = "residential"

## Scene path for the job location
@export var location_scene: String = ""

## Client information
@export var client_name: String = "Anonymous Client"
@export var description: String = ""

## Requirements
@export var required_cleanliness: float = 85.0
@export var time_limit: int = 0  # 0 = no time limit, seconds
@export var reputation_required: int = 0

## Rewards
@export var base_reward: int = 50
@export var bonus_reward: int = 20  # For perfect completion

## Difficulty and stains
@export var difficulty_rating: int = 1  # 1-5 stars
@export var stain_types: Array[String] = []
@export var stain_count_min: int = 5
@export var stain_count_max: int = 10

## Job state
var is_accepted: bool = false
var is_active: bool = false
var is_completed: bool = false
var completion_rating: int = 0  # 1-5 stars
var actual_reward: int = 0


## Create job from template
static func create_from_template(template_id: String) -> Job:
	var job: Job = Job.new()
	var template: Dictionary = DataManager.get_job_template(template_id)
	
	if template.is_empty():
		return job
	
	job.job_id = template_id + "_" + str(randi())
	job.job_type = template.get("job_type", "residential")
	job.location_scene = template.get("location_scene", "")
	job.client_name = _generate_client_name(job.job_type)
	job.description = template.get("description", "")
	job.required_cleanliness = template.get("required_cleanliness", 85.0)
	job.time_limit = template.get("time_limit", 0)
	job.reputation_required = template.get("reputation_required", 0)
	job.base_reward = template.get("base_reward", 50)
	job.bonus_reward = template.get("bonus_reward", 20)
	job.difficulty_rating = template.get("difficulty", 1)
	
	var stain_data: Dictionary = template.get("stain_types", {})
	for stain_type in stain_data:
		job.stain_types.append(stain_type)
	
	var stain_count: Dictionary = template.get("stain_count", {})
	job.stain_count_min = stain_count.get("min", 5)
	job.stain_count_max = stain_count.get("max", 10)
	
	return job


## Generate a random client name
static func _generate_client_name(job_type: String) -> String:
	var first_names: Array = ["Sarah", "Mike", "Lisa", "Tom", "Emma", "John", "Maria", "David"]
	var last_names: Array = ["Smith", "Johnson", "Williams", "Brown", "Jones", "Miller", "Davis"]
	var business_names: Array = ["Pete's Diner", "City Office", "Main St. Store", "Corner Cafe"]
	
	match job_type:
		"commercial":
			return business_names[randi() % business_names.size()]
		_:
			return first_names[randi() % first_names.size()] + " " + last_names[randi() % last_names.size()]


## Get job info for UI
func get_display_info() -> Dictionary:
	return {
		"job_id": job_id,
		"job_type": job_type,
		"client": client_name,
		"description": description,
		"difficulty": difficulty_rating,
		"base_reward": base_reward,
		"bonus_reward": bonus_reward,
		"total_possible": base_reward + bonus_reward,
		"time_limit": time_limit,
		"has_time_limit": time_limit > 0,
		"reputation_required": reputation_required
	}


## Calculate reward based on completion quality
func calculate_reward(cleanliness: float, time_taken: float) -> int:
	var reward: int = base_reward
	
	# Perfect cleanliness bonus
	if cleanliness >= 100:
		reward += bonus_reward
	elif cleanliness >= 95:
		reward += int(bonus_reward * 0.5)
	
	# Time bonus (complete in under half time limit)
	if time_limit > 0 and time_taken < time_limit * 0.5:
		reward += int(bonus_reward * 0.25)
	
	actual_reward = reward
	return reward


## Get difficulty as stars string
func get_difficulty_stars() -> String:
	return "★".repeat(difficulty_rating) + "☆".repeat(5 - difficulty_rating)
