extends Resource
class_name ToolBase
## Base class for all cleaning tools
## Provides common functionality for tool usage

signal durability_changed(current: int, max_durability: int)
signal tool_broken()

@export var tool_id: String = ""
@export var display_name: String = ""
@export var tool_type: String = "generic"  # cloth, sponge, brush, scraper, container, machine
@export var max_durability: int = 100
@export var absorbency: int = 50
@export var stiffness: int = 50

var current_durability: int = 100
var effectiveness_multipliers: Dictionary = {}


func _init(data: Dictionary = {}) -> void:
	if not data.is_empty():
		load_from_data(data)


func load_from_data(data: Dictionary) -> void:
	tool_id = data.get("tool_id", "")
	display_name = data.get("display_name", "Unknown Tool")
	tool_type = data.get("tool_type", "generic")
	max_durability = data.get("durability", 100)
	current_durability = max_durability
	absorbency = data.get("absorbency", 50)
	stiffness = data.get("stiffness", 50)
	effectiveness_multipliers = data.get("effectiveness", {})


## Called when tool is used for cleaning
func use(target_stain_type: String, chemical_strength: float = 0.0) -> float:
	if current_durability <= 0:
		return 0.0
	
	# Calculate base effectiveness
	var effectiveness := 1.0
	
	# Apply stain-specific multiplier
	if effectiveness_multipliers.has(target_stain_type):
		effectiveness *= effectiveness_multipliers[target_stain_type]
	
	# Apply chemical synergy (tools with high absorbency benefit more from chemicals)
	if chemical_strength > 0:
		var absorbency_bonus := absorbency / 100.0 * 0.5
		effectiveness += absorbency_bonus * (chemical_strength / 100.0)
	
	# Reduce durability
	reduce_durability(1)
	
	return effectiveness


## Get effectiveness multiplier for a specific stain type
func get_effectiveness(stain_type: String) -> float:
	return effectiveness_multipliers.get(stain_type, 1.0)


## Reduce durability by amount
func reduce_durability(amount: int) -> void:
	current_durability = max(0, current_durability - amount)
	durability_changed.emit(current_durability, max_durability)
	
	if current_durability <= 0:
		tool_broken.emit()


## Restore durability (repair)
func repair(amount: int) -> void:
	current_durability = min(max_durability, current_durability + amount)
	durability_changed.emit(current_durability, max_durability)


## Get durability as percentage
func get_durability_percent() -> float:
	return float(current_durability) / float(max_durability) * 100.0


## Check if tool is broken
func is_broken() -> bool:
	return current_durability <= 0


## Get tool properties dictionary for cleaning calculator
func get_properties() -> Dictionary:
	return {
		"tool_id": tool_id,
		"tool_type": tool_type,
		"absorbency": absorbency,
		"stiffness": stiffness,
		"durability_percent": get_durability_percent()
	}
