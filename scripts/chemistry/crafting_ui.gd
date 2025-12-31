extends Control
class_name CraftingUI
## UI for the chemistry crafting system

signal closed()
signal ingredient_selected(ingredient_id: String)
signal mix_requested()

## Reference to mixing station
var mixing_station: MixingStation

## UI elements
@onready var ingredient_grid: GridContainer = $Panel/MarginContainer/VBox/IngredientGrid
@onready var slot_container: HBoxContainer = $Panel/MarginContainer/VBox/SlotContainer
@onready var preview_panel: Panel = $Panel/MarginContainer/VBox/PreviewPanel
@onready var preview_label: Label = $Panel/MarginContainer/VBox/PreviewPanel/Label
@onready var mix_button: Button = $Panel/MarginContainer/VBox/ButtonRow/MixButton
@onready var clear_button: Button = $Panel/MarginContainer/VBox/ButtonRow/ClearButton
@onready var close_button: Button = $Panel/MarginContainer/VBox/ButtonRow/CloseButton
@onready var warning_label: Label = $Panel/MarginContainer/VBox/WarningLabel

## Available ingredients from player inventory
var available_ingredients: Array[Dictionary] = []


func _ready() -> void:
	hide()
	
	if mix_button:
		mix_button.pressed.connect(_on_mix_pressed)
	if clear_button:
		clear_button.pressed.connect(_on_clear_pressed)
	if close_button:
		close_button.pressed.connect(_on_close_pressed)


## Open the crafting UI
func open(station: MixingStation) -> void:
	mixing_station = station
	_load_available_ingredients()
	_populate_ingredient_grid()
	_update_slots()
	_update_preview()
	show()


## Close the crafting UI
func close() -> void:
	hide()
	mixing_station = null
	closed.emit()


## Load ingredients from player inventory
func _load_available_ingredients() -> void:
	available_ingredients.clear()
	
	var player: Node = get_tree().get_first_node_in_group("player")
	if not player or not player.has_node("Inventory"):
		# Load all ingredients from data for testing
		var all_ingredients: Dictionary = DataManager.get_all_data("ingredients")
		for ing_id in all_ingredients:
			if ing_id.begins_with("_"):
				continue
			var ing: Dictionary = all_ingredients[ing_id].duplicate()
			ing["id"] = ing_id
			ing["available_amount"] = 100.0  # Test amount
			available_ingredients.append(ing)
		return
	
	var inventory: Node = player.get_node("Inventory")
	
	# Get all ingredient items from inventory
	var items: Array[Dictionary] = inventory.get_all_items()
	for item in items:
		var item_data: Dictionary = DataManager.get_item(item["item_id"])
		if item_data.get("item_type") == "ingredient":
			var ing_id: String = item_data.get("ingredient_id", item["item_id"])
			var ing_data: Dictionary = DataManager.get_ingredient(ing_id)
			if not ing_data.is_empty():
				ing_data["id"] = ing_id
				ing_data["available_amount"] = item["quantity"]
				available_ingredients.append(ing_data)


## Populate the ingredient selection grid
func _populate_ingredient_grid() -> void:
	if not ingredient_grid:
		return
	
	# Clear existing children
	for child in ingredient_grid.get_children():
		child.queue_free()
	
	# Add buttons for each ingredient
	for ing in available_ingredients:
		var btn: Button = Button.new()
		btn.text = ing.get("display_name", ing["id"])
		btn.tooltip_text = ing.get("description", "")
		btn.custom_minimum_size = Vector2(120, 40)
		btn.pressed.connect(_on_ingredient_button_pressed.bind(ing["id"]))
		ingredient_grid.add_child(btn)


## Update slot display
func _update_slots() -> void:
	if not slot_container or not mixing_station:
		return
	
	# Clear existing slot displays
	for child in slot_container.get_children():
		child.queue_free()
	
	var slots: Array[Dictionary] = mixing_station.get_slots()
	
	for i in slots.size():
		var slot: Dictionary = slots[i]
		var slot_panel: Panel = Panel.new()
		slot_panel.custom_minimum_size = Vector2(100, 80)
		
		var vbox: VBoxContainer = VBoxContainer.new()
		slot_panel.add_child(vbox)
		
		var name_label: Label = Label.new()
		name_label.text = slot.get("display_name", slot["id"])
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(name_label)
		
		var amount_label: Label = Label.new()
		amount_label.text = "%.0f ml" % slot["amount"]
		amount_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(amount_label)
		
		var remove_btn: Button = Button.new()
		remove_btn.text = "X"
		remove_btn.pressed.connect(_on_remove_slot_pressed.bind(i))
		vbox.add_child(remove_btn)
		
		slot_container.add_child(slot_panel)


## Update preview display
func _update_preview() -> void:
	if not preview_label or not mixing_station:
		return
	
	var preview: Chemical = mixing_station.get_preview()
	
	if preview:
		preview_label.text = preview.get_description()
	else:
		preview_label.text = "Add ingredients to see preview"
	
	# Update warning
	if warning_label:
		warning_label.text = ""
		if preview and preview.danger_level >= 5:
			warning_label.text = "⚠️ High danger level!"


## Add ingredient to mixer
func _on_ingredient_button_pressed(ingredient_id: String) -> void:
	if mixing_station:
		mixing_station.add_ingredient(ingredient_id, 50.0)  # Default 50ml
		_update_slots()
		_update_preview()


## Remove slot from mixer
func _on_remove_slot_pressed(slot_index: int) -> void:
	if mixing_station:
		mixing_station.remove_ingredient(slot_index)
		_update_slots()
		_update_preview()


## Mix button pressed
func _on_mix_pressed() -> void:
	if not mixing_station:
		return
	
	var result: Dictionary = mixing_station.mix()
	
	if result["success"]:
		# TODO: Add chemical to player inventory
		_update_slots()
		_update_preview()
		
		if warning_label:
			warning_label.text = result["message"]
	else:
		if warning_label:
			warning_label.text = result["message"]


## Clear button pressed
func _on_clear_pressed() -> void:
	if mixing_station:
		mixing_station.clear_slots()
		_update_slots()
		_update_preview()


## Close button pressed
func _on_close_pressed() -> void:
	close()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		close()
