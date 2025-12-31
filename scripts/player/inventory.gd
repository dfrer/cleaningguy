extends Node
class_name Inventory
## Player inventory system with slots, weight, and hotbar

signal inventory_changed()
signal item_added(item_id: String, quantity: int)
signal item_removed(item_id: String, quantity: int)
signal hotbar_changed(slot: int, item_id: String)
signal weight_changed(current: float, max_weight: float)

# Inventory structure: Array of {item_id: String, quantity: int}
var slots: Array[Dictionary] = []

# Hotbar slots (indices into slots array, or -1 for empty)
var hotbar: Array[int] = [-1, -1, -1, -1, -1]

# Currently equipped items (by item type)
var equipped: Dictionary = {}  # {"tool": item_id, "container": item_id}

# Settings
@export var max_slots: int = 20
@export var max_weight: float = 50.0

var current_weight: float = 0.0


func _ready() -> void:
	# Initialize empty slots
	slots.resize(max_slots)
	for i in max_slots:
		slots[i] = {}


## Add an item to inventory
func add_item(item_id: String, quantity: int = 1) -> bool:
	var item_data: Dictionary = DataManager.get_item(item_id)
	if item_data.is_empty():
		push_warning("[Inventory] Unknown item: " + item_id)
		return false
	
	var stack_limit: int = item_data.get("stack_limit", 1)
	var item_weight: float = item_data.get("weight", 0.1)
	
	# Check weight
	var added_weight: float = item_weight * quantity
	if current_weight + added_weight > max_weight:
		return false  # Too heavy
	
	var remaining: int = quantity
	
	# First, try to stack with existing items
	for i in max_slots:
		if remaining <= 0:
			break
		if slots[i].get("item_id") == item_id:
			var current_qty: int = slots[i].get("quantity", 0)
			var can_add: int = min(remaining, stack_limit - current_qty)
			if can_add > 0:
				slots[i]["quantity"] = current_qty + can_add
				remaining -= can_add
	
	# Then, find empty slots for remaining
	for i in max_slots:
		if remaining <= 0:
			break
		if slots[i].is_empty():
			var add_qty: int = min(remaining, stack_limit)
			slots[i] = {"item_id": item_id, "quantity": add_qty}
			remaining -= add_qty
	
	if remaining < quantity:
		# At least some items were added
		var added: int = quantity - remaining
		current_weight += item_weight * added
		item_added.emit(item_id, added)
		inventory_changed.emit()
		weight_changed.emit(current_weight, max_weight)
		return remaining == 0
	
	return false  # No space


## Remove an item from inventory
func remove_item(item_id: String, quantity: int = 1) -> bool:
	var item_data: Dictionary = DataManager.get_item(item_id)
	var item_weight: float = item_data.get("weight", 0.1)
	
	var to_remove: int = quantity
	
	# Remove from slots (reverse order to prefer later slots)
	for i in range(max_slots - 1, -1, -1):
		if to_remove <= 0:
			break
		if slots[i].get("item_id") == item_id:
			var current_qty: int = slots[i].get("quantity", 0)
			var remove_qty: int = min(to_remove, current_qty)
			slots[i]["quantity"] = current_qty - remove_qty
			to_remove -= remove_qty
			
			# Clear slot if empty
			if slots[i]["quantity"] <= 0:
				slots[i] = {}
	
	if to_remove < quantity:
		var removed: int = quantity - to_remove
		current_weight = max(0, current_weight - item_weight * removed)
		item_removed.emit(item_id, removed)
		inventory_changed.emit()
		weight_changed.emit(current_weight, max_weight)
		return to_remove == 0
	
	return false


## Check if player has item
func has_item(item_id: String, quantity: int = 1) -> bool:
	return get_item_count(item_id) >= quantity


## Get total count of an item
func get_item_count(item_id: String) -> int:
	var total: int = 0
	for slot in slots:
		if slot.get("item_id") == item_id:
			total += slot.get("quantity", 0)
	return total


## Get slot contents
func get_slot(index: int) -> Dictionary:
	if index >= 0 and index < max_slots:
		return slots[index]
	return {}


## Set hotbar slot
func set_hotbar_slot(hotbar_index: int, inventory_index: int) -> void:
	if hotbar_index >= 0 and hotbar_index < hotbar.size():
		hotbar[hotbar_index] = inventory_index
		var item_id: String = ""
		if inventory_index >= 0 and not slots[inventory_index].is_empty():
			item_id = slots[inventory_index].get("item_id", "")
		hotbar_changed.emit(hotbar_index, item_id)


## Get hotbar slot item
func get_hotbar_item(hotbar_index: int) -> Dictionary:
	if hotbar_index >= 0 and hotbar_index < hotbar.size():
		var inv_index: int = hotbar[hotbar_index]
		if inv_index >= 0:
			return get_slot(inv_index)
	return {}


## Equip an item
func equip_item(item_id: String, equip_type: String) -> void:
	equipped[equip_type] = item_id
	EventBus.item_equipped.emit(item_id, equip_type)


## Unequip an item type
func unequip_item(equip_type: String) -> void:
	if equipped.has(equip_type):
		var item_id: String = equipped[equip_type]
		equipped.erase(equip_type)
		EventBus.item_unequipped.emit(item_id, equip_type)


## Get equipped item
func get_equipped(equip_type: String) -> String:
	return equipped.get(equip_type, "")


## Get weight percentage
func get_weight_percent() -> float:
	return (current_weight / max_weight) * 100.0


## Check if inventory is full
func is_full() -> bool:
	for slot in slots:
		if slot.is_empty():
			return false
	return true


## Get all items as array (for UI)
func get_all_items() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for i in max_slots:
		if not slots[i].is_empty():
			var item: Dictionary = slots[i].duplicate()
			item["slot_index"] = i
			items.append(item)
	return items


## Find first slot with item
func find_item_slot(item_id: String) -> int:
	for i in max_slots:
		if slots[i].get("item_id") == item_id:
			return i
	return -1


## Get save data
func get_save_data() -> Dictionary:
	return {
		"slots": slots.duplicate(true),
		"hotbar": hotbar.duplicate(),
		"equipped": equipped.duplicate(),
		"current_weight": current_weight
	}


## Load save data
func load_save_data(data: Dictionary) -> void:
	if data.has("slots"):
		slots.assign(data["slots"])
	if data.has("hotbar"):
		hotbar.assign(data["hotbar"])
	equipped = data.get("equipped", {})
	current_weight = data.get("current_weight", 0.0)
	inventory_changed.emit()
	weight_changed.emit(current_weight, max_weight)
