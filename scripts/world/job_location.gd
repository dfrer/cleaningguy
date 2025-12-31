extends Location
class_name JobLocation
## A job site where player completes cleaning jobs

signal job_started()
signal job_completed(success: bool, rating: int, earnings: int)
signal cleanliness_updated(percent: float)

## Job configuration
@export var job_template_id: String = ""
@export var required_cleanliness: float = 90.0
@export var time_limit: int = 600  # Seconds
@export var base_reward: int = 50
@export var bonus_reward: int = 25

## Runtime state
var is_active: bool = false
var start_time: float = 0.0
var elapsed_time: float = 0.0

## Cleanable surfaces in this job
var cleanable_surfaces: Array[CleanableSurface] = []

## Job data from template
var job_data: Dictionary = {}


func _setup_location() -> void:
	location_type = "job_residential"
	_load_job_template()
	_find_cleanable_surfaces()


func _process(delta: float) -> void:
	if is_active:
		elapsed_time += delta
		
		# Check time limit
		if time_limit > 0 and elapsed_time >= time_limit:
			end_job(false)


## Load job template data
func _load_job_template() -> void:
	if job_template_id != "":
		job_data = DataManager.get_job_template(job_template_id)
		if not job_data.is_empty():
			display_name = job_data.get("display_name", job_template_id)
			required_cleanliness = job_data.get("required_cleanliness", 90.0)
			time_limit = job_data.get("time_limit", 600)
			base_reward = job_data.get("base_reward", 50)
			bonus_reward = job_data.get("bonus_reward", 25)


## Find all cleanable surfaces in this location
func _find_cleanable_surfaces() -> void:
	cleanable_surfaces.clear()
	_find_surfaces_recursive(self)


func _find_surfaces_recursive(node: Node) -> void:
	if node is CleanableSurface:
		cleanable_surfaces.append(node)
		node.cleanliness_changed.connect(_on_surface_cleanliness_changed)
		node.fully_cleaned.connect(_on_surface_fully_cleaned)
	
	for child in node.get_children():
		_find_surfaces_recursive(child)


## Start the job
func start_job() -> void:
	is_active = true
	start_time = Time.get_ticks_msec() / 1000.0
	elapsed_time = 0.0
	
	# Spawn stains on surfaces
	_spawn_job_stains()
	
	job_started.emit()
	EventBus.job_started.emit(job_template_id)


## End the job
func end_job(completed: bool) -> void:
	is_active = false
	
	var cleanliness: float = get_overall_cleanliness()
	var success: bool = completed and cleanliness >= required_cleanliness
	
	# Calculate rating (1-5 stars)
	var rating: int = _calculate_rating(cleanliness, elapsed_time)
	
	# Calculate earnings
	var earnings: int = _calculate_earnings(success, rating)
	
	job_completed.emit(success, rating, earnings)
	EventBus.job_completed.emit(job_template_id, success, earnings)


## Spawn stains based on job template
func _spawn_job_stains() -> void:
	for surface in cleanable_surfaces:
		StainSpawner.spawn_stains_for_job(surface, job_data)


## Get overall cleanliness of all surfaces
func get_overall_cleanliness() -> float:
	if cleanable_surfaces.is_empty():
		return 100.0
	
	var total: float = 0.0
	for surface in cleanable_surfaces:
		total += surface.get_cleanliness()
	
	return total / cleanable_surfaces.size()


## Calculate star rating
func _calculate_rating(cleanliness: float, time: float) -> int:
	var rating: int = 1
	
	# Base rating from cleanliness
	if cleanliness >= 100:
		rating = 5
	elif cleanliness >= 95:
		rating = 4
	elif cleanliness >= 90:
		rating = 3
	elif cleanliness >= 80:
		rating = 2
	else:
		rating = 1
	
	# Time bonus (complete in under half time limit = +1 star)
	if time_limit > 0 and time < time_limit * 0.5:
		rating = min(5, rating + 1)
	
	return rating


## Calculate earnings
func _calculate_earnings(success: bool, rating: int) -> int:
	if not success:
		return base_reward / 2  # Partial payment for failed jobs
	
	var earnings: int = base_reward
	
	# Add bonus based on rating
	if rating >= 4:
		earnings += bonus_reward
	if rating >= 5:
		earnings += bonus_reward  # Double bonus for perfect
	
	return earnings


## Handle surface cleanliness change
func _on_surface_cleanliness_changed(_percent: float) -> void:
	cleanliness_updated.emit(get_overall_cleanliness())
	
	# Check for job completion
	if get_overall_cleanliness() >= required_cleanliness:
		end_job(true)


## Handle surface fully cleaned
func _on_surface_fully_cleaned() -> void:
	# Check if all surfaces are clean
	var all_clean: bool = true
	for surface in cleanable_surfaces:
		if surface.get_cleanliness() < 100:
			all_clean = false
			break
	
	if all_clean:
		end_job(true)


## Get remaining time
func get_remaining_time() -> float:
	if time_limit <= 0:
		return -1  # No time limit
	return max(0, time_limit - elapsed_time)


## Get job info for UI
func get_job_info() -> Dictionary:
	return {
		"job_id": job_template_id,
		"display_name": display_name,
		"cleanliness": get_overall_cleanliness(),
		"required": required_cleanliness,
		"time_remaining": get_remaining_time(),
		"time_limit": time_limit,
		"base_reward": base_reward,
		"is_active": is_active
	}
