extends Node
## GameManager Autoload
## Handles global game state and scene management

signal state_changed(old_state: GameState, new_state: GameState)
signal game_paused
signal game_resumed

enum GameState {
	MENU,
	PLAYING,
	PAUSED,
	LOADING,
	CUTSCENE
}

var current_state: GameState = GameState.MENU
var previous_state: GameState = GameState.MENU

# Player reference (set when player spawns)
var player: Node = null

# Current location tracking
var current_location: String = ""
var current_scene: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if current_state == GameState.PLAYING:
			pause_game()
		elif current_state == GameState.PAUSED:
			resume_game()


func change_state(new_state: GameState) -> void:
	if new_state == current_state:
		return
	
	previous_state = current_state
	current_state = new_state
	state_changed.emit(previous_state, current_state)
	
	match new_state:
		GameState.PAUSED:
			get_tree().paused = true
			game_paused.emit()
		GameState.PLAYING:
			get_tree().paused = false
			if previous_state == GameState.PAUSED:
				game_resumed.emit()


func pause_game() -> void:
	change_state(GameState.PAUSED)


func resume_game() -> void:
	change_state(GameState.PLAYING)


func start_game() -> void:
	change_state(GameState.PLAYING)


func return_to_menu() -> void:
	change_state(GameState.MENU)


func set_player(p: Node) -> void:
	player = p


func get_player() -> Node:
	return player
