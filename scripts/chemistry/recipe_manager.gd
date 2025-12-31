extends Node
class_name RecipeManager
## Manages recipe discovery, matching, and unlocking

signal recipe_discovered(recipe_id: String)
signal recipe_unlocked(recipe_id: String)

## All recipes data from JSON
var recipes_data: Dictionary = {}

## IDs of discovered recipes (player found by mixing)
var discovered_recipes: Array[String] = []

## IDs of unlocked recipes (available to view/use)
var unlocked_recipes: Array[String] = []


func _ready() -> void:
	recipes_data = DataManager.get_all_data("recipes")
	
	# Start with basic recipes unlocked
	unlocked_recipes = ["all_purpose_cleaner", "glass_cleaner"]


## Check if a mixture matches a known recipe
## Returns Dictionary with match info
static func check_recipe_match(ingredients: Array[Dictionary]) -> Dictionary:
	var recipes: Dictionary = DataManager.get_all_data("recipes")
	
	for recipe_id in recipes:
		if recipe_id.begins_with("_"):
			continue  # Skip schema
		
		var recipe: Dictionary = recipes[recipe_id]
		if _ingredients_match_recipe(ingredients, recipe):
			return {
				"matched": true,
				"recipe_id": recipe_id,
				"display_name": recipe.get("display_name", recipe_id),
				"bonuses": recipe.get("result", {})
			}
	
	return {"matched": false}


## Check if ingredients match a specific recipe
static func _ingredients_match_recipe(ingredients: Array[Dictionary], recipe: Dictionary) -> bool:
	var recipe_ingredients: Dictionary = recipe.get("ingredients", {})
	
	# Must have same number of ingredient types
	if ingredients.size() != recipe_ingredients.size():
		return false
	
	# Check each ingredient
	for ing in ingredients:
		var ing_id: String = ing.get("id", "")
		var ing_amount: float = ing.get("amount", 0.0)
		
		if not recipe_ingredients.has(ing_id):
			return false
		
		# Amount must be within 20% tolerance
		var expected_amount: float = recipe_ingredients[ing_id]
		var tolerance: float = expected_amount * 0.2
		if abs(ing_amount - expected_amount) > tolerance:
			return false
	
	return true


## Get recipe data by ID
func get_recipe(recipe_id: String) -> Dictionary:
	return recipes_data.get(recipe_id, {})


## Check if a recipe is discovered
func is_discovered(recipe_id: String) -> bool:
	return recipe_id in discovered_recipes


## Check if a recipe is unlocked
func is_unlocked(recipe_id: String) -> bool:
	return recipe_id in unlocked_recipes


## Discover a recipe (first time matching it)
func discover_recipe(recipe_id: String) -> void:
	if recipe_id not in discovered_recipes:
		discovered_recipes.append(recipe_id)
		recipe_discovered.emit(recipe_id)
		
		# Auto-unlock on discovery
		unlock_recipe(recipe_id)


## Unlock a recipe for viewing in recipe book
func unlock_recipe(recipe_id: String) -> void:
	if recipe_id not in unlocked_recipes:
		unlocked_recipes.append(recipe_id)
		recipe_unlocked.emit(recipe_id)


## Check unlock condition for a recipe
func check_unlock_condition(recipe_id: String) -> bool:
	var recipe: Dictionary = get_recipe(recipe_id)
	var condition: String = recipe.get("unlock_condition", "start")
	
	match condition:
		"start":
			return true
		"discovered":
			return is_discovered(recipe_id)
		_:
			# Could be skill-based or story-based
			# For now, return true for any other condition
			return true


## Get all unlocked recipes
func get_unlocked_recipes() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	
	for recipe_id in unlocked_recipes:
		var recipe: Dictionary = get_recipe(recipe_id)
		if not recipe.is_empty():
			var recipe_copy: Dictionary = recipe.duplicate()
			recipe_copy["recipe_id"] = recipe_id
			result.append(recipe_copy)
	
	return result


## Get all recipes (for recipe book, with locked ones hidden)
func get_all_recipes_for_display() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	
	for recipe_id in recipes_data:
		if recipe_id.begins_with("_"):
			continue
		
		var recipe: Dictionary = recipes_data[recipe_id].duplicate()
		recipe["recipe_id"] = recipe_id
		recipe["is_unlocked"] = is_unlocked(recipe_id)
		recipe["is_discovered"] = is_discovered(recipe_id)
		result.append(recipe)
	
	return result


## Get ingredients needed for a recipe
func get_recipe_ingredients(recipe_id: String) -> Array[Dictionary]:
	var recipe: Dictionary = get_recipe(recipe_id)
	var ingredients: Dictionary = recipe.get("ingredients", {})
	var result: Array[Dictionary] = []
	
	for ing_id in ingredients:
		var ing_data: Dictionary = DataManager.get_ingredient(ing_id)
		result.append({
			"id": ing_id,
			"amount": ingredients[ing_id],
			"display_name": ing_data.get("display_name", ing_id)
		})
	
	return result


## Get save data
func get_save_data() -> Dictionary:
	return {
		"discovered_recipes": discovered_recipes.duplicate(),
		"unlocked_recipes": unlocked_recipes.duplicate()
	}


## Load save data
func load_save_data(data: Dictionary) -> void:
	discovered_recipes.assign(data.get("discovered_recipes", []))
	unlocked_recipes.assign(data.get("unlocked_recipes", ["all_purpose_cleaner"]))
