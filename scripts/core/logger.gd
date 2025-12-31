extends Node
class_name Logger
## Logging system for debug and error tracking

enum LogLevel { DEBUG, INFO, WARNING, ERROR }

## Log settings
var min_level: LogLevel = LogLevel.DEBUG
var log_to_file: bool = true
var log_file_path: String = "user://game.log"
var max_log_lines: int = 1000

## Log history
var log_history: Array[Dictionary] = []

## File reference
var log_file: FileAccess = null


func _ready() -> void:
	if log_to_file:
		_open_log_file()


func _exit_tree() -> void:
	_close_log_file()


## Open log file
func _open_log_file() -> void:
	log_file = FileAccess.open(log_file_path, FileAccess.WRITE)
	if log_file:
		log_file.store_line("=== Game Log Started: %s ===" % Time.get_datetime_string_from_system())


## Close log file
func _close_log_file() -> void:
	if log_file:
		log_file.store_line("=== Game Log Ended: %s ===" % Time.get_datetime_string_from_system())
		log_file.close()


## Log a message
func log_msg(message: String, level: LogLevel = LogLevel.INFO, context: String = "") -> void:
	if level < min_level:
		return
	
	var entry: Dictionary = {
		"time": Time.get_time_string_from_system(),
		"level": _level_name(level),
		"context": context,
		"message": message
	}
	
	log_history.append(entry)
	
	# Trim history
	while log_history.size() > max_log_lines:
		log_history.pop_front()
	
	# Format and output
	var formatted: String = "[%s] [%s]%s %s" % [
		entry["time"],
		entry["level"],
		" [%s]" % context if context != "" else "",
		message
	]
	
	# Print to console
	match level:
		LogLevel.DEBUG:
			print(formatted)
		LogLevel.INFO:
			print(formatted)
		LogLevel.WARNING:
			push_warning(formatted)
		LogLevel.ERROR:
			push_error(formatted)
	
	# Write to file
	if log_file:
		log_file.store_line(formatted)


## Shorthand methods
func debug(message: String, context: String = "") -> void:
	log_msg(message, LogLevel.DEBUG, context)

func info(message: String, context: String = "") -> void:
	log_msg(message, LogLevel.INFO, context)

func warning(message: String, context: String = "") -> void:
	log_msg(message, LogLevel.WARNING, context)

func error(message: String, context: String = "") -> void:
	log_msg(message, LogLevel.ERROR, context)


## Get level name
func _level_name(level: LogLevel) -> String:
	match level:
		LogLevel.DEBUG:
			return "DEBUG"
		LogLevel.INFO:
			return "INFO"
		LogLevel.WARNING:
			return "WARN"
		LogLevel.ERROR:
			return "ERROR"
		_:
			return "?"


## Get recent logs
func get_recent_logs(count: int = 50) -> Array[Dictionary]:
	var start: int = max(0, log_history.size() - count)
	var result: Array[Dictionary] = []
	for i in range(start, log_history.size()):
		result.append(log_history[i])
	return result


## Clear log history
func clear_history() -> void:
	log_history.clear()
