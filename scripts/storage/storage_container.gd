extends Node
class_name StorageContainer
## A storage container that can hold items

signal contents_changed()
signal item_added(item_id: String, quantity: int)
signal item_removed(item_id: String, quantity: int)

## Storage properties
@export var storage_name: String = "Storage"
@export var max_capacity: int = 50
@export var allowed_item_types: Array[String] = []  # Empty = all allowed

## Stored items: item_id -> quantity
var contents: Dictionary = {}

## Current used capacity
var used_capacity: int = 0


func _ready() -> void:
	pass


## Check if an item type is allowed
func is_item_allowed(item_id: String) -> bool:
	if allowed_item_types.is_empty():
		return true
	
	var item_data: Dictionary = DataManager.get_item(item_id)
	var item_type: String = item_data.get("item_type", "")
	
	return item_type in allowed_item_types


## Add item to storage
func add_item(item_id: String, quantity: int = 1) -> int:
	if quantity <= 0:
		return 0
	
	if not is_item_allowed(item_id):
		return 0
	
	var space_available: int = max_capacity - used_capacity
	var can_add: int = min(quantity, space_available)
	
	if can_add <= 0:
		return 0
	
	if contents.has(item_id):
		contents[item_id] += can_add
	else:
		contents[item_id] = can_add
	
	used_capacity += can_add
	
	item_added.emit(item_id, can_add)
	contents_changed.emit()
	
	return can_add


## Remove item from storage
func remove_item(item_id: String, quantity: int = 1) -> int:
	if quantity <= 0:
		return 0
	
	if not contents.has(item_id):
		return 0
	
	var current: int = contents[item_id]
	var can_remove: int = min(quantity, current)
	
	contents[item_id] -= can_remove
	if contents[item_id] <= 0:
		contents.erase(item_id)
	
	used_capacity -= can_remove
	
	item_removed.emit(item_id, can_remove)
	contents_changed.emit()
	
	return can_remove


## Check if storage has item
func has_item(item_id: String, quantity: int = 1) -> bool:
	return contents.get(item_id, 0) >= quantity


## Get item quantity
func get_quantity(item_id: String) -> int:
	return contents.get(item_id, 0)


## Get all items
func get_all_items() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for item_id in contents:
		var item_data: Dictionary = DataManager.get_item(item_id)
		items.append({
			"item_id": item_id,
			"quantity": contents[item_id],
			"display_name": item_data.get("display_name", item_id)
		})
	return items


## Get capacity info
func get_capacity_info() -> Dictionary:
	return {
		"used": used_capacity,
		"max": max_capacity,
		"percent": float(used_capacity) / max_capacity * 100 if max_capacity > 0 else 0
	}


## Check if storage is full
func is_full() -> bool:
	return used_capacity >= max_capacity


## Clear all contents
func clear() -> void:
	contents.clear()
	used_capacity = 0
	contents_changed.emit()


## Transfer item to another storage
func transfer_to(target: StorageContainer, item_id: String, quantity: int = 1) -> int:
	var available: int = get_quantity(item_id)
	var to_transfer: int = min(quantity, available)
	
	var transferred: int = target.add_item(item_id, to_transfer)
	if transferred > 0:
		remove_item(item_id, transferred)
	
	return transferred


## Get save data
func get_save_data() -> Dictionary:
	return {
		"contents": contents.duplicate(),
		"used_capacity": used_capacity
	}


## Load save data
func load_save_data(data: Dictionary) -> void:
	contents = data.get("contents", {}).duplicate()
	used_capacity = data.get("used_capacity", 0)
	contents_changed.emit()
