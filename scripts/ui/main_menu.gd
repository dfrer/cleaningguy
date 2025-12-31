extends Control
class_name MainMenu
## Main menu with game start options

@onready var new_game_btn: Button = $Panel/VBox/NewGameBtn
@onready var continue_btn: Button = $Panel/VBox/ContinueBtn
@onready var options_btn: Button = $Panel/VBox/OptionsBtn
@onready var quit_btn: Button = $Panel/VBox/QuitBtn


func _ready() -> void:
	if new_game_btn:
		new_game_btn.pressed.connect(_on_new_game)
	if continue_btn:
		continue_btn.pressed.connect(_on_continue)
		# Disable if no save
		if not _has_save():
			continue_btn.disabled = true
	if options_btn:
		options_btn.pressed.connect(_on_options)
	if quit_btn:
		quit_btn.pressed.connect(_on_quit)


## Check if save exists
func _has_save() -> bool:
	return FileAccess.file_exists("user://saves/save_0.sav")


## Start new game
func _on_new_game() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")


## Continue from save
func _on_continue() -> void:
	# Load save then switch scene
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	# SaveManager will load after scene ready


## Open options
func _on_options() -> void:
	# Show options UI
	pass


## Quit game
func _on_quit() -> void:
	get_tree().quit()
