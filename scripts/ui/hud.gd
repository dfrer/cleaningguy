extends Control
class_name HUD
## In-game heads-up display

## References to UI elements
@onready var money_label: Label = $TopBar/MoneyLabel
@onready var energy_bar: ProgressBar = $TopBar/EnergyBar
@onready var time_label: Label = $TopBar/TimeLabel
@onready var tool_icon: TextureRect = $ToolDisplay/ToolIcon
@onready var tool_name_label: Label = $ToolDisplay/ToolName
@onready var chemical_label: Label = $ToolDisplay/ChemicalLabel
@onready var hotbar: HBoxContainer = $Bottom/Hotbar
@onready var job_panel: Panel = $JobPanel
@onready var cleanliness_bar: ProgressBar = $JobPanel/CleanlinessBar
@onready var time_remaining_label: Label = $JobPanel/TimeRemaining
@onready var interaction_prompt: Label = $InteractionPrompt
@onready var notification_area: VBoxContainer = $NotificationArea


func _ready() -> void:
	_connect_signals()
	_hide_job_panel()


func _process(_delta: float) -> void:
	_update_from_player()


## Connect to game signals
func _connect_signals() -> void:
	EventBus.money_changed.connect(_on_money_changed)
	EventBus.energy_changed.connect(_on_energy_changed)
	EventBus.tool_equipped.connect(_on_tool_equipped)
	EventBus.job_started.connect(_on_job_started)
	EventBus.job_completed.connect(_on_job_completed)


## Update displays from player state
func _update_from_player() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if not player:
		return
	
	# Update energy
	if player.has_node("PlayerStats") and energy_bar:
		var stats: Node = player.get_node("PlayerStats")
		if stats.has_method("get_energy_percent"):
			energy_bar.value = stats.get_energy_percent()
	
	# Update time
	var town: Node = get_tree().get_first_node_in_group("town_manager")
	if town and time_label:
		time_label.text = town.get_time_string()


## Update money display
func _on_money_changed(new_amount: int, _delta: int) -> void:
	if money_label:
		money_label.text = "$%d" % new_amount
		_animate_label(money_label)


## Update energy display
func _on_energy_changed(new_percent: float) -> void:
	if energy_bar:
		energy_bar.value = new_percent


## Update tool display
func _on_tool_equipped(tool_id: String) -> void:
	if tool_name_label:
		var tool_data: Dictionary = DataManager.get_tool(tool_id)
		tool_name_label.text = tool_data.get("display_name", tool_id)


## Show job panel
func _on_job_started(job_id: String) -> void:
	if job_panel:
		job_panel.show()


## Hide job panel
func _on_job_completed(job_id: String, success: bool, reward: int) -> void:
	_hide_job_panel()


## Hide job panel
func _hide_job_panel() -> void:
	if job_panel:
		job_panel.hide()


## Update job progress
func update_job_progress(cleanliness: float, time_remaining: float) -> void:
	if cleanliness_bar:
		cleanliness_bar.value = cleanliness
	
	if time_remaining_label:
		if time_remaining > 0:
			var minutes: int = int(time_remaining) / 60
			var seconds: int = int(time_remaining) % 60
			time_remaining_label.text = "%d:%02d" % [minutes, seconds]
		else:
			time_remaining_label.text = ""


## Show interaction prompt
func show_interaction_prompt(text: String) -> void:
	if interaction_prompt:
		interaction_prompt.text = text
		interaction_prompt.show()


## Hide interaction prompt
func hide_interaction_prompt() -> void:
	if interaction_prompt:
		interaction_prompt.hide()


## Animate label change
func _animate_label(label: Label) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(label, "scale", Vector2(1.2, 1.2), 0.1)
	tween.tween_property(label, "scale", Vector2.ONE, 0.1)


## Add notification to area
func add_notification(message: String, icon: Texture2D = null) -> void:
	var notif: Label = Label.new()
	notif.text = message
	if notification_area:
		notification_area.add_child(notif)
		
		# Auto-dismiss
		var timer: Timer = Timer.new()
		timer.wait_time = 3.0
		timer.one_shot = true
		timer.timeout.connect(func(): notif.queue_free())
		notif.add_child(timer)
		timer.start()
