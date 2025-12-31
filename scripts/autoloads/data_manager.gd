extends Node
## DataManager Autoload
## Handles loading and caching of JSON data files

const DATA_PATH := "res://data/"

# Cached data dictionaries
var materials: Dictionary = {}
var ingredients: Dictionary = {}
var tools: Dictionary = {}
var jobs: Dictionary = {}
var recipes: Dictionary = {}
var skills: Dictionary = {}
var items: Dictionary = {}

var _data_loaded: bool = false


func _ready() -> void:
	load_all_data()


func load_all_data() -> void:
	materials = load_json("materials.json")
	ingredients = load_json("ingredients.json")
	tools = load_json("tools.json")
	jobs = load_json("jobs.json")
	recipes = load_json("recipes.json")
	skills = load_json("skills.json")
	items = load_json("items.json")
	_data_loaded = true
	print("[DataManager] All data loaded successfully")


func load_json(filename: String) -> Dictionary:
	var path := DATA_PATH + filename
	if not FileAccess.file_exists(path):
		push_warning("[DataManager] File not found: " + path)
		return {}
	
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("[DataManager] Failed to open: " + path)
		return {}
	
	var json_string := file.get_as_text()
	file.close()
	
	var json := JSON.new()
	var error := json.parse(json_string)
	if error != OK:
		push_error("[DataManager] JSON parse error in " + filename + ": " + json.get_error_message())
		return {}
	
	var data = json.get_data()
	if data is Dictionary:
		return data
	else:
		push_error("[DataManager] Expected Dictionary in " + filename)
		return {}


func reload_data() -> void:
	_data_loaded = false
	load_all_data()


func is_loaded() -> bool:
	return _data_loaded


# Convenience getters
func get_material(material_id: String) -> Dictionary:
	return materials.get(material_id, {})


func get_ingredient(ingredient_id: String) -> Dictionary:
	return ingredients.get(ingredient_id, {})


func get_tool(tool_id: String) -> Dictionary:
	return tools.get(tool_id, {})


func get_job_template(job_id: String) -> Dictionary:
	return jobs.get(job_id, {})


func get_recipe(recipe_id: String) -> Dictionary:
	return recipes.get(recipe_id, {})


func get_skill(skill_id: String) -> Dictionary:
	return skills.get(skill_id, {})


func get_item(item_id: String) -> Dictionary:
	return items.get(item_id, {})


## Get entire data dictionary by type name
func get_all_data(data_type: String) -> Dictionary:
	match data_type:
		"materials":
			return materials
		"ingredients":
			return ingredients
		"tools":
			return tools
		"jobs":
			return jobs
		"recipes":
			return recipes
		"skills":
			return skills
		"items":
			return items
		_:
			push_warning("[DataManager] Unknown data type: " + data_type)
			return {}
