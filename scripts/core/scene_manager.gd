extends Node
class_name SceneManager
## Handles scene transitions with fade effects

signal transition_started()
signal transition_completed()

## Transition settings
@export var fade_duration: float = 0.5

## Current state
var is_transitioning: bool = false

## Fade overlay
var fade_overlay: ColorRect = null

## Player state to preserve
var preserved_player_state: Dictionary = {}


func _ready() -> void:
	_create_fade_overlay()


## Create the fade overlay
func _create_fade_overlay() -> void:
	fade_overlay = ColorRect.new()
	fade_overlay.color = Color.BLACK
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_overlay.z_index = 100
	
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.layer = 100
	canvas.add_child(fade_overlay)
	add_child(canvas)
	
	# Set to fill screen
	fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_overlay.modulate.a = 0.0


## Change scene with transition
func change_scene(scene_path: String, preserve_player: bool = true) -> void:
	if is_transitioning:
		return
	
	is_transitioning = true
	transition_started.emit()
	
	# Preserve player state if needed
	if preserve_player:
		_preserve_player_state()
	
	# Fade out
	await _fade_out()
	
	# Change scene
	var error: int = get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("Failed to change scene: " + scene_path)
		is_transitioning = false
		return
	
	# Wait a frame for scene to load
	await get_tree().process_frame
	
	# Restore player state
	if preserve_player:
		_restore_player_state()
	
	# Fade in
	await _fade_in()
	
	is_transitioning = false
	transition_completed.emit()


## Change to location (enter building)
func enter_location(location_scene: String) -> void:
	change_scene(location_scene, true)


## Return to town
func exit_to_town() -> void:
	change_scene("res://scenes/world/town.tscn", true)


## Fade out
func _fade_out() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(fade_overlay, "modulate:a", 1.0, fade_duration)
	await tween.finished


## Fade in
func _fade_in() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(fade_overlay, "modulate:a", 0.0, fade_duration)
	await tween.finished


## Preserve player state before scene change
func _preserve_player_state() -> void:
	preserved_player_state.clear()
	
	var player: Node = get_tree().get_first_node_in_group("player")
	if not player:
		return
	
	# Position
	if player is Node3D:
		preserved_player_state["position"] = player.global_position
		preserved_player_state["rotation"] = player.global_rotation
	
	# Inventory
	if player.has_node("Inventory"):
		preserved_player_state["inventory"] = player.get_node("Inventory").get_save_data()
	
	# Wallet
	if player.has_node("Wallet"):
		preserved_player_state["wallet"] = player.get_node("Wallet").get_save_data()
	
	# Current tool
	if player.has_node("ToolSystem"):
		var tool_sys: Node = player.get_node("ToolSystem")
		if tool_sys.has_method("get_equipped_tool_id"):
			preserved_player_state["equipped_tool"] = tool_sys.get_equipped_tool_id()


## Restore player state after scene change
func _restore_player_state() -> void:
	if preserved_player_state.is_empty():
		return
	
	# Wait for player to be ready
	await get_tree().process_frame
	
	var player: Node = get_tree().get_first_node_in_group("player")
	if not player:
		return
	
	# Don't restore position (let spawn point handle it)
	
	# Inventory
	if preserved_player_state.has("inventory") and player.has_node("Inventory"):
		player.get_node("Inventory").load_save_data(preserved_player_state["inventory"])
	
	# Wallet
	if preserved_player_state.has("wallet") and player.has_node("Wallet"):
		player.get_node("Wallet").load_save_data(preserved_player_state["wallet"])


## Reload current scene
func reload_scene() -> void:
	change_scene(get_tree().current_scene.scene_file_path, true)
