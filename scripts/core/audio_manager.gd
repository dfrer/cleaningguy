extends Node
class_name AudioManager
## Manages music, SFX, and ambient audio

## Audio bus names
const BUS_MASTER: String = "Master"
const BUS_MUSIC: String = "Music"
const BUS_SFX: String = "SFX"
const BUS_AMBIENT: String = "Ambient"

## Music player
var music_player: AudioStreamPlayer = null

## SFX players pool
var sfx_pool: Array[AudioStreamPlayer] = []
var sfx_pool_size: int = 10

## Ambient player
var ambient_player: AudioStreamPlayer = null

## Current music
var current_music_id: String = ""


func _ready() -> void:
	_setup_audio_players()
	_setup_audio_buses()


## Setup audio players
func _setup_audio_players() -> void:
	# Music player
	music_player = AudioStreamPlayer.new()
	music_player.bus = BUS_MUSIC
	add_child(music_player)
	
	# Ambient player
	ambient_player = AudioStreamPlayer.new()
	ambient_player.bus = BUS_AMBIENT
	add_child(ambient_player)
	
	# SFX pool
	for i in sfx_pool_size:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = BUS_SFX
		add_child(player)
		sfx_pool.append(player)


## Setup audio buses (create if needed)
func _setup_audio_buses() -> void:
	# Check if buses exist, otherwise use Master
	if AudioServer.get_bus_index(BUS_MUSIC) < 0:
		var idx: int = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_MUSIC)
	
	if AudioServer.get_bus_index(BUS_SFX) < 0:
		var idx: int = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_SFX)
	
	if AudioServer.get_bus_index(BUS_AMBIENT) < 0:
		var idx: int = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_AMBIENT)


## Play music
func play_music(music_id: String, fade_duration: float = 1.0) -> void:
	if current_music_id == music_id:
		return
	
	current_music_id = music_id
	
	# TODO: Load actual music file
	# For now, placeholder
	var stream: AudioStream = null  # = load("res://audio/music/" + music_id + ".ogg")
	
	if not stream:
		return
	
	# Fade out old music
	if music_player.playing:
		var tween: Tween = create_tween()
		tween.tween_property(music_player, "volume_db", -80, fade_duration)
		await tween.finished
	
	# Play new music
	music_player.stream = stream
	music_player.volume_db = -80
	music_player.play()
	
	# Fade in
	var tween: Tween = create_tween()
	tween.tween_property(music_player, "volume_db", 0, fade_duration)


## Stop music
func stop_music(fade_duration: float = 1.0) -> void:
	if not music_player.playing:
		return
	
	var tween: Tween = create_tween()
	tween.tween_property(music_player, "volume_db", -80, fade_duration)
	await tween.finished
	music_player.stop()
	current_music_id = ""


## Play SFX
func play_sfx(sfx_id: String, volume_db: float = 0.0) -> void:
	# Find available player
	var player: AudioStreamPlayer = null
	for p in sfx_pool:
		if not p.playing:
			player = p
			break
	
	if not player:
		player = sfx_pool[0]  # Reuse first player
	
	# TODO: Load actual SFX file
	# For now, placeholder
	var stream: AudioStream = null  # = load("res://audio/sfx/" + sfx_id + ".ogg")
	
	if stream:
		player.stream = stream
		player.volume_db = volume_db
		player.play()


## Play ambient audio for location
func play_ambient(location_type: String) -> void:
	# TODO: Load ambient based on location
	# For now, placeholder
	pass


## Stop ambient
func stop_ambient() -> void:
	if ambient_player.playing:
		ambient_player.stop()


## Set volume for a bus
func set_volume(bus_name: String, volume: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(volume))


## Get volume for a bus
func get_volume(bus_name: String) -> float:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		return db_to_linear(AudioServer.get_bus_volume_db(idx))
	return 1.0


## Mute/unmute a bus
func set_muted(bus_name: String, muted: bool) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_mute(idx, muted)
