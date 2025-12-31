extends Location
class_name HomeLocation
## Player's home base with crafting, storage, and rest

signal rested()
signal storage_accessed()

## References to home objects
@onready var bed: Node3D = $Bed if has_node("Bed") else null
@onready var crafting_table: Node3D = $CraftingTable if has_node("CraftingTable") else null
@onready var storage: Node3D = $Storage if has_node("Storage") else null
@onready var sink: Node3D = $Sink if has_node("Sink") else null

## Home upgrades
var upgrades: Dictionary = {
	"storage_capacity": 1,  # Multiplier
	"crafting_speed": 1,
	"bed_quality": 1  # Affects rest quality
}


func _setup_location() -> void:
	location_type = "home"
	display_name = "Home"


## Called when player uses the bed
func use_bed(player: Node) -> void:
	if not player.has_node("PlayerStats"):
		return
	
	var stats: Node = player.get_node("PlayerStats")
	
	# Full rest based on bed quality
	var rest_amount: float = 100.0 * upgrades["bed_quality"]
	stats.restore_energy(rest_amount)
	
	# Skip to morning
	var town: TownManager = get_tree().get_first_node_in_group("town_manager")
	if town:
		town.sleep_until_morning()
	
	rested.emit()
	EventBus.player_rested.emit()


## Get bed interaction prompt
func get_bed_prompt() -> String:
	return "Press E to Sleep"


## Access storage
func access_storage(player: Node) -> void:
	storage_accessed.emit()
	# TODO: Open storage UI


## Use crafting table
func use_crafting_table(player: Node) -> void:
	# Find or create mixing station behavior
	EventBus.ui_opened.emit("crafting")


## Use sink (refill water)
func use_sink(player: Node) -> void:
	# Refill any empty containers with water
	if not player.has_node("Inventory"):
		return
	
	# TODO: Open container fill UI with free water


## Apply upgrade
func apply_upgrade(upgrade_id: String, level: int) -> void:
	if upgrades.has(upgrade_id):
		upgrades[upgrade_id] = level


## Get storage capacity
func get_storage_capacity() -> int:
	return 20 * upgrades["storage_capacity"]


## Get save data
func get_home_save_data() -> Dictionary:
	return {
		"upgrades": upgrades.duplicate()
	}


## Load save data
func load_home_save_data(data: Dictionary) -> void:
	upgrades = data.get("upgrades", upgrades)
