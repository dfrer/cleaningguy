extends Node3D
class_name Location
## Base class for all game locations (buildings, job sites, etc.)

signal entered()
signal exited()

## Location identifier
@export var location_id: String = ""

## Display name
@export var display_name: String = "Location"

## Location type
@export_enum("home", "shop", "job_residential", "job_commercial", "exterior") var location_type: String = "exterior"

## Entry/exit points
@onready var entry_point: Marker3D = $EntryPoint if has_node("EntryPoint") else null
@onready var exit_point: Marker3D = $ExitPoint if has_node("ExitPoint") else null

## Is this location currently active?
var is_active: bool = false


func _ready() -> void:
	_setup_location()


## Override in child classes to set up location-specific logic
func _setup_location() -> void:
	pass


## Called when player enters this location
func on_enter(player: Node) -> void:
	is_active = true
	entered.emit()


## Called when player exits this location
func on_exit(player: Node) -> void:
	is_active = false
	exited.emit()


## Get the entry position
func get_entry_position() -> Vector3:
	if entry_point:
		return entry_point.global_position
	return global_position


## Get the exit position
func get_exit_position() -> Vector3:
	if exit_point:
		return exit_point.global_position
	return global_position


## Get location info for UI
func get_location_info() -> Dictionary:
	return {
		"location_id": location_id,
		"display_name": display_name,
		"location_type": location_type
	}
