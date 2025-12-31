extends CanvasLayer
class_name DebugConsole
## Debug console for development (stub)

var console_visible: bool = false
var command_history: Array[String] = []

## UI nodes
var console_panel: Panel = null
var output_label: RichTextLabel = null
var input_line: LineEdit = null


func _ready() -> void:
	_create_console_ui()
	hide_console()


func _create_console_ui() -> void:
	layer = 200
	
	console_panel = Panel.new()
	console_panel.anchor_right = 1.0
	console_panel.offset_bottom = 300
	add_child(console_panel)
	
	output_label = RichTextLabel.new()
	output_label.bbcode_enabled = true
	output_label.anchor_right = 1.0
	output_label.anchor_bottom = 1.0
	output_label.offset_left = 5
	output_label.offset_top = 5
	output_label.offset_right = -5
	output_label.offset_bottom = -35
	console_panel.add_child(output_label)
	
	input_line = LineEdit.new()
	input_line.anchor_top = 1.0
	input_line.anchor_right = 1.0
	input_line.anchor_bottom = 1.0
	input_line.offset_left = 5
	input_line.offset_top = -30
	input_line.offset_right = -5
	input_line.offset_bottom = -5
	input_line.text_submitted.connect(_on_command_submitted)
	console_panel.add_child(input_line)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_QUOTELEFT:
		toggle_console()
		get_viewport().set_input_as_handled()


## Toggle console visibility
func toggle_console() -> void:
	if console_visible:
		hide_console()
	else:
		show_console()


## Show console
func show_console() -> void:
	console_panel.show()
	input_line.grab_focus()
	console_visible = true


## Hide console
func hide_console() -> void:
	console_panel.hide()
	console_visible = false


## Print to console
func print_line(text: String, color: Color = Color.WHITE) -> void:
	if output_label:
		output_label.append_text("[color=#%s]%s[/color]\n" % [color.to_html(false), text])


## Handle command submission
func _on_command_submitted(text: String) -> void:
	if text.is_empty():
		return
	
	command_history.append(text)
	print_line("> " + text, Color.CYAN)
	
	_execute_command(text)
	
	input_line.clear()


## Execute debug command
func _execute_command(command: String) -> void:
	var parts: Array = command.split(" ")
	var cmd: String = parts[0].to_lower()
	var args: Array = parts.slice(1)
	
	match cmd:
		"help":
			print_line("Commands: help, give_money <amount>, set_rep <type> <value>, clear")
		"give_money":
			if args.size() > 0:
				var amount: int = int(args[0])
				var player: Node = get_tree().get_first_node_in_group("player")
				if player and player.has_node("Wallet"):
					player.get_node("Wallet").add_money(amount)
					print_line("Added $%d" % amount, Color.GREEN)
		"set_rep":
			if args.size() >= 2:
				var rep_type: String = args[0]
				var value: int = int(args[1])
				var player: Node = get_tree().get_first_node_in_group("player")
				if player and player.has_node("Reputation"):
					player.get_node("Reputation").add_reputation(rep_type, value)
					print_line("Set %s rep to %d" % [rep_type, value], Color.GREEN)
		"clear":
			if output_label:
				output_label.clear()
		_:
			print_line("Unknown command: " + cmd, Color.RED)
