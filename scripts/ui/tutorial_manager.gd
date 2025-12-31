extends Node
class_name TutorialManager
## Manages tutorial hints and tips

signal hint_shown(hint_id: String)

## Track which hints have been shown
var shown_hints: Dictionary = {}

## Hint definitions
var hints: Dictionary = {
	"controls_move": {
		"title": "Movement",
		"message": "Use WASD to move around",
		"condition": "first_play"
	},
	"controls_look": {
		"title": "Look Around",
		"message": "Move the mouse to look around",
		"condition": "first_play"
	},
	"first_job": {
		"title": "Your First Job",
		"message": "Approach stains and use your tool to clean them. Reach the required cleanliness to complete the job.",
		"condition": "job_started"
	},
	"crafting_intro": {
		"title": "Chemistry Crafting",
		"message": "Mix ingredients at the crafting station to create powerful cleaning chemicals.",
		"condition": "crafting_opened"
	},
	"tool_usage": {
		"title": "Using Tools",
		"message": "Hold left click to use your equipped tool. Different tools work better on different stains.",
		"condition": "tool_equipped"
	}
}

## Reference to notification manager
var notification_manager: NotificationManager = null


func _ready() -> void:
	_connect_events()
	_find_notification_manager()


func _connect_events() -> void:
	EventBus.job_started.connect(_on_job_started)
	EventBus.ui_opened.connect(_on_ui_opened)
	EventBus.tool_equipped.connect(_on_tool_equipped)


func _find_notification_manager() -> void:
	notification_manager = get_tree().get_first_node_in_group("notification_manager") as NotificationManager


## Show a tutorial hint
func show_hint(hint_id: String) -> void:
	if shown_hints.get(hint_id, false):
		return  # Already shown
	
	if not hints.has(hint_id):
		return
	
	var hint: Dictionary = hints[hint_id]
	
	# Mark as shown
	shown_hints[hint_id] = true
	
	# Display hint
	if notification_manager:
		notification_manager.info("[%s] %s" % [hint["title"], hint["message"]])
	
	hint_shown.emit(hint_id)


## Event handlers
func _on_job_started(job_id: String) -> void:
	show_hint("first_job")


func _on_ui_opened(ui_name: String) -> void:
	if ui_name == "crafting":
		show_hint("crafting_intro")


func _on_tool_equipped(tool_id: String) -> void:
	show_hint("tool_usage")


## Show initial hints on first play
func show_initial_hints() -> void:
	show_hint("controls_move")
	show_hint("controls_look")


## Check if hint was shown
func was_shown(hint_id: String) -> bool:
	return shown_hints.get(hint_id, false)


## Reset all hints (for new game)
func reset_hints() -> void:
	shown_hints.clear()


## Get save data
func get_save_data() -> Dictionary:
	return {"shown_hints": shown_hints.duplicate()}


## Load save data
func load_save_data(data: Dictionary) -> void:
	shown_hints = data.get("shown_hints", {}).duplicate()
