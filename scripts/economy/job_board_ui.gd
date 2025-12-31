extends Control
class_name JobBoardUI
## UI for viewing and accepting jobs

signal closed()
signal job_accepted(job: Job)

## Reference to job manager
var job_manager: JobManager

## Current filter
var current_filter: String = "all"  # all, residential, commercial, outdoor

## UI References
@onready var job_list: VBoxContainer = $Panel/HSplit/JobList
@onready var job_details: VBoxContainer = $Panel/HSplit/JobDetails
@onready var filter_all: Button = $Panel/FilterRow/AllBtn
@onready var filter_residential: Button = $Panel/FilterRow/ResidentialBtn
@onready var filter_commercial: Button = $Panel/FilterRow/CommercialBtn
@onready var filter_outdoor: Button = $Panel/FilterRow/OutdoorBtn
@onready var close_button: Button = $Panel/CloseButton

## Currently selected job
var selected_job: Job = null


func _ready() -> void:
	hide()
	
	if filter_all:
		filter_all.pressed.connect(_on_filter_all)
	if filter_residential:
		filter_residential.pressed.connect(_on_filter_residential)
	if filter_commercial:
		filter_commercial.pressed.connect(_on_filter_commercial)
	if filter_outdoor:
		filter_outdoor.pressed.connect(_on_filter_outdoor)
	if close_button:
		close_button.pressed.connect(_on_close)


## Open the job board
func open(manager: JobManager) -> void:
	job_manager = manager
	current_filter = "all"
	_populate_job_list()
	show()


## Close the job board
func close() -> void:
	hide()
	closed.emit()


## Populate the job list
func _populate_job_list() -> void:
	if not job_list or not job_manager:
		return
	
	# Clear existing
	for child in job_list.get_children():
		child.queue_free()
	
	var jobs: Array[Job]
	if current_filter == "all":
		jobs = job_manager.available_jobs
	else:
		jobs = job_manager.get_jobs_by_type(current_filter)
	
	if jobs.is_empty():
		var label: Label = Label.new()
		label.text = "No jobs available"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		job_list.add_child(label)
		return
	
	for job in jobs:
		var card: Panel = _create_job_card(job)
		job_list.add_child(card)


## Create a job card
func _create_job_card(job: Job) -> Panel:
	var card: Panel = Panel.new()
	card.custom_minimum_size = Vector2(250, 80)
	
	var vbox: VBoxContainer = VBoxContainer.new()
	card.add_child(vbox)
	
	# Title row
	var title: Label = Label.new()
	title.text = "%s - %s" % [job.client_name, job.job_type.capitalize()]
	vbox.add_child(title)
	
	# Difficulty and reward
	var info: Label = Label.new()
	info.text = "%s  |  $%d - $%d" % [job.get_difficulty_stars(), job.base_reward, job.base_reward + job.bonus_reward]
	vbox.add_child(info)
	
	# Check reputation requirement
	var player: Node = get_tree().get_first_node_in_group("player")
	var can_accept: bool = true
	if job.reputation_required > 0:
		if player and player.has_node("Reputation"):
			can_accept = player.get_node("Reputation").meets_requirement(job.reputation_required)
		else:
			can_accept = false
	
	# Accept button
	var btn: Button = Button.new()
	if can_accept:
		btn.text = "Accept"
		btn.pressed.connect(_on_accept_job.bind(job))
	else:
		btn.text = "Locked (Rep: %d)" % job.reputation_required
		btn.disabled = true
	vbox.add_child(btn)
	
	# Make card clickable for details
	card.gui_input.connect(_on_card_input.bind(job))
	
	return card


## Show job details
func _show_job_details(job: Job) -> void:
	if not job_details:
		return
	
	# Clear existing
	for child in job_details.get_children():
		child.queue_free()
	
	selected_job = job
	var info: Dictionary = job.get_display_info()
	
	var title: Label = Label.new()
	title.text = info["client"]
	job_details.add_child(title)
	
	var type_label: Label = Label.new()
	type_label.text = "Type: " + info["job_type"].capitalize()
	job_details.add_child(type_label)
	
	var desc: Label = Label.new()
	desc.text = info["description"] if info["description"] != "" else "Clean the location"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	job_details.add_child(desc)
	
	var diff: Label = Label.new()
	diff.text = "Difficulty: " + job.get_difficulty_stars()
	job_details.add_child(diff)
	
	var reward: Label = Label.new()
	reward.text = "Reward: $%d - $%d" % [info["base_reward"], info["total_possible"]]
	job_details.add_child(reward)
	
	if info["has_time_limit"]:
		var time_label: Label = Label.new()
		time_label.text = "Time Limit: %d minutes" % (info["time_limit"] / 60)
		job_details.add_child(time_label)


## Handle card input
func _on_card_input(event: InputEvent, job: Job) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_show_job_details(job)


## Accept a job
func _on_accept_job(job: Job) -> void:
	if job_manager and job_manager.accept_job(job):
		job_accepted.emit(job)
		close()


## Filter handlers
func _on_filter_all() -> void:
	current_filter = "all"
	_populate_job_list()

func _on_filter_residential() -> void:
	current_filter = "residential"
	_populate_job_list()

func _on_filter_commercial() -> void:
	current_filter = "commercial"
	_populate_job_list()

func _on_filter_outdoor() -> void:
	current_filter = "outdoor"
	_populate_job_list()


## Close handler
func _on_close() -> void:
	close()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		close()
