extends Node
## AudioManager Autoload (Stub)
## Handles music and sound effect playback

signal music_changed(track_name: String)
signal sfx_played(sfx_name: String)

# Volume settings (0.0 to 1.0)
var master_volume: float = 1.0
var music_volume: float = 0.8
var sfx_volume: float = 1.0

# Audio bus indices
var _master_bus: int = 0
var _music_bus: int = 1
var _sfx_bus: int = 2

# Current music track
var current_music: String = ""


func _ready() -> void:
	# Set up audio buses if they exist
	_master_bus = AudioServer.get_bus_index("Master")
	_music_bus = AudioServer.get_bus_index("Music") if AudioServer.get_bus_index("Music") >= 0 else 0
	_sfx_bus = AudioServer.get_bus_index("SFX") if AudioServer.get_bus_index("SFX") >= 0 else 0
	
	apply_volumes()


func apply_volumes() -> void:
	AudioServer.set_bus_volume_db(_master_bus, linear_to_db(master_volume))
	if _music_bus > 0:
		AudioServer.set_bus_volume_db(_music_bus, linear_to_db(music_volume))
	if _sfx_bus > 0:
		AudioServer.set_bus_volume_db(_sfx_bus, linear_to_db(sfx_volume))


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	apply_volumes()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	apply_volumes()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	apply_volumes()


func play_music(track_name: String, _fade_duration: float = 1.0) -> void:
	# Stub - to be implemented with actual audio files
	push_warning("[AudioManager] play_music() is a stub: " + track_name)
	current_music = track_name
	music_changed.emit(track_name)


func stop_music(_fade_duration: float = 1.0) -> void:
	# Stub
	push_warning("[AudioManager] stop_music() is a stub")
	current_music = ""


func play_sfx(sfx_name: String, _position: Vector3 = Vector3.ZERO) -> void:
	# Stub - to be implemented with actual audio files
	# In full implementation, would instantiate AudioStreamPlayer3D
	sfx_played.emit(sfx_name)


func play_ui_sfx(sfx_name: String) -> void:
	# Stub - for 2D UI sounds
	sfx_played.emit(sfx_name)
