extends CanvasLayer
class_name DialogManager
## Manages dialog display with typewriter effect

signal dialog_started()
signal dialog_finished()
signal choice_made(choice_index: int)

## UI nodes
@onready var dialog_box: Panel = $DialogBox
@onready var portrait: TextureRect = $DialogBox/Portrait
@onready var speaker_label: Label = $DialogBox/SpeakerLabel
@onready var text_label: Label = $DialogBox/TextLabel
@onready var choice_container: VBoxContainer = $DialogBox/ChoiceContainer
@onready var continue_indicator: Label = $DialogBox/ContinueIndicator

## Dialog state
var dialog_queue: Array[Dictionary] = []
var current_dialog: Dictionary = {}
var is_showing: bool = false
var is_typing: bool = false

## Typewriter settings
var chars_per_second: float = 30.0
var visible_chars: float = 0.0


func _ready() -> void:
	hide_dialog()


func _process(delta: float) -> void:
	if is_typing:
		_update_typewriter(delta)


## Show a dialog line
func show_dialog(speaker: String, text: String, portrait_texture: Texture2D = null, choices: Array = []) -> void:
	var entry: Dictionary = {
		"speaker": speaker,
		"text": text,
		"portrait": portrait_texture,
		"choices": choices
	}
	
	dialog_queue.append(entry)
	
	if not is_showing:
		_show_next()


## Show next dialog in queue
func _show_next() -> void:
	if dialog_queue.is_empty():
		hide_dialog()
		dialog_finished.emit()
		return
	
	current_dialog = dialog_queue.pop_front()
	
	if speaker_label:
		speaker_label.text = current_dialog["speaker"]
	
	if portrait and current_dialog["portrait"]:
		portrait.texture = current_dialog["portrait"]
		portrait.show()
	else:
		if portrait:
			portrait.hide()
	
	if text_label:
		text_label.text = current_dialog["text"]
		text_label.visible_characters = 0
		visible_chars = 0.0
		is_typing = true
	
	# Setup choices
	if choice_container:
		for child in choice_container.get_children():
			child.queue_free()
		
		var choices: Array = current_dialog.get("choices", [])
		if not choices.is_empty():
			for i in choices.size():
				var btn: Button = Button.new()
				btn.text = choices[i]
				btn.pressed.connect(_on_choice.bind(i))
				choice_container.add_child(btn)
			choice_container.show()
		else:
			choice_container.hide()
	
	if dialog_box:
		dialog_box.show()
	
	is_showing = true
	dialog_started.emit()


## Update typewriter effect
func _update_typewriter(delta: float) -> void:
	if not text_label:
		return
	
	visible_chars += chars_per_second * delta
	text_label.visible_characters = int(visible_chars)
	
	if text_label.visible_characters >= text_label.text.length():
		is_typing = false
		if continue_indicator:
			continue_indicator.show()


## Advance dialog on input
func _input(event: InputEvent) -> void:
	if not is_showing:
		return
	
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		if is_typing:
			# Skip to end of typewriter
			is_typing = false
			if text_label:
				text_label.visible_characters = -1
			if continue_indicator:
				continue_indicator.show()
		elif current_dialog.get("choices", []).is_empty():
			# Advance to next dialog
			_show_next()
		
		get_viewport().set_input_as_handled()


## Handle choice selection
func _on_choice(choice_index: int) -> void:
	choice_made.emit(choice_index)
	_show_next()


## Hide dialog box
func hide_dialog() -> void:
	if dialog_box:
		dialog_box.hide()
	is_showing = false
	is_typing = false


## Clear all queued dialogs
func clear_queue() -> void:
	dialog_queue.clear()
