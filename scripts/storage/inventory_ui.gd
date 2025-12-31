extends Control
class_name InventoryUI
## UI for viewing and managing player inventory

signal closed()
signal item_used(item_id: String)
signal item_equipped(item_id: String)
signal item_dropped(item_id: String, quantity: int)

## Reference to player inventory
var inventory: Node = null

## UI nodes
@onready var item_grid: GridContainer = $Panel/VBox/ItemGrid
@onready var details_panel: Panel = $Panel/VBox/DetailsPanel
@onready var details_label: Label = $Panel/VBox/DetailsPanel/Label
@onready var weight_label: Label = $Panel/VBox/WeightLabel
@onready var money_label: Label = $Panel/VBox/MoneyLabel
@onready var close_button: Button = $Panel/CloseButton

## Context menu
@onready var context_menu: PopupMenu = $ContextMenu

## Currently selected item
var selected_item_id: String = ""


func _ready() -> void:
	hide()
	
	if close_button:
		close_button.pressed.connect(_on_close)
	
	if context_menu:
		context_menu.id_pressed.connect(_on_context_selected)


## Open inventory UI
func open(inv: Node) -> void:
	inventory = inv
	_populate_grid()
	_update_info()
	show()


## Close inventory UI
func close() -> void:
	hide()
	inventory = null
	closed.emit()


## Populate item grid
func _populate_grid() -> void:
	if not item_grid or not inventory:
		return
	
	for child in item_grid.get_children():
		child.queue_free()
	
	var items: Array = inventory.get_all_items()
	
	for item in items:
		var slot: Button = _create_slot(item)
		item_grid.add_child(slot)


## Create item slot
func _create_slot(item: Dictionary) -> Button:
	var btn: Button = Button.new()
	btn.text = "%s\nx%d" % [item.get("display_name", item["item_id"]), item["quantity"]]
	btn.custom_minimum_size = Vector2(80, 60)
	
	# Left click for details, right click for context
	btn.pressed.connect(_on_slot_clicked.bind(item["item_id"]))
	btn.gui_input.connect(_on_slot_input.bind(item["item_id"]))
	
	return btn


## Update weight and money display
func _update_info() -> void:
	if weight_label and inventory:
		var weight: float = inventory.get_total_weight() if inventory.has_method("get_total_weight") else 0.0
		var max_weight: float = inventory.max_weight if "max_weight" in inventory else 100.0
		weight_label.text = "Weight: %.1f / %.1f" % [weight, max_weight]
	
	if money_label:
		var player: Node = get_tree().get_first_node_in_group("player")
		if player and player.has_node("Wallet"):
			money_label.text = player.get_node("Wallet").get_formatted_balance()


## Show item details
func _show_details(item_id: String) -> void:
	if not details_label:
		return
	
	selected_item_id = item_id
	
	var item_data: Dictionary = DataManager.get_item(item_id)
	if item_data.is_empty():
		item_data = DataManager.get_tool(item_id)
	if item_data.is_empty():
		item_data = DataManager.get_ingredient(item_id)
	
	var text: String = item_data.get("display_name", item_id) + "\n"
	text += item_data.get("description", "") + "\n"
	text += "Type: " + item_data.get("item_type", "unknown")
	
	details_label.text = text


## Handle slot click
func _on_slot_clicked(item_id: String) -> void:
	_show_details(item_id)


## Handle slot input for right-click
func _on_slot_input(event: InputEvent, item_id: String) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			selected_item_id = item_id
			_show_context_menu(event.global_position)


## Show context menu
func _show_context_menu(pos: Vector2) -> void:
	if not context_menu:
		return
	
	context_menu.clear()
	context_menu.add_item("Use/Equip", 0)
	context_menu.add_item("Drop", 1)
	context_menu.add_item("Examine", 2)
	context_menu.position = Vector2i(pos)
	context_menu.popup()


## Handle context menu selection
func _on_context_selected(id: int) -> void:
	match id:
		0:  # Use/Equip
			item_used.emit(selected_item_id)
		1:  # Drop
			_drop_item(selected_item_id)
		2:  # Examine
			_show_details(selected_item_id)


## Drop item
func _drop_item(item_id: String) -> void:
	if inventory:
		inventory.remove_item(item_id, 1)
		item_dropped.emit(item_id, 1)
		_populate_grid()
		_update_info()


## Close handler
func _on_close() -> void:
	close()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		close()
