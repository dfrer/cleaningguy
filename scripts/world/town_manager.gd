extends Node3D
class_name TownManager
## Manages the town world, locations, time of day, and transitions

signal location_entered(location_id: String)
signal location_exited(location_id: String)
signal time_changed(hour: int, minute: int)
signal day_changed(day: int)

## Current loaded locations
var loaded_locations: Dictionary = {}  # location_id -> Node3D

## Time management
@export var starting_hour: int = 8
@export var minutes_per_real_second: float = 1.0  # Game minutes per real second

var current_day: int = 1
var current_hour: int = 8
var current_minute: int = 0

## Player spawn point
@export var player_spawn: Vector3 = Vector3.ZERO

## Location markers
var location_markers: Dictionary = {}  # location_id -> Marker3D

## Is time passing?
var time_running: bool = true


func _ready() -> void:
	current_hour = starting_hour
	_setup_location_markers()


func _process(delta: float) -> void:
	if time_running:
		_advance_time(delta)


## Advance game time
func _advance_time(delta: float) -> void:
	current_minute += minutes_per_real_second * delta
	
	while current_minute >= 60:
		current_minute -= 60
		current_hour += 1
		
		if current_hour >= 24:
			current_hour = 0
			current_day += 1
			day_changed.emit(current_day)
		
		time_changed.emit(current_hour, int(current_minute))
		_update_lighting()


## Update lighting based on time
func _update_lighting() -> void:
	var sun: DirectionalLight3D = get_node_or_null("Sun")
	if not sun:
		return
	
	# Simple day/night cycle
	var time_factor: float = current_hour / 24.0
	var sun_angle: float = (time_factor - 0.25) * TAU  # Sunrise at 6am
	
	sun.rotation.x = sun_angle
	
	# Adjust light intensity and color
	if current_hour >= 6 and current_hour < 20:
		# Daytime
		sun.light_energy = 1.0
		sun.light_color = Color(1.0, 0.95, 0.9)
	elif current_hour >= 20 or current_hour < 6:
		# Night
		sun.light_energy = 0.3
		sun.light_color = Color(0.4, 0.4, 0.6)


## Set up location markers from child nodes
func _setup_location_markers() -> void:
	for child in get_children():
		if child is Marker3D and child.name.begins_with("Location_"):
			var location_id: String = child.name.replace("Location_", "")
			location_markers[location_id] = child


## Enter a location (building interior, job site, etc.)
func enter_location(location_id: String, scene_path: String) -> void:
	if loaded_locations.has(location_id):
		return  # Already loaded
	
	var scene: PackedScene = load(scene_path)
	if scene:
		var instance: Node3D = scene.instantiate()
		instance.name = "Location_" + location_id
		add_child(instance)
		loaded_locations[location_id] = instance
		
		location_entered.emit(location_id)
		EventBus.location_entered.emit(location_id)


## Exit a location
func exit_location(location_id: String) -> void:
	if not loaded_locations.has(location_id):
		return
	
	var location: Node3D = loaded_locations[location_id]
	location.queue_free()
	loaded_locations.erase(location_id)
	
	location_exited.emit(location_id)
	EventBus.location_exited.emit(location_id)


## Get current time as string
func get_time_string() -> String:
	return "%02d:%02d" % [current_hour, int(current_minute)]


## Get current period (morning, afternoon, evening, night)
func get_time_period() -> String:
	if current_hour >= 6 and current_hour < 12:
		return "morning"
	elif current_hour >= 12 and current_hour < 17:
		return "afternoon"
	elif current_hour >= 17 and current_hour < 21:
		return "evening"
	else:
		return "night"


## Check if shops are open (8am - 8pm)
func are_shops_open() -> bool:
	return current_hour >= 8 and current_hour < 20


## Skip to a specific time
func skip_to_time(hour: int, minute: int = 0) -> void:
	current_hour = hour
	current_minute = float(minute)
	time_changed.emit(current_hour, int(current_minute))
	_update_lighting()


## Sleep until morning
func sleep_until_morning() -> void:
	if current_hour >= 22 or current_hour < 6:
		skip_to_time(7, 0)
		current_day += 1
		day_changed.emit(current_day)


## Get marker position for a location
func get_location_position(location_id: String) -> Vector3:
	if location_markers.has(location_id):
		return location_markers[location_id].global_position
	return Vector3.ZERO


## Pause/resume time
func set_time_running(running: bool) -> void:
	time_running = running


## Get save data
func get_save_data() -> Dictionary:
	return {
		"current_day": current_day,
		"current_hour": current_hour,
		"current_minute": current_minute
	}


## Load save data
func load_save_data(data: Dictionary) -> void:
	current_day = data.get("current_day", 1)
	current_hour = data.get("current_hour", 8)
	current_minute = data.get("current_minute", 0.0)
	_update_lighting()
