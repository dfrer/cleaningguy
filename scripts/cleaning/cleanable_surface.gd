extends Node3D
class_name CleanableSurface
## Represents a surface that can have stains and be cleaned

signal cleanliness_changed(percent: float)
signal fully_cleaned()
signal surface_damaged(damage_type: String)

## Surface type affects what chemicals are safe to use
@export_enum("glass", "tile", "wood", "metal", "fabric", "carpet", "concrete", "plastic", "porcelain") var surface_type: String = "tile"

## Whether this surface can be damaged by wrong chemicals
@export var can_be_damaged: bool = true

## Damage sensitivity (0 = invincible, 100 = very fragile)
@export var damage_sensitivity: float = 50.0

## Current damage amount (0-100)
var damage_amount: float = 0.0

## Array of stain nodes attached to this surface
var stains: Array[Stain] = []

## Stain scene to instantiate
var stain_scene: PackedScene = null

## Mesh for visual feedback
@onready var mesh: MeshInstance3D = get_parent() as MeshInstance3D if get_parent() is MeshInstance3D else null


func _ready() -> void:
	# Create stain scene dynamically if needed
	_setup_stain_scene()
	
	# Connect to existing stains
	for child in get_children():
		if child is Stain:
			_register_stain(child)


## Set up the stain scene for spawning
func _setup_stain_scene() -> void:
	# We'll create stains programmatically instead of loading a scene
	pass


## Add a new stain to this surface
func add_stain(stain_type: String, local_position: Vector3, stain_intensity: float = 1.0) -> Stain:
	var stain: Stain = Stain.new()
	stain.stain_type_id = stain_type
	stain.intensity = stain_intensity
	stain.position = local_position
	stain.name = "Stain_" + stain_type + "_" + str(stains.size())
	
	# Create visual decal for the stain
	var decal: Decal = Decal.new()
	decal.name = "Decal"
	decal.size = Vector3(0.3, 0.1, 0.3)  # Width, height (projection depth), depth
	decal.cull_mask = 1
	stain.add_child(decal)
	
	add_child(stain)
	_register_stain(stain)
	
	cleanliness_changed.emit(get_cleanliness())
	
	return stain


## Register a stain and connect its signals
func _register_stain(stain: Stain) -> void:
	if stain not in stains:
		stains.append(stain)
		stain.cleaned.connect(_on_stain_cleaned.bind(stain))
		stain.intensity_changed.connect(_on_stain_intensity_changed)


## Remove a stain from tracking
func remove_stain(stain: Stain) -> void:
	if stain in stains:
		stains.erase(stain)
		if is_instance_valid(stain):
			stain.queue_free()
		
		cleanliness_changed.emit(get_cleanliness())
		
		if stains.is_empty():
			fully_cleaned.emit()


## Calculate overall cleanliness (0-100%)
func get_cleanliness() -> float:
	if stains.is_empty():
		return 100.0
	
	var total_stain: float = 0.0
	for stain in stains:
		if is_instance_valid(stain):
			total_stain += stain.intensity
	
	# Cleanliness is inverse of stain coverage
	var max_stain: float = float(stains.size())
	var stain_percent: float = (total_stain / max_stain) * 100.0
	return 100.0 - stain_percent


## Get stain at the given position (for raycast hits)
func get_stain_at_position(local_pos: Vector3, radius: float = 0.2) -> Stain:
	var closest_stain: Stain = null
	var closest_distance: float = radius
	
	for stain in stains:
		if is_instance_valid(stain):
			var distance: float = stain.position.distance_to(local_pos)
			if distance < closest_distance:
				closest_distance = distance
				closest_stain = stain
	
	return closest_stain


## Apply cleaning to stains at a position
func apply_cleaning_at_position(local_pos: Vector3, effectiveness: float, radius: float, delta: float) -> Array[Stain]:
	var cleaned_stains: Array[Stain] = []
	
	for stain in stains:
		if is_instance_valid(stain):
			var distance: float = stain.position.distance_to(local_pos)
			if distance <= radius:
				# Effectiveness falls off with distance
				var distance_factor: float = 1.0 - (distance / radius)
				var actual_effectiveness: float = effectiveness * distance_factor
				stain.apply_cleaning(actual_effectiveness, delta)
				cleaned_stains.append(stain)
	
	return cleaned_stains


## Check if a chemical is safe for this surface
func is_chemical_safe(chemical_properties: Dictionary) -> bool:
	if not can_be_damaged:
		return true
	
	var ph: float = chemical_properties.get("ph", 7.0)
	var properties: Array = chemical_properties.get("properties", [])
	
	# Check surface-specific dangers
	match surface_type:
		"marble", "stone":
			# Acids damage marble
			if ph < 5.0:
				return false
		"wood":
			# Strong bases damage wood finish
			if ph > 11.0:
				return false
		"fabric", "carpet":
			# Bleach damages colors
			if "bleach" in properties or "whitener" in properties:
				return false
		"glass":
			# Abrasives scratch glass
			if "abrasive" in properties:
				return false
		"metal":
			# Acids corrode metal
			if ph < 4.0:
				return false
	
	return true


## Damage the surface (wrong chemical used)
func damage_surface(damage_type: String, amount: float = 10.0) -> void:
	if not can_be_damaged:
		return
	
	var actual_damage: float = amount * (damage_sensitivity / 100.0)
	damage_amount = min(100.0, damage_amount + actual_damage)
	
	surface_damaged.emit(damage_type)
	
	# Visual feedback - could tint the mesh
	if mesh and mesh.material_override:
		var mat: Material = mesh.material_override
		# TODO: Apply damage visual


## Get surface info for UI
func get_surface_info() -> Dictionary:
	return {
		"surface_type": surface_type,
		"cleanliness": get_cleanliness(),
		"stain_count": stains.size(),
		"damage": damage_amount,
		"can_be_damaged": can_be_damaged
	}


## Called when a stain is fully cleaned
func _on_stain_cleaned(stain: Stain) -> void:
	remove_stain(stain)


## Called when stain intensity changes
func _on_stain_intensity_changed(_new_intensity: float) -> void:
	cleanliness_changed.emit(get_cleanliness())
