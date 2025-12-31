extends Node
class_name CleaningInteraction
## Handles the interaction between player tool use and stains on surfaces
## Manages the cleaning process and provides feedback

signal cleaning_started(surface: CleanableSurface, stain: Stain)
signal cleaning_progress(effectiveness: float, stain_intensity: float)
signal cleaning_completed(stain: Stain, xp_earned: int)
signal surface_damaged(surface: CleanableSurface, damage_type: String)

## Reference to player for getting tool/chemical info
var player: Node = null

## Currently targeted surface
var current_surface: CleanableSurface = null

## Currently targeted stain
var current_stain: Stain = null

## Is player actively cleaning?
var is_cleaning: bool = false

## Cleaning radius for tool effect
var cleaning_radius: float = 0.2

## Time spent cleaning current stain
var cleaning_time: float = 0.0


func _ready() -> void:
	# Find player in scene
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")


func _process(delta: float) -> void:
	if is_cleaning and current_surface and current_stain:
		_process_cleaning(delta)


## Start cleaning at a position on a surface
func start_cleaning(surface: CleanableSurface, hit_position: Vector3) -> void:
	current_surface = surface
	
	# Find stain at position
	var local_pos: Vector3 = surface.to_local(hit_position)
	current_stain = surface.get_stain_at_position(local_pos, cleaning_radius)
	
	if current_stain:
		is_cleaning = true
		cleaning_time = 0.0
		cleaning_started.emit(surface, current_stain)
		
		# Notify player stats to start energy drain
		if player and player.has_node("PlayerStats"):
			player.get_node("PlayerStats").start_working()


## Stop cleaning
func stop_cleaning() -> void:
	if is_cleaning:
		is_cleaning = false
		
		# Stop energy drain
		if player and player.has_node("PlayerStats"):
			player.get_node("PlayerStats").stop_working()
	
	current_surface = null
	current_stain = null
	cleaning_time = 0.0


## Process the actual cleaning each frame
func _process_cleaning(delta: float) -> void:
	if not is_instance_valid(current_stain) or not is_instance_valid(current_surface):
		stop_cleaning()
		return
	
	cleaning_time += delta
	
	# Get player's equipped tool and chemical
	var tool_props: Dictionary = _get_tool_properties()
	var chemical_props: Dictionary = _get_chemical_properties()
	var skill_bonuses: Dictionary = _get_skill_bonuses()
	
	# Get stain properties
	var stain_props: Dictionary = current_stain.get_stain_properties()
	
	# Calculate effectiveness
	var effectiveness: float = CleaningCalculator.calculate_effectiveness(
		stain_props,
		chemical_props,
		tool_props,
		skill_bonuses
	)
	
	# Check for surface damage risk
	var damage_risk: float = CleaningCalculator.calculate_damage_risk(
		current_surface.surface_type,
		chemical_props,
		tool_props
	)
	
	# Random chance of damage
	if damage_risk > 0 and randf() < damage_risk * delta * 0.1:
		_apply_surface_damage()
	
	# Apply cleaning
	var intensity_reduced: float = current_stain.apply_cleaning(effectiveness, delta)
	
	# Consume chemical
	_consume_chemical(delta)
	
	# Reduce tool durability
	_reduce_tool_durability(delta)
	
	# Emit progress
	cleaning_progress.emit(effectiveness, current_stain.intensity)
	
	# Check if stain is fully cleaned
	if current_stain.is_cleaned():
		_on_stain_cleaned()


## Get tool properties from player's equipped tool
func _get_tool_properties() -> Dictionary:
	if not player:
		return {}
	
	var tool_holder: Node = player.get_node_or_null("Head/ToolHolder")
	if tool_holder and tool_holder.has_method("get_tool_properties"):
		return tool_holder.get_tool_properties()
	
	return {
		"tool_type": "generic",
		"absorbency": 50,
		"stiffness": 50,
		"effectiveness": {}
	}


## Get chemical properties from player's container
func _get_chemical_properties() -> Dictionary:
	# For now, return default water properties
	# TODO: Get from actual equipped container
	return {
		"ph": 7.0,
		"solvent_type": "water",
		"strength": 30,
		"properties": ["surfactant"]
	}


## Get skill bonuses from player's skill system
func _get_skill_bonuses() -> Dictionary:
	if not player:
		return {}
	
	var skills: Node = player.get_node_or_null("PlayerSkills")
	if skills:
		return {
			"cleaning_speed": skills.get_skill_bonus("cleaning_speed")
		}
	
	return {}


## Consume chemical from container
func _consume_chemical(delta: float) -> void:
	# TODO: Get actual container and consume
	pass


## Reduce tool durability
func _reduce_tool_durability(delta: float) -> void:
	# TODO: Get tool and reduce durability
	pass


## Apply surface damage
func _apply_surface_damage() -> void:
	if current_surface and current_surface.can_be_damaged:
		var damage_type: String = "chemical"
		current_surface.damage_surface(damage_type, 5.0)
		surface_damaged.emit(current_surface, damage_type)


## Called when a stain is fully cleaned
func _on_stain_cleaned() -> void:
	if not current_stain:
		return
	
	# Calculate XP based on difficulty
	var difficulty: int = current_stain.get_difficulty()
	var base_xp: int = difficulty * 10
	var time_bonus: int = max(0, 30 - int(cleaning_time)) # Bonus for fast cleaning
	var total_xp: int = base_xp + time_bonus
	
	# Award XP
	if player and player.has_node("PlayerSkills"):
		var skills: Node = player.get_node("PlayerSkills")
		skills.add_xp("efficiency", total_xp)
	
	cleaning_completed.emit(current_stain, total_xp)
	
	# Stop cleaning this stain
	stop_cleaning()


## Get a hint for the current cleaning situation
func get_cleaning_hint() -> String:
	if not current_stain:
		return ""
	
	var stain_props: Dictionary = current_stain.get_stain_properties()
	var tool_props: Dictionary = _get_tool_properties()
	var chemical_props: Dictionary = _get_chemical_properties()
	var skill_bonuses: Dictionary = _get_skill_bonuses()
	
	var effectiveness: float = CleaningCalculator.calculate_effectiveness(
		stain_props,
		chemical_props,
		tool_props,
		skill_bonuses
	)
	
	return CleaningCalculator.get_cleaning_hint(stain_props, effectiveness)
