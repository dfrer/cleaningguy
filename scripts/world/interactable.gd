extends Node3D
class_name Interactable
## Base class for interactable world objects

signal interacted(player: Node)

## Interaction settings
@export var interaction_prompt: String = "Press E to interact"
@export var interaction_distance: float = 2.0
@export var requires_item: String = ""  # Item ID required to interact
@export var one_time_use: bool = false

## State
var has_been_used: bool = false


func _ready() -> void:
	add_to_group("interactable")


## Called when player attempts to interact
func interact(player: Node) -> bool:
	if one_time_use and has_been_used:
		return false
	
	if requires_item != "" and player.has_node("Inventory"):
		var inventory: Node = player.get_node("Inventory")
		if not inventory.has_item(requires_item):
			return false
	
	has_been_used = true
	interacted.emit(player)
	_on_interact(player)
	return true


## Override in child classes
func _on_interact(player: Node) -> void:
	pass


## Get the interaction prompt (can be dynamic)
func get_interaction_prompt() -> String:
	if one_time_use and has_been_used:
		return ""
	return interaction_prompt


## Check if can interact
func can_interact(player: Node) -> bool:
	if one_time_use and has_been_used:
		return false
	
	if requires_item != "" and player.has_node("Inventory"):
		var inventory: Node = player.get_node("Inventory")
		if not inventory.has_item(requires_item):
			return false
	
	return true
