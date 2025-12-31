extends Node3D
## Main Scene Controller
## Handles initial game setup and scene management

@onready var world_container: Node3D = $WorldContainer
@onready var player_spawn: Marker3D = $PlayerSpawn
@onready var ui_layer: CanvasLayer = $UILayer

var player_scene: PackedScene = preload("res://scenes/player/player.tscn")
var player_instance: Node = null


func _ready() -> void:
	# Wait for autoloads to initialize
	await get_tree().process_frame
	
	# Spawn player at spawn point
	spawn_player()
	
	# Start the game
	GameManager.start_game()
	
	print("[Main] Game started")


func spawn_player() -> void:
	if player_instance != null:
		player_instance.queue_free()
	
	player_instance = player_scene.instantiate()
	add_child(player_instance)
	player_instance.global_position = player_spawn.global_position
	
	GameManager.set_player(player_instance)
	EventBus.player_spawned.emit(player_instance)
	
	print("[Main] Player spawned at: ", player_spawn.global_position)


func load_location(location_scene_path: String) -> void:
	# Clear current world content
	for child in world_container.get_children():
		child.queue_free()
	
	# Load new location
	var location_scene := load(location_scene_path) as PackedScene
	if location_scene:
		var location_instance := location_scene.instantiate()
		world_container.add_child(location_instance)
		
		# Find spawn point in new location
		var new_spawn = location_instance.find_child("PlayerSpawn", true, false)
		if new_spawn and player_instance:
			player_instance.global_position = new_spawn.global_position


func _on_location_transition(location_id: String) -> void:
	# Called when player enters a door/transition zone
	var location_path := "res://scenes/world/locations/" + location_id + ".tscn"
	load_location(location_path)
	EventBus.location_entered.emit(location_id)
