extends Resource
class_name Item
## Base class for all items

## Item identification
@export var item_id: String = ""
@export var display_name: String = ""
@export var description: String = ""

## Item type
@export_enum("tool", "ingredient", "chemical", "consumable", "container", "misc") var item_type: String = "misc"

## Visual
@export var icon_texture: Texture2D = null

## Stacking and weight
@export var stack_limit: int = 99
@export var weight: float = 0.1

## Value
@export var value: int = 1  # Sell price

## Rarity (for future use)
@export_enum("common", "uncommon", "rare", "epic", "legendary") var rarity: String = "common"


## Create item from data
static func create_from_data(id: String) -> Item:
	var item: Item = Item.new()
	var data: Dictionary = DataManager.get_item(id)
	
	if data.is_empty():
		data = DataManager.get_tool(id)
	if data.is_empty():
		data = DataManager.get_ingredient(id)
	
	if not data.is_empty():
		item.item_id = id
		item.display_name = data.get("display_name", id)
		item.description = data.get("description", "")
		item.item_type = data.get("item_type", "misc")
		item.stack_limit = data.get("stack_limit", 99)
		item.weight = data.get("weight", 0.1)
		item.value = data.get("value", 1)
		item.rarity = data.get("rarity", "common")
	
	return item


## Use the item (override in subclasses)
func use(player: Node) -> bool:
	return false


## Get tooltip text
func get_tooltip() -> String:
	var text: String = "[b]%s[/b]\n%s\n" % [display_name, description]
	text += "Type: %s\n" % item_type.capitalize()
	text += "Value: $%d\n" % value
	text += "Weight: %.1f" % weight
	return text


## Get rarity color
func get_rarity_color() -> Color:
	match rarity:
		"common":
			return Color.WHITE
		"uncommon":
			return Color.GREEN
		"rare":
			return Color.BLUE
		"epic":
			return Color.PURPLE
		"legendary":
			return Color.ORANGE
		_:
			return Color.WHITE
