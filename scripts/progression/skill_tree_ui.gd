extends Control
class_name SkillTreeUI
## UI for viewing and unlocking skills

signal closed()

## Reference to skill manager
var skill_manager: SkillManager = null

## Current branch
var current_branch: String = "efficiency"

## UI nodes
@onready var branch_tabs: HBoxContainer = $Panel/BranchTabs
@onready var skill_container: VBoxContainer = $Panel/ScrollContainer/SkillContainer
@onready var points_label: Label = $Panel/PointsLabel
@onready var xp_bar: ProgressBar = $Panel/XPBar
@onready var close_button: Button = $Panel/CloseButton


func _ready() -> void:
	hide()
	
	if close_button:
		close_button.pressed.connect(_on_close)
	
	_setup_branch_tabs()


## Setup branch tab buttons
func _setup_branch_tabs() -> void:
	if not branch_tabs:
		return
	
	for child in branch_tabs.get_children():
		child.queue_free()
	
	for branch in ["efficiency", "chemistry", "business"]:
		var btn: Button = Button.new()
		btn.text = branch.capitalize()
		btn.pressed.connect(_on_branch_selected.bind(branch))
		branch_tabs.add_child(btn)


## Open skill tree UI
func open(manager: SkillManager) -> void:
	skill_manager = manager
	current_branch = "efficiency"
	_refresh_display()
	show()


## Close skill tree UI
func close() -> void:
	hide()
	closed.emit()


## Refresh the display
func _refresh_display() -> void:
	_update_branch_info()
	_populate_skills()


## Update branch info (XP, level, points)
func _update_branch_info() -> void:
	if not skill_manager:
		return
	
	var info: Dictionary = skill_manager.get_branch_info(current_branch)
	
	if points_label:
		points_label.text = "Skill Points: %d" % info["points"]
	
	if xp_bar:
		xp_bar.value = info["progress"] * 100
		xp_bar.tooltip_text = "Level %d - %d / %d XP" % [info["level"], info["xp"], info["xp_to_next"]]


## Populate skills for current branch
func _populate_skills() -> void:
	if not skill_container or not skill_manager:
		return
	
	for child in skill_container.get_children():
		child.queue_free()
	
	var skills: Array[Dictionary] = skill_manager.get_branch_skills(current_branch)
	
	for skill in skills:
		var node: Panel = _create_skill_node(skill)
		skill_container.add_child(node)


## Create a skill node
func _create_skill_node(skill: Dictionary) -> Panel:
	var panel: Panel = Panel.new()
	panel.custom_minimum_size = Vector2(300, 60)
	
	var hbox: HBoxContainer = HBoxContainer.new()
	panel.add_child(hbox)
	
	# Skill info
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(vbox)
	
	var name_label: Label = Label.new()
	name_label.text = skill.get("display_name", skill["skill_id"])
	vbox.add_child(name_label)
	
	var desc_label: Label = Label.new()
	desc_label.text = skill.get("description", "")
	desc_label.modulate.a = 0.7
	vbox.add_child(desc_label)
	
	# Level indicator
	var level_label: Label = Label.new()
	level_label.text = "Lv %d/%d" % [skill.get("unlocked_level", 0), skill.get("max_level", 1)]
	hbox.add_child(level_label)
	
	# Unlock button
	var btn: Button = Button.new()
	if skill["is_unlocked"] and skill["unlocked_level"] >= skill.get("max_level", 1):
		btn.text = "MAX"
		btn.disabled = true
	else:
		var can_unlock: bool = skill_manager.skill_points.get(current_branch, 0) >= skill.get("cost", 1)
		btn.text = "Unlock (%d)" % skill.get("cost", 1)
		btn.disabled = not can_unlock
		btn.pressed.connect(_on_unlock_skill.bind(skill["skill_id"]))
	
	hbox.add_child(btn)
	
	return panel


## Handle branch selection
func _on_branch_selected(branch: String) -> void:
	current_branch = branch
	_refresh_display()


## Handle skill unlock
func _on_unlock_skill(skill_id: String) -> void:
	if skill_manager and skill_manager.unlock_skill(skill_id):
		_refresh_display()


## Close handler
func _on_close() -> void:
	close()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		close()
