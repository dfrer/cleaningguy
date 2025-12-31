extends CanvasLayer
class_name NotificationManager
## Manages popup notifications

signal notification_shown(message: String)

## Notification types
enum NotifType { INFO, SUCCESS, WARNING, ERROR, UNLOCK, ACHIEVEMENT }

## UI settings
@export var max_notifications: int = 5
@export var notification_duration: float = 3.0
@export var notification_spacing: float = 10.0

## Active notifications
var notifications: Array[Control] = []

## Notification container
@onready var container: VBoxContainer = $Container


func _ready() -> void:
	if not container:
		container = VBoxContainer.new()
		container.anchors_preset = Control.PRESET_BOTTOM_RIGHT
		container.position = Vector2(get_viewport().get_visible_rect().size.x - 310, get_viewport().get_visible_rect().size.y - 200)
		add_child(container)


## Show a notification
func notify(message: String, type: NotifType = NotifType.INFO, duration: float = -1) -> void:
	if duration < 0:
		duration = notification_duration
	
	var notif: Panel = _create_notification(message, type)
	container.add_child(notif)
	notifications.append(notif)
	
	# Limit notifications
	while notifications.size() > max_notifications:
		var oldest: Control = notifications.pop_front()
		oldest.queue_free()
	
	# Auto-dismiss
	var timer: Timer = Timer.new()
	timer.wait_time = duration
	timer.one_shot = true
	timer.timeout.connect(_on_notification_timeout.bind(notif))
	notif.add_child(timer)
	timer.start()
	
	notification_shown.emit(message)


## Create notification panel
func _create_notification(message: String, type: NotifType) -> Panel:
	var panel: Panel = Panel.new()
	panel.custom_minimum_size = Vector2(300, 50)
	
	var hbox: HBoxContainer = HBoxContainer.new()
	panel.add_child(hbox)
	
	# Icon
	var icon: Label = Label.new()
	icon.text = _get_type_icon(type)
	icon.custom_minimum_size = Vector2(30, 0)
	hbox.add_child(icon)
	
	# Message
	var label: Label = Label.new()
	label.text = message
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	hbox.add_child(label)
	
	# Color based on type
	panel.modulate = _get_type_color(type)
	
	return panel


## Get icon for notification type
func _get_type_icon(type: NotifType) -> String:
	match type:
		NotifType.INFO:
			return "ℹ"
		NotifType.SUCCESS:
			return "✓"
		NotifType.WARNING:
			return "⚠"
		NotifType.ERROR:
			return "✗"
		NotifType.UNLOCK:
			return "🔓"
		NotifType.ACHIEVEMENT:
			return "🏆"
		_:
			return "•"


## Get color for notification type
func _get_type_color(type: NotifType) -> Color:
	match type:
		NotifType.INFO:
			return Color.WHITE
		NotifType.SUCCESS:
			return Color(0.5, 1.0, 0.5)
		NotifType.WARNING:
			return Color(1.0, 0.8, 0.3)
		NotifType.ERROR:
			return Color(1.0, 0.5, 0.5)
		NotifType.UNLOCK:
			return Color(0.5, 0.8, 1.0)
		NotifType.ACHIEVEMENT:
			return Color(1.0, 0.8, 0.0)
		_:
			return Color.WHITE


## Handle notification timeout
func _on_notification_timeout(notif: Control) -> void:
	if notif in notifications:
		notifications.erase(notif)
	notif.queue_free()


## Quick notifiers for common types
func info(message: String) -> void:
	notify(message, NotifType.INFO)

func success(message: String) -> void:
	notify(message, NotifType.SUCCESS)

func warning(message: String) -> void:
	notify(message, NotifType.WARNING)

func error(message: String) -> void:
	notify(message, NotifType.ERROR)

func unlock(message: String) -> void:
	notify(message, NotifType.UNLOCK)

func achievement(message: String) -> void:
	notify(message, NotifType.ACHIEVEMENT, 5.0)
