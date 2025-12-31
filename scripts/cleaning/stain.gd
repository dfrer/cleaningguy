extends Node3D
class_name Stain
## Individual stain on a cleanable surface
## Tracks stain type, intensity, and cleaning progress

signal intensity_changed(new_intensity: float)
signal cleaned()

## Stain type ID from materials.json
@export var stain_type_id: String = "dust"

## Current intensity (0.0 = clean, 1.0 = full stain)
@export_range(0.0, 1.0) var intensity: float = 1.0:
	set(value):
		var old_intensity: float = intensity
		intensity = clamp(value, 0.0, 1.0)
		if intensity != old_intensity:
			intensity_changed.emit(intensity)
			_update_visual()
			if intensity <= 0.0:
				cleaned.emit()

## Layer depth affects how hard it is to clean
@export_enum("surface", "embedded", "stained") var layer_depth: String = "surface"

## Age in game-time seconds (older stains may be harder)
var age: float = 0.0

## Cached stain properties from materials.json
var stain_properties: Dictionary = {}

## Visual nodes
@onready var decal: Decal = $Decal if has_node("Decal") else null


func _ready() -> void:
	_load_stain_properties()
	_update_visual()


func _process(delta: float) -> void:
	# Age the stain over time
	age += delta


## Load properties from materials.json
func _load_stain_properties() -> void:
	stain_properties = DataManager.get_material(stain_type_id)
	if stain_properties.is_empty():
		push_warning("[Stain] Unknown stain type: " + stain_type_id)
		stain_properties = {
			"solubility": "water",
			"adhesion": 50,
			"layer_depth": "surface",
			"ph": 7,
			"difficulty": 1
		}
	
	# Set layer depth from properties if not overridden
	if stain_properties.has("layer_depth"):
		layer_depth = stain_properties["layer_depth"]


## Apply cleaning action to this stain
## Returns the amount of intensity reduced
func apply_cleaning(effectiveness: float, delta_time: float) -> float:
	if intensity <= 0:
		return 0.0
	
	# Calculate intensity reduction based on effectiveness and time
	var base_reduction: float = effectiveness * delta_time * 0.5
	
	# Layer depth affects cleaning speed
	var depth_multiplier: float = 1.0
	match layer_depth:
		"surface":
			depth_multiplier = 1.0
		"embedded":
			depth_multiplier = 0.5
		"stained":
			depth_multiplier = 0.25
	
	# Adhesion resists cleaning
	var adhesion: int = stain_properties.get("adhesion", 50)
	var adhesion_resistance: float = 1.0 - (adhesion / 200.0)  # 0.5 to 1.0
	
	var actual_reduction: float = base_reduction * depth_multiplier * adhesion_resistance
	
	# Apply the reduction
	var old_intensity: float = intensity
	intensity = max(0.0, intensity - actual_reduction)
	
	return old_intensity - intensity


## Get stain properties for cleaning calculation
func get_stain_properties() -> Dictionary:
	return {
		"stain_type_id": stain_type_id,
		"intensity": intensity,
		"layer_depth": layer_depth,
		"age": age,
		"solubility": stain_properties.get("solubility", "water"),
		"adhesion": stain_properties.get("adhesion", 50),
		"ph": stain_properties.get("ph", 7),
		"heat_response": stain_properties.get("heat_response", "neutral"),
		"requires": stain_properties.get("requires", ""),
		"difficulty": stain_properties.get("difficulty", 1)
	}


## Update visual representation based on intensity
func _update_visual() -> void:
	if decal:
		# Fade decal based on intensity
		var color: Color = decal.modulate
		color.a = intensity
		decal.modulate = color
	
	# Also update shader if present
	var mesh: MeshInstance3D = get_node_or_null("MeshInstance3D")
	if mesh and mesh.material_override:
		var mat: ShaderMaterial = mesh.material_override as ShaderMaterial
		if mat:
			mat.set_shader_parameter("intensity", intensity)


## Get the stain color from properties
func get_stain_color() -> Color:
	var color_string: String = stain_properties.get("color", "#808080")
	return Color.from_string(color_string, Color.GRAY)


## Check if stain is fully cleaned
func is_cleaned() -> bool:
	return intensity <= 0.0


## Get difficulty rating (1-5 stars)
func get_difficulty() -> int:
	return stain_properties.get("difficulty", 1)
