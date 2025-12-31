extends Control
class_name RecipeBookUI
## UI for viewing unlocked recipes

signal closed()
signal recipe_selected(recipe_id: String)

## Reference to recipe manager
var recipe_manager: RecipeManager

## UI elements
@onready var recipe_list: ItemList = $Panel/HSplit/RecipeList
@onready var recipe_details: RichTextLabel = $Panel/HSplit/RecipeDetails
@onready var fill_button: Button = $Panel/HSplit/RecipeDetails/FillButton
@onready var close_button: Button = $Panel/CloseButton

## Currently selected recipe
var selected_recipe_id: String = ""


func _ready() -> void:
	hide()
	
	if recipe_list:
		recipe_list.item_selected.connect(_on_recipe_selected)
	if fill_button:
		fill_button.pressed.connect(_on_fill_pressed)
	if close_button:
		close_button.pressed.connect(_on_close_pressed)


## Open the recipe book
func open(manager: RecipeManager) -> void:
	recipe_manager = manager
	_populate_recipe_list()
	show()


## Close the recipe book
func close() -> void:
	hide()
	closed.emit()


## Populate recipe list
func _populate_recipe_list() -> void:
	if not recipe_list or not recipe_manager:
		return
	
	recipe_list.clear()
	
	var recipes: Array[Dictionary] = recipe_manager.get_all_recipes_for_display()
	
	for recipe in recipes:
		var display_text: String
		
		if recipe["is_unlocked"]:
			display_text = recipe.get("display_name", recipe["recipe_id"])
			if recipe["is_discovered"]:
				display_text += " ★"  # Discovered indicator
		else:
			display_text = "???"
		
		recipe_list.add_item(display_text)
		
		# Store recipe ID in metadata
		var idx: int = recipe_list.item_count - 1
		recipe_list.set_item_metadata(idx, recipe["recipe_id"])
		
		# Dim locked recipes
		if not recipe["is_unlocked"]:
			recipe_list.set_item_custom_fg_color(idx, Color(0.5, 0.5, 0.5))


## Handle recipe selection
func _on_recipe_selected(index: int) -> void:
	selected_recipe_id = recipe_list.get_item_metadata(index)
	_show_recipe_details(selected_recipe_id)


## Show recipe details
func _show_recipe_details(recipe_id: String) -> void:
	if not recipe_details or not recipe_manager:
		return
	
	if not recipe_manager.is_unlocked(recipe_id):
		recipe_details.text = "[center]Recipe Locked[/center]\n\nDiscover this recipe by experimenting!"
		if fill_button:
			fill_button.disabled = true
		return
	
	var recipe: Dictionary = recipe_manager.get_recipe(recipe_id)
	
	var text: String = "[b]%s[/b]\n\n" % recipe.get("display_name", recipe_id)
	text += "%s\n\n" % recipe.get("description", "")
	
	text += "[b]Ingredients:[/b]\n"
	var ingredients: Array[Dictionary] = recipe_manager.get_recipe_ingredients(recipe_id)
	for ing in ingredients:
		text += "• %s: %.0f ml\n" % [ing["display_name"], ing["amount"]]
	
	var result: Dictionary = recipe.get("result", {})
	if not result.is_empty():
		text += "\n[b]Result:[/b]\n"
		text += "• pH: %.1f\n" % result.get("ph", 7.0)
		text += "• Strength: %d%%\n" % result.get("strength", 50)
		
		var props: Array = result.get("properties", [])
		if not props.is_empty():
			text += "• Properties: %s\n" % ", ".join(props)
	
	recipe_details.text = text
	
	if fill_button:
		fill_button.disabled = false


## Fill mixing station with recipe
func _on_fill_pressed() -> void:
	if selected_recipe_id != "":
		recipe_selected.emit(selected_recipe_id)


## Close button pressed
func _on_close_pressed() -> void:
	close()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		close()
