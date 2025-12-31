extends Control
class_name OptionsMenu
## Options menu with audio, graphics, and controls tabs

signal closed()

## UI nodes
@onready var tab_container: TabContainer = $Panel/TabContainer
@onready var master_slider: HSlider = $Panel/TabContainer/Audio/MasterSlider
@onready var music_slider: HSlider = $Panel/TabContainer/Audio/MusicSlider
@onready var sfx_slider: HSlider = $Panel/TabContainer/Audio/SFXSlider
@onready var apply_btn: Button = $Panel/ApplyBtn
@onready var back_btn: Button = $Panel/BackBtn

## Settings values
var settings: Dictionary = {
	"master_volume": 1.0,
	"music_volume": 1.0,
	"sfx_volume": 1.0
}


func _ready() -> void:
	hide()
	_load_settings()
	_connect_buttons()
	_update_sliders()


func _connect_buttons() -> void:
	if apply_btn:
		apply_btn.pressed.connect(_on_apply)
	if back_btn:
		back_btn.pressed.connect(_on_back)
	if master_slider:
		master_slider.value_changed.connect(_on_master_changed)
	if music_slider:
		music_slider.value_changed.connect(_on_music_changed)
	if sfx_slider:
		sfx_slider.value_changed.connect(_on_sfx_changed)


## Open options
func open() -> void:
	_load_settings()
	_update_sliders()
	show()


## Close options
func close() -> void:
	hide()
	closed.emit()


## Update sliders to match settings
func _update_sliders() -> void:
	if master_slider:
		master_slider.value = settings["master_volume"] * 100
	if music_slider:
		music_slider.value = settings["music_volume"] * 100
	if sfx_slider:
		sfx_slider.value = settings["sfx_volume"] * 100


## Slider callbacks
func _on_master_changed(value: float) -> void:
	settings["master_volume"] = value / 100.0

func _on_music_changed(value: float) -> void:
	settings["music_volume"] = value / 100.0

func _on_sfx_changed(value: float) -> void:
	settings["sfx_volume"] = value / 100.0


## Apply settings
func _on_apply() -> void:
	_save_settings()
	_apply_audio_settings()


## Go back
func _on_back() -> void:
	close()


## Apply audio to audio buses
func _apply_audio_settings() -> void:
	var master_idx: int = AudioServer.get_bus_index("Master")
	var music_idx: int = AudioServer.get_bus_index("Music")
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(settings["master_volume"]))
	if music_idx >= 0:
		AudioServer.set_bus_volume_db(music_idx, linear_to_db(settings["music_volume"]))
	if sfx_idx >= 0:
		AudioServer.set_bus_volume_db(sfx_idx, linear_to_db(settings["sfx_volume"]))


## Save settings to file
func _save_settings() -> void:
	var file: FileAccess = FileAccess.open("user://settings.cfg", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(settings))
		file.close()


## Load settings from file
func _load_settings() -> void:
	if FileAccess.file_exists("user://settings.cfg"):
		var file: FileAccess = FileAccess.open("user://settings.cfg", FileAccess.READ)
		if file:
			var json: JSON = JSON.new()
			if json.parse(file.get_as_text()) == OK:
				settings = json.data
			file.close()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		close()
