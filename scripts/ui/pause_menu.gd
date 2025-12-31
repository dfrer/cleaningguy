extends Control
class_name PauseMenu
## Pause menu with navigation to sub-menus

signal closed()

## UI nodes
@onready var resume_btn: Button = $Panel/VBox/ResumeBtn
@onready var inventory_btn: Button = $Panel/VBox/InventoryBtn
@onready var skills_btn: Button = $Panel/VBox/SkillsBtn
@onready var options_btn: Button = $Panel/VBox/OptionsBtn
@onready var quit_btn: Button = $Panel/VBox/QuitBtn


func _ready() -> void:
	hide()
	
	if resume_btn:
		resume_btn.pressed.connect(_on_resume)
	if inventory_btn:
		inventory_btn.pressed.connect(_on_inventory)
	if skills_btn:
		skills_btn.pressed.connect(_on_skills)
	if options_btn:
		options_btn.pressed.connect(_on_options)
	if quit_btn:
		quit_btn.pressed.connect(_on_quit)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()


## Open pause menu
func open() -> void:
	get_tree().paused = true
	show()


## Close pause menu
func close() -> void:
	get_tree().paused = false
	hide()
	closed.emit()


## Resume game
func _on_resume() -> void:
	close()


## Open inventory
func _on_inventory() -> void:
	EventBus.ui_opened.emit("inventory")


## Open skills
func _on_skills() -> void:
	EventBus.ui_opened.emit("skills")


## Open options
func _on_options() -> void:
	EventBus.ui_opened.emit("options")


## Quit to main menu
func _on_quit() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
