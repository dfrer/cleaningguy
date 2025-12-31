extends Node3D
class_name ChemicalContainer
## Manages chemical storage and application for spray bottles, buckets, etc.

signal chemical_applied(amount: float, properties: Dictionary)
signal chemical_changed(chemical_id: String)
signal container_empty()
signal container_refilled(amount: float)

@export var container_type: String = "spray_bottle"  # spray_bottle, bucket
@export var max_capacity: float = 500.0  # ml
@export var spray_rate: float = 5.0  # ml per use

var current_amount: float = 0.0
var contained_chemical: Dictionary = {}  # Chemical properties
var chemical_id: String = ""


func _ready() -> void:
	pass


## Fill container with a chemical
func fill(new_chemical_id: String, amount: float) -> void:
	# Load chemical data
	var chemical_data: Dictionary = DataManager.get_ingredient(new_chemical_id)
	if chemical_data.is_empty():
		# Try loading from recipes
		chemical_data = DataManager.get_recipe(new_chemical_id)
		if chemical_data.has("result"):
			chemical_data = chemical_data["result"]
	
	if chemical_data.is_empty():
		push_warning("[ChemicalContainer] Unknown chemical: " + new_chemical_id)
		return
	
	# If different chemical, replace entirely
	if new_chemical_id != chemical_id and current_amount > 0:
		empty()
	
	chemical_id = new_chemical_id
	contained_chemical = chemical_data
	current_amount = min(current_amount + amount, max_capacity)
	
	chemical_changed.emit(chemical_id)
	container_refilled.emit(current_amount)


## Empty the container
func empty() -> void:
	current_amount = 0.0
	chemical_id = ""
	contained_chemical = {}
	container_empty.emit()


## Apply chemical to a surface, returns amount applied
func apply_to_surface() -> Dictionary:
	if current_amount <= 0 or contained_chemical.is_empty():
		container_empty.emit()
		return {}
	
	# Calculate apply amount based on container type
	var apply_amount: float = spray_rate
	if container_type == "bucket":
		apply_amount = 50.0  # Buckets apply more
	
	apply_amount = min(apply_amount, current_amount)
	current_amount -= apply_amount
	
	# Build properties to return
	var properties: Dictionary = {
		"chemical_id": chemical_id,
		"amount": apply_amount,
		"ph": contained_chemical.get("ph", contained_chemical.get("ph_contribution", 7.0)),
		"strength": contained_chemical.get("strength", 50),
		"solvent_type": contained_chemical.get("solvent_type", "water"),
		"properties": contained_chemical.get("properties", [])
	}
	
	chemical_applied.emit(apply_amount, properties)
	
	if current_amount <= 0:
		container_empty.emit()
	
	return properties


## Refill with water (free)
func refill_water() -> void:
	fill("water", max_capacity)


## Get remaining amount
func get_remaining() -> float:
	return current_amount


## Get fill percentage
func get_fill_percent() -> float:
	return (current_amount / max_capacity) * 100.0


## Check if empty
func is_empty() -> bool:
	return current_amount <= 0


## Get chemical properties for cleaning calculation
func get_chemical_properties() -> Dictionary:
	if contained_chemical.is_empty():
		return {}
	
	return {
		"chemical_id": chemical_id,
		"ph": contained_chemical.get("ph", contained_chemical.get("ph_contribution", 7.0)),
		"strength": contained_chemical.get("strength", 50),
		"solvent_type": contained_chemical.get("solvent_type", "water"),
		"has_surfactant": "surfactant" in contained_chemical.get("properties", []),
		"has_enzyme": "enzyme" in contained_chemical.get("properties", []),
		"has_abrasive": "abrasive" in contained_chemical.get("properties", []),
		"has_bleach": "mold_killer" in contained_chemical.get("properties", []) or "bleach" in chemical_id
	}


## Get display info for UI
func get_display_info() -> Dictionary:
	return {
		"container_type": container_type,
		"chemical_name": contained_chemical.get("display_name", "Empty"),
		"amount": current_amount,
		"max_capacity": max_capacity,
		"fill_percent": get_fill_percent()
	}
