extends Control
class_name StorageUI
## UI for transferring items between player inventory and storage

signal closed()

## References
var player_inventory: Node = null
var storage: StorageContainer = null

## UI nodes
@onready var player_grid: GridContainer = $Panel/HSplit/PlayerSide/Grid
@onready var storage_grid: GridContainer = $Panel/HSplit/StorageSide/Grid
@onready var storage_name_label: Label = $Panel/StorageNameLabel
@onready var capacity_bar: ProgressBar = $Panel/HSplit/StorageSide/CapacityBar
@onready var close_button: Button = $Panel/CloseButton

## Selected item info
var selected_item: String = ""
var selected_from_player: bool = true


func _ready() -> void:
	hide()
	
	if close_button:
		close_button.pressed.connect(_on_close)


## Open storage UI
func open(inv: Node, stor: StorageContainer) -> void:
	player_inventory = inv
	storage = stor
	
	if storage_name_label and storage:
		storage_name_label.text = storage.storage_name
	
	_populate_grids()
	_update_capacity()
	show()


## Close storage UI
func close() -> void:
	hide()
	player_inventory = null
	storage = null
	closed.emit()


## Populate both grids
func _populate_grids() -> void:
	_populate_player_grid()
	_populate_storage_grid()


## Populate player inventory grid
func _populate_player_grid() -> void:
	if not player_grid or not player_inventory:
		return
	
	for child in player_grid.get_children():
		child.queue_free()
	
	var items: Array = player_inventory.get_all_items()
	for item in items:
		var slot: Button = _create_item_slot(item, true)
		player_grid.add_child(slot)


## Populate storage grid
func _populate_storage_grid() -> void:
	if not storage_grid or not storage:
		return
	
	for child in storage_grid.get_children():
		child.queue_free()
	
	var items: Array[Dictionary] = storage.get_all_items()
	for item in items:
		var slot: Button = _create_item_slot(item, false)
		storage_grid.add_child(slot)


## Create an item slot button
func _create_item_slot(item: Dictionary, from_player: bool) -> Button:
	var btn: Button = Button.new()
	btn.text = "%s x%d" % [item.get("display_name", item["item_id"]), item["quantity"]]
	btn.custom_minimum_size = Vector2(100, 40)
	btn.pressed.connect(_on_item_clicked.bind(item["item_id"], from_player))
	return btn


## Update capacity bar
func _update_capacity() -> void:
	if not capacity_bar or not storage:
		return
	
	var info: Dictionary = storage.get_capacity_info()
	capacity_bar.value = info["percent"]
	capacity_bar.tooltip_text = "%d / %d" % [info["used"], info["max"]]


## Handle item click - transfer to other side
func _on_item_clicked(item_id: String, from_player: bool) -> void:
	if from_player:
		_transfer_to_storage(item_id)
	else:
		_transfer_to_player(item_id)


## Transfer from player to storage
func _transfer_to_storage(item_id: String) -> void:
	if not player_inventory or not storage:
		return
	
	if not storage.is_item_allowed(item_id):
		return
	
	var quantity: int = player_inventory.get_item_count(item_id) if player_inventory.has_method("get_item_count") else 1
	var transferred: int = storage.add_item(item_id, 1)
	
	if transferred > 0:
		player_inventory.remove_item(item_id, transferred)
		_populate_grids()
		_update_capacity()


## Transfer from storage to player
func _transfer_to_player(item_id: String) -> void:
	if not player_inventory or not storage:
		return
	
	var removed: int = storage.remove_item(item_id, 1)
	if removed > 0:
		player_inventory.add_item(item_id, removed)
		_populate_grids()
		_update_capacity()


## Quick transfer all of one item
func quick_transfer(item_id: String, from_player: bool, all: bool = true) -> void:
	if from_player:
		var qty: int = player_inventory.get_item_count(item_id) if all else 1
		_transfer_to_storage(item_id)
	else:
		var qty: int = storage.get_quantity(item_id) if all else 1
		for i in qty:
			_transfer_to_player(item_id)


## Close handler
func _on_close() -> void:
	close()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		close()
