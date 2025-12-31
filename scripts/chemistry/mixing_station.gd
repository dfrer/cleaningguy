extends Node3D
class_name MixingStation
## Physical mixing station in the world
## Players interact with this to access crafting UI

signal station_opened()
signal station_closed()
signal mixture_created(chemical: Chemical)

## Reference to recipe manager
var recipe_manager: RecipeManager

## Currently open UI
var crafting_ui: Control = null

## Mixing slots (ingredients added)
var mixing_slots: Array[Dictionary] = []
const MAX_SLOTS: int = 5

## Result preview
var preview_chemical: Chemical = null


func _ready() -> void:
	# Create recipe manager instance
	recipe_manager = RecipeManager.new()
	add_child(recipe_manager)


## Called when player interacts with station
func interact(player: Node) -> void:
	open_station(player)


## Get interaction prompt
func get_interaction_prompt() -> String:
	return "Press E to use Mixing Station"


## Open the mixing station
func open_station(player: Node = null) -> void:
	station_opened.emit()
	EventBus.ui_opened.emit("mixing_station")
	
	# TODO: Open crafting UI
	# For now, just emit signals


## Close the mixing station
func close_station() -> void:
	station_closed.emit()
	EventBus.ui_closed.emit("mixing_station")
	clear_slots()


## Add ingredient to mixing slot
func add_ingredient(ingredient_id: String, amount: float) -> bool:
	if mixing_slots.size() >= MAX_SLOTS:
		return false
	
	# Check if ingredient already in a slot
	for slot in mixing_slots:
		if slot["id"] == ingredient_id:
			slot["amount"] += amount
			_update_preview()
			return true
	
	# Add new slot
	mixing_slots.append({
		"id": ingredient_id,
		"amount": amount
	})
	
	_update_preview()
	return true


## Remove ingredient from slot
func remove_ingredient(slot_index: int) -> void:
	if slot_index >= 0 and slot_index < mixing_slots.size():
		mixing_slots.remove_at(slot_index)
		_update_preview()


## Set ingredient amount in slot
func set_ingredient_amount(slot_index: int, amount: float) -> void:
	if slot_index >= 0 and slot_index < mixing_slots.size():
		mixing_slots[slot_index]["amount"] = amount
		_update_preview()


## Clear all mixing slots
func clear_slots() -> void:
	mixing_slots.clear()
	preview_chemical = null


## Update the preview based on current slots
func _update_preview() -> void:
	if mixing_slots.is_empty():
		preview_chemical = null
		return
	
	# Create typed array for mixer
	var typed_slots: Array[Dictionary] = []
	for slot in mixing_slots:
		typed_slots.append(slot)
	
	var result: Dictionary = ChemistryMixer.mix_ingredients(typed_slots)
	preview_chemical = result.get("chemical")


## Perform the mix
func mix() -> Dictionary:
	if mixing_slots.is_empty():
		return {"success": false, "message": "No ingredients to mix"}
	
	# Create typed array for mixer
	var typed_slots: Array[Dictionary] = []
	for slot in mixing_slots:
		typed_slots.append(slot)
	
	var result: Dictionary = ChemistryMixer.mix_ingredients(typed_slots)
	
	if result["result"] == ChemistryMixer.MixResult.DANGEROUS:
		# Don't create the mixture
		EventBus.dangerous_mix_attempted.emit()
		return {"success": false, "message": result["message"]}
	
	var chemical: Chemical = result.get("chemical")
	if chemical:
		# Check for recipe discovery
		if chemical.matched_recipe_id != "" and recipe_manager:
			recipe_manager.discover_recipe(chemical.matched_recipe_id)
		
		mixture_created.emit(chemical)
		clear_slots()
		
		return {
			"success": true,
			"chemical": chemical,
			"message": result["message"]
		}
	
	return {"success": false, "message": "Failed to create mixture"}


## Get the current preview
func get_preview() -> Chemical:
	return preview_chemical


## Get current slots
func get_slots() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in mixing_slots:
		var ing_data: Dictionary = DataManager.get_ingredient(slot["id"])
		result.append({
			"id": slot["id"],
			"amount": slot["amount"],
			"display_name": ing_data.get("display_name", slot["id"])
		})
	return result


## Quick-fill from recipe
func fill_from_recipe(recipe_id: String) -> bool:
	if not recipe_manager:
		return false
	
	var ingredients: Array[Dictionary] = recipe_manager.get_recipe_ingredients(recipe_id)
	if ingredients.is_empty():
		return false
	
	clear_slots()
	
	for ing in ingredients:
		mixing_slots.append({
			"id": ing["id"],
			"amount": ing["amount"]
		})
	
	_update_preview()
	return true
