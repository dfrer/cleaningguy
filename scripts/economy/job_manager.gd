extends Node
class_name JobManager
## Manages job generation, tracking, and completion

signal jobs_updated()
signal job_accepted(job: Job)
signal job_started(job: Job)
signal job_completed(job: Job, rating: int, reward: int)
signal job_failed(job: Job, reason: String)

## Available jobs for player to accept
var available_jobs: Array[Job] = []

## Currently active job
var active_job: Job = null

## Completed job history
var completed_jobs: Array[Dictionary] = []

## Job templates by type
var job_templates: Dictionary = {}

## Maximum available jobs
const MAX_AVAILABLE_JOBS: int = 5


func _ready() -> void:
	_load_job_templates()
	generate_jobs()


## Load job templates from data
func _load_job_templates() -> void:
	job_templates = DataManager.get_all_data("jobs")


## Generate new available jobs
func generate_jobs() -> void:
	available_jobs.clear()
	
	var player: Node = get_tree().get_first_node_in_group("player")
	var player_rep: int = 0
	if player and player.has_node("Reputation"):
		player_rep = player.get_node("Reputation").get_overall_reputation()
	
	# Generate jobs from templates
	var template_ids: Array = job_templates.keys()
	template_ids.shuffle()
	
	var count: int = 0
	for template_id in template_ids:
		if template_id.begins_with("_"):
			continue
		
		var template: Dictionary = job_templates[template_id]
		var required_rep: int = template.get("reputation_required", 0)
		
		# Filter by reputation
		if required_rep > player_rep:
			continue
		
		var job: Job = Job.create_from_template(template_id)
		if job:
			available_jobs.append(job)
			count += 1
		
		if count >= MAX_AVAILABLE_JOBS:
			break
	
	jobs_updated.emit()


## Accept a job
func accept_job(job: Job) -> bool:
	if active_job != null:
		return false  # Already have an active job
	
	if job not in available_jobs:
		return false
	
	job.is_accepted = true
	active_job = job
	available_jobs.erase(job)
	
	job_accepted.emit(job)
	return true


## Start the active job
func start_job() -> bool:
	if active_job == null:
		return false
	
	active_job.is_active = true
	job_started.emit(active_job)
	EventBus.job_started.emit(active_job.job_id)
	
	# Load the job location
	_load_job_location()
	
	return true


## Load the job location scene
func _load_job_location() -> void:
	if active_job == null or active_job.location_scene == "":
		return
	
	# TODO: Transition to job location
	# This would typically involve loading the location scene
	# and teleporting the player there


## Check job progress
func check_job_progress(cleanliness: float) -> Dictionary:
	if active_job == null:
		return {"complete": false}
	
	var complete: bool = cleanliness >= active_job.required_cleanliness
	var progress: float = min(100, (cleanliness / active_job.required_cleanliness) * 100)
	
	return {
		"complete": complete,
		"progress": progress,
		"cleanliness": cleanliness,
		"required": active_job.required_cleanliness
	}


## Complete the current job
func complete_job(cleanliness: float, time_taken: float) -> Dictionary:
	if active_job == null:
		return {"success": false}
	
	var rating: int = _calculate_rating(cleanliness, time_taken)
	var reward: int = active_job.calculate_reward(cleanliness, time_taken)
	
	active_job.is_completed = true
	active_job.is_active = false
	active_job.completion_rating = rating
	
	# Record completion
	completed_jobs.append({
		"job_id": active_job.job_id,
		"job_type": active_job.job_type,
		"rating": rating,
		"reward": reward,
		"cleanliness": cleanliness,
		"time_taken": time_taken
	})
	
	# Award rewards
	_award_rewards(reward, rating, active_job.job_type)
	
	job_completed.emit(active_job, rating, reward)
	EventBus.job_completed.emit(active_job.job_id, true, reward)
	
	var result: Dictionary = {
		"success": true,
		"rating": rating,
		"reward": reward,
		"job": active_job
	}
	
	active_job = null
	
	# Generate new jobs
	generate_jobs()
	
	return result


## Fail the current job
func fail_job(reason: String) -> void:
	if active_job == null:
		return
	
	active_job.is_active = false
	
	job_failed.emit(active_job, reason)
	EventBus.job_completed.emit(active_job.job_id, false, 0)
	
	# Reputation penalty
	var player: Node = get_tree().get_first_node_in_group("player")
	if player and player.has_node("Reputation"):
		player.get_node("Reputation").lose_reputation(active_job.job_type, 5)
	
	active_job = null
	generate_jobs()


## Calculate star rating
func _calculate_rating(cleanliness: float, time_taken: float) -> int:
	var rating: int = 1
	
	if cleanliness >= 100:
		rating = 5
	elif cleanliness >= 95:
		rating = 4
	elif cleanliness >= 90:
		rating = 3
	elif cleanliness >= 80:
		rating = 2
	
	# Time bonus
	if active_job.time_limit > 0 and time_taken < active_job.time_limit * 0.5:
		rating = min(5, rating + 1)
	
	return rating


## Award money, reputation, and XP
func _award_rewards(money: int, rating: int, job_type: String) -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if not player:
		return
	
	# Money
	if player.has_node("Wallet"):
		player.get_node("Wallet").add_money(money)
	
	# Reputation
	if player.has_node("Reputation"):
		var rep_gain: int = rating * 2
		player.get_node("Reputation").add_reputation(job_type, rep_gain)
	
	# XP
	if player.has_node("PlayerSkills"):
		var xp_gain: int = money / 2
		player.get_node("PlayerSkills").add_xp("business", xp_gain)


## Abandon the current job
func abandon_job() -> void:
	if active_job:
		fail_job("Abandoned")


## Get jobs by type
func get_jobs_by_type(job_type: String) -> Array[Job]:
	var filtered: Array[Job] = []
	for job in available_jobs:
		if job.job_type == job_type:
			filtered.append(job)
	return filtered


## Get job statistics
func get_stats() -> Dictionary:
	var total_earned: int = 0
	var total_jobs: int = completed_jobs.size()
	var avg_rating: float = 0.0
	
	for record in completed_jobs:
		total_earned += record["reward"]
		avg_rating += record["rating"]
	
	if total_jobs > 0:
		avg_rating /= total_jobs
	
	return {
		"total_jobs": total_jobs,
		"total_earned": total_earned,
		"average_rating": avg_rating
	}


## Get save data
func get_save_data() -> Dictionary:
	return {
		"completed_jobs": completed_jobs.duplicate(true)
	}


## Load save data
func load_save_data(data: Dictionary) -> void:
	completed_jobs.assign(data.get("completed_jobs", []))
	generate_jobs()
