extends Node
class_name PlayerStats
## Manages player energy and stat modifiers

signal energy_changed(current: float, max_energy: float)
signal energy_depleted()
signal stat_changed(stat_name: String, new_value: float)

# Energy settings
@export var max_energy: float = 100.0
@export var energy_drain_rate: float = 1.0  # Per second while working
@export var rest_restore_rate: float = 10.0  # Per second while resting

var current_energy: float = 100.0
var is_working: bool = false
var is_resting: bool = false

# Stat modifiers from skills/upgrades
var stat_modifiers: Dictionary = {
	"energy_drain": 1.0,
	"cleaning_speed": 1.0,
	"chemical_consumption": 1.0,
	"tool_durability": 1.0,
	"pay_multiplier": 1.0,
	"reputation_gain": 1.0
}


func _ready() -> void:
	current_energy = max_energy


func _process(delta: float) -> void:
	if is_working:
		drain_energy(energy_drain_rate * stat_modifiers["energy_drain"] * delta)
	elif is_resting:
		restore_energy(rest_restore_rate * delta)


## Drain energy by amount
func drain_energy(amount: float) -> void:
	var old_energy := current_energy
	current_energy = max(0.0, current_energy - amount)
	
	if current_energy != old_energy:
		energy_changed.emit(current_energy, max_energy)
	
	if current_energy <= 0 and old_energy > 0:
		energy_depleted.emit()


## Restore energy by amount
func restore_energy(amount: float) -> void:
	var old_energy := current_energy
	current_energy = min(max_energy, current_energy + amount)
	
	if current_energy != old_energy:
		energy_changed.emit(current_energy, max_energy)


## Full restore (sleep, food item)
func full_restore() -> void:
	current_energy = max_energy
	energy_changed.emit(current_energy, max_energy)


## Start working (drains energy)
func start_working() -> void:
	is_working = true
	is_resting = false


## Stop working
func stop_working() -> void:
	is_working = false


## Start resting (restores energy)
func start_resting() -> void:
	is_resting = true
	is_working = false


## Stop resting
func stop_resting() -> void:
	is_resting = false


## Get energy as percentage
func get_energy_percent() -> float:
	return (current_energy / max_energy) * 100.0


## Check if player has enough energy
func has_energy(amount: float = 1.0) -> bool:
	return current_energy >= amount


## Upgrade max energy
func upgrade_max_energy(additional: float) -> void:
	max_energy += additional
	energy_changed.emit(current_energy, max_energy)


## Set a stat modifier
func set_modifier(stat_name: String, value: float) -> void:
	if stat_modifiers.has(stat_name):
		stat_modifiers[stat_name] = value
		stat_changed.emit(stat_name, value)


## Get a stat modifier
func get_modifier(stat_name: String) -> float:
	return stat_modifiers.get(stat_name, 1.0)


## Apply skill effects to modifiers
func apply_skill_effects(effects: Dictionary) -> void:
	for stat_name in effects:
		if stat_modifiers.has(stat_name):
			# Multiply or set depending on effect type
			if typeof(effects[stat_name]) == TYPE_FLOAT:
				stat_modifiers[stat_name] = effects[stat_name]
				stat_changed.emit(stat_name, effects[stat_name])


## Get all stats for save/load
func get_save_data() -> Dictionary:
	return {
		"current_energy": current_energy,
		"max_energy": max_energy,
		"stat_modifiers": stat_modifiers.duplicate()
	}


## Load stats from save data
func load_save_data(data: Dictionary) -> void:
	current_energy = data.get("current_energy", max_energy)
	max_energy = data.get("max_energy", 100.0)
	stat_modifiers = data.get("stat_modifiers", stat_modifiers)
	energy_changed.emit(current_energy, max_energy)
