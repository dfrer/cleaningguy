extends Node
class_name InputManager
## Manages input settings and device detection

signal input_device_changed(device_type: String)

enum DeviceType { KEYBOARD_MOUSE, CONTROLLER }

## Current input device
var current_device: DeviceType = DeviceType.KEYBOARD_MOUSE

## Mouse settings
var mouse_sensitivity: float = 0.002
var invert_y: bool = false

## Controller settings
var controller_sensitivity: float = 2.0
var controller_deadzone: float = 0.2

## Last input tracking
var last_input_time: float = 0.0


func _ready() -> void:
	_setup_default_actions()


func _input(event: InputEvent) -> void:
	_detect_input_device(event)


## Detect and switch input device
func _detect_input_device(event: InputEvent) -> void:
	var new_device: DeviceType = current_device
	
	if event is InputEventMouseMotion or event is InputEventMouseButton or event is InputEventKey:
		new_device = DeviceType.KEYBOARD_MOUSE
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		new_device = DeviceType.CONTROLLER
	
	if new_device != current_device:
		current_device = new_device
		input_device_changed.emit(_get_device_name())


## Get device name string
func _get_device_name() -> String:
	match current_device:
		DeviceType.KEYBOARD_MOUSE:
			return "keyboard"
		DeviceType.CONTROLLER:
			return "controller"
		_:
			return "unknown"


## Get input hint text for action
func get_input_hint(action: String) -> String:
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	
	for event in events:
		match current_device:
			DeviceType.KEYBOARD_MOUSE:
				if event is InputEventKey:
					return event.as_text()
				elif event is InputEventMouseButton:
					return _mouse_button_name(event.button_index)
			DeviceType.CONTROLLER:
				if event is InputEventJoypadButton:
					return _joypad_button_name(event.button_index)
	
	return action


## Get mouse button name
func _mouse_button_name(button: int) -> String:
	match button:
		MOUSE_BUTTON_LEFT:
			return "LMB"
		MOUSE_BUTTON_RIGHT:
			return "RMB"
		MOUSE_BUTTON_MIDDLE:
			return "MMB"
		_:
			return "Mouse " + str(button)


## Get joypad button name
func _joypad_button_name(button: int) -> String:
	match button:
		JOY_BUTTON_A:
			return "A"
		JOY_BUTTON_B:
			return "B"
		JOY_BUTTON_X:
			return "X"
		JOY_BUTTON_Y:
			return "Y"
		JOY_BUTTON_LEFT_SHOULDER:
			return "LB"
		JOY_BUTTON_RIGHT_SHOULDER:
			return "RB"
		JOY_BUTTON_START:
			return "Start"
		JOY_BUTTON_BACK:
			return "Back"
		_:
			return "Button " + str(button)


## Setup default input actions if not present
func _setup_default_actions() -> void:
	_ensure_action("move_forward", KEY_W)
	_ensure_action("move_back", KEY_S)
	_ensure_action("move_left", KEY_A)
	_ensure_action("move_right", KEY_D)
	_ensure_action("interact", KEY_E)
	_ensure_action("use_tool", MOUSE_BUTTON_LEFT)
	_ensure_action("pause", KEY_ESCAPE)
	_ensure_action("inventory", KEY_TAB)


## Ensure action exists with default key
func _ensure_action(action: String, key: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
		var event: InputEvent
		if key >= 0 and key <= 7:  # Mouse button
			event = InputEventMouseButton.new()
			(event as InputEventMouseButton).button_index = key
		else:
			event = InputEventKey.new()
			(event as InputEventKey).keycode = key
		InputMap.action_add_event(action, event)


## Apply mouse sensitivity
func apply_mouse_look(delta: Vector2) -> Vector2:
	var result: Vector2 = delta * mouse_sensitivity
	if invert_y:
		result.y = -result.y
	return result


## Save input settings
func get_save_data() -> Dictionary:
	return {
		"mouse_sensitivity": mouse_sensitivity,
		"invert_y": invert_y,
		"controller_sensitivity": controller_sensitivity,
		"controller_deadzone": controller_deadzone
	}


## Load input settings
func load_save_data(data: Dictionary) -> void:
	mouse_sensitivity = data.get("mouse_sensitivity", 0.002)
	invert_y = data.get("invert_y", false)
	controller_sensitivity = data.get("controller_sensitivity", 2.0)
	controller_deadzone = data.get("controller_deadzone", 0.2)
