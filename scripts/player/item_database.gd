extends Node
class_name ItemDatabase
## Centralized item lookup and utility functions

# Cached item data by ID
var items_cache: Dictionary = {}
var tools_cache: Dictionary = {}
var ingredients_cache: Dictionary = {}


func _ready() -> void:
	# Pre-cache all item data
	items_cache = DataManager.get_all_data("items")
	tools_cache = DataManager.get_all_data("tools")
	ingredients_cache = DataManager.get_all_data("ingredients")


## Get item data by ID
static func get_item(item_id: String) -> Dictionary:
	return DataManager.get_item(item_id)


## Get tool data by ID
static func get_tool(tool_id: String) -> Dictionary:
	return DataManager.get_tool(tool_id)


## Get ingredient data by ID
static func get_ingredient(ingredient_id: String) -> Dictionary:
	return DataManager.get_ingredient(ingredient_id)


## Check if item exists
static func item_exists(item_id: String) -> bool:
	return not DataManager.get_item(item_id).is_empty()


## Get item display name
static func get_display_name(item_id: String) -> String:
	var item: Dictionary = DataManager.get_item(item_id)
	return item.get("display_name", item_id)


## Get item description
static func get_description(item_id: String) -> String:
	var item: Dictionary = DataManager.get_item(item_id)
	return item.get("description", "")


## Get item type
static func get_item_type(item_id: String) -> String:
	var item: Dictionary = DataManager.get_item(item_id)
	return item.get("item_type", "generic")


## Get item value
static func get_value(item_id: String) -> int:
	var item: Dictionary = DataManager.get_item(item_id)
	return item.get("value", 0)


## Get item weight
static func get_weight(item_id: String) -> float:
	var item: Dictionary = DataManager.get_item(item_id)
	return item.get("weight", 0.1)


## Get stack limit
static func get_stack_limit(item_id: String) -> int:
	var item: Dictionary = DataManager.get_item(item_id)
	return item.get("stack_limit", 1)


## Check if item is consumable
static func is_consumable(item_id: String) -> bool:
	return get_item_type(item_id) == "consumable"


## Check if item is a tool
static func is_tool(item_id: String) -> bool:
	return get_item_type(item_id) == "tool"


## Check if item is dangerous
static func is_dangerous(item_id: String) -> bool:
	var item: Dictionary = DataManager.get_item(item_id)
	return item.get("dangerous", false)


## Get all items of a specific type
static func get_items_by_type(item_type: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var all_items: Dictionary = DataManager.get_all_data("items")
	
	for item_id in all_items:
		if item_id == "_schema":
			continue
		var item: Dictionary = all_items[item_id]
		if item.get("item_type") == item_type:
			var item_copy: Dictionary = item.duplicate()
			item_copy["item_id"] = item_id
			result.append(item_copy)
	
	return result


## Get all tools
static func get_all_tools() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var all_tools: Dictionary = DataManager.get_all_data("tools")
	
	for tool_id in all_tools:
		if tool_id == "_schema":
			continue
		var tool: Dictionary = all_tools[tool_id]
		var tool_copy: Dictionary = tool.duplicate()
		tool_copy["tool_id"] = tool_id
		result.append(tool_copy)
	
	return result


## Get all ingredients
static func get_all_ingredients() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var all_ingredients: Dictionary = DataManager.get_all_data("ingredients")
	
	for ing_id in all_ingredients:
		if ing_id == "_schema":
			continue
		var ing: Dictionary = all_ingredients[ing_id]
		var ing_copy: Dictionary = ing.duplicate()
		ing_copy["ingredient_id"] = ing_id
		result.append(ing_copy)
	
	return result


## Get consumable effect
static func get_consumable_effect(item_id: String) -> Dictionary:
	var item: Dictionary = DataManager.get_item(item_id)
	return item.get("effect", {})


## Apply consumable to player
static func apply_consumable(item_id: String, player: Node) -> bool:
	if not is_consumable(item_id):
		return false
	
	var effect: Dictionary = get_consumable_effect(item_id)
	if effect.is_empty():
		return false
	
	# Apply energy restore
	if effect.has("restore_energy") and player.has_node("PlayerStats"):
		var stats: PlayerStats = player.get_node("PlayerStats")
		stats.restore_energy(effect["restore_energy"])
	
	# TODO: Apply temporary buffs
	
	return true
