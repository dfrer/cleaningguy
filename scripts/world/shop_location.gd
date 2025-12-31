extends Location
class_name ShopLocation
## Shop location with inventory and purchase system

signal item_purchased(item_id: String, quantity: int, total_cost: int)
signal item_sold(item_id: String, quantity: int, total_earned: int)

## Shop display name
@export var shop_name: String = "Hardware Store"

## Shop inventory configuration
@export var shop_config_id: String = "hardware_store"

## Current stock (item_id -> quantity)
var stock: Dictionary = {}

## Shop prices (item_id -> price)
var prices: Dictionary = {}

## Restock time tracking
var last_restock_day: int = 0


func _setup_location() -> void:
	location_type = "shop"
	display_name = shop_name
	_load_shop_config()


## Load shop configuration from data
func _load_shop_config() -> void:
	# Default hardware store items
	var default_items: Dictionary = {
		# Tools
		"microfiber_cloth": {"price": 5, "stock": 10},
		"scrub_sponge": {"price": 3, "stock": 15},
		"soft_brush": {"price": 8, "stock": 8},
		"stiff_brush": {"price": 12, "stock": 5},
		"plastic_scraper": {"price": 6, "stock": 10},
		"steel_wool": {"price": 4, "stock": 12},
		"spray_bottle": {"price": 7, "stock": 8},
		"bucket": {"price": 10, "stock": 5},
		"mop": {"price": 20, "stock": 3},
		"squeegee": {"price": 15, "stock": 4},
		# Ingredients
		"water": {"price": 0, "stock": 999},
		"white_vinegar": {"price": 5, "stock": 20},
		"baking_soda": {"price": 4, "stock": 15},
		"dish_soap": {"price": 6, "stock": 12},
		"isopropyl_alcohol": {"price": 8, "stock": 10},
		"hydrogen_peroxide": {"price": 7, "stock": 8},
		"ammonia": {"price": 10, "stock": 5},
		"bleach": {"price": 12, "stock": 6}
	}
	
	for item_id in default_items:
		var config: Dictionary = default_items[item_id]
		prices[item_id] = config["price"]
		stock[item_id] = config["stock"]


## Check if shop is open
func is_open() -> bool:
	var town: TownManager = get_tree().get_first_node_in_group("town_manager")
	if town:
		return town.are_shops_open()
	return true


## Buy an item
func buy_item(item_id: String, quantity: int, player: Node) -> Dictionary:
	if not is_open():
		return {"success": false, "message": "Shop is closed"}
	
	if not stock.has(item_id) or stock[item_id] < quantity:
		return {"success": false, "message": "Not enough in stock"}
	
	var unit_price: int = prices.get(item_id, 0)
	var total_cost: int = unit_price * quantity
	
	# Check player money
	# TODO: Implement proper economy check
	
	# Add to player inventory
	if player.has_node("Inventory"):
		var inventory: Node = player.get_node("Inventory")
		if not inventory.add_item(item_id, quantity):
			return {"success": false, "message": "Inventory full"}
	
	# Reduce stock
	stock[item_id] -= quantity
	
	item_purchased.emit(item_id, quantity, total_cost)
	EventBus.money_spent.emit(total_cost)
	
	return {
		"success": true,
		"message": "Purchased %d x %s" % [quantity, item_id],
		"cost": total_cost
	}


## Sell an item
func sell_item(item_id: String, quantity: int, player: Node) -> Dictionary:
	if not is_open():
		return {"success": false, "message": "Shop is closed"}
	
	# Check player has item
	if player.has_node("Inventory"):
		var inventory: Node = player.get_node("Inventory")
		if not inventory.has_item(item_id, quantity):
			return {"success": false, "message": "You don't have enough"}
		
		inventory.remove_item(item_id, quantity)
	
	# Sell price is half of buy price
	var unit_price: int = prices.get(item_id, 0) / 2
	var total_earned: int = unit_price * quantity
	
	# Add stock back
	if stock.has(item_id):
		stock[item_id] += quantity
	else:
		stock[item_id] = quantity
	
	item_sold.emit(item_id, quantity, total_earned)
	EventBus.money_earned.emit(total_earned)
	
	return {
		"success": true,
		"message": "Sold %d x %s for $%d" % [quantity, item_id, total_earned],
		"earned": total_earned
	}


## Restock the shop (called daily)
func restock() -> void:
	_load_shop_config()  # Reset to default stock
	var town: TownManager = get_tree().get_first_node_in_group("town_manager")
	if town:
		last_restock_day = town.current_day


## Get available items for UI
func get_available_items() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for item_id in stock:
		if stock[item_id] > 0:
			var item_data: Dictionary = DataManager.get_item(item_id)
			if item_data.is_empty():
				item_data = DataManager.get_ingredient(item_id)
			if item_data.is_empty():
				item_data = DataManager.get_tool(item_id)
			
			items.append({
				"item_id": item_id,
				"display_name": item_data.get("display_name", item_id),
				"price": prices.get(item_id, 0),
				"stock": stock[item_id],
				"description": item_data.get("description", "")
			})
	return items


## Get interaction prompt
func get_interaction_prompt() -> String:
	if is_open():
		return "Press E to Shop"
	else:
		return "Closed (Open 8AM - 8PM)"
