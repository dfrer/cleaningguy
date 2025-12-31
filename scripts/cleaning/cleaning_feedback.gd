extends Node3D
class_name CleaningFeedback
## Handles visual and audio feedback during cleaning
## Creates particles, sounds, and UI indicators

## Particle scenes (created dynamically)
var scrub_particles: GPUParticles3D
var sparkle_particles: GPUParticles3D
var foam_particles: GPUParticles3D
var spray_particles: GPUParticles3D

## Audio players
var audio_scrub: AudioStreamPlayer3D
var audio_spray: AudioStreamPlayer3D
var audio_clean: AudioStreamPlayer3D

## Current feedback state
var is_showing_feedback: bool = false
var current_effectiveness: float = 0.0


func _ready() -> void:
	_create_particles()
	_create_audio_players()


## Create particle systems
func _create_particles() -> void:
	# Scrub particles (dirt coming off)
	scrub_particles = GPUParticles3D.new()
	scrub_particles.name = "ScrubParticles"
	scrub_particles.emitting = false
	scrub_particles.amount = 20
	scrub_particles.lifetime = 0.5
	scrub_particles.one_shot = false
	add_child(scrub_particles)
	
	# Sparkle particles (clean surface)
	sparkle_particles = GPUParticles3D.new()
	sparkle_particles.name = "SparkleParticles"
	sparkle_particles.emitting = false
	sparkle_particles.amount = 10
	sparkle_particles.lifetime = 0.8
	sparkle_particles.one_shot = true
	add_child(sparkle_particles)
	
	# Foam particles (soap)
	foam_particles = GPUParticles3D.new()
	foam_particles.name = "FoamParticles"
	foam_particles.emitting = false
	foam_particles.amount = 15
	foam_particles.lifetime = 1.0
	add_child(foam_particles)
	
	# Spray particles (mist)
	spray_particles = GPUParticles3D.new()
	spray_particles.name = "SprayParticles"
	spray_particles.emitting = false
	spray_particles.amount = 30
	spray_particles.lifetime = 0.3
	add_child(spray_particles)


## Create audio players
func _create_audio_players() -> void:
	audio_scrub = AudioStreamPlayer3D.new()
	audio_scrub.name = "AudioScrub"
	add_child(audio_scrub)
	
	audio_spray = AudioStreamPlayer3D.new()
	audio_spray.name = "AudioSpray"
	add_child(audio_spray)
	
	audio_clean = AudioStreamPlayer3D.new()
	audio_clean.name = "AudioClean"
	add_child(audio_clean)


## Show cleaning feedback at position
func show_cleaning_feedback(world_position: Vector3, effectiveness: float, chemical_type: String = "") -> void:
	global_position = world_position
	current_effectiveness = effectiveness
	is_showing_feedback = true
	
	# Start scrub particles
	scrub_particles.emitting = true
	
	# Show foam if using soap
	if "surfactant" in chemical_type or "soap" in chemical_type:
		foam_particles.emitting = true
	
	# Play scrub sound
	# TODO: Load actual audio
	# audio_scrub.play()


## Show spray feedback
func show_spray_feedback(world_position: Vector3, direction: Vector3) -> void:
	global_position = world_position
	spray_particles.emitting = true
	
	# Rotate particles to face spray direction
	if direction.length() > 0.1:
		look_at(world_position + direction)
	
	# Play spray sound
	# audio_spray.play()


## Show clean complete sparkle
func show_clean_complete(world_position: Vector3) -> void:
	global_position = world_position
	sparkle_particles.emitting = true
	
	# Play clean chime
	# audio_clean.play()


## Stop all feedback
func stop_feedback() -> void:
	is_showing_feedback = false
	scrub_particles.emitting = false
	foam_particles.emitting = false


## Update feedback intensity based on effectiveness
func update_effectiveness(effectiveness: float) -> void:
	current_effectiveness = effectiveness
	
	# Could adjust particle rate based on effectiveness
	# Higher effectiveness = more visible particles


## Get effectiveness indicator color
func get_effectiveness_color(effectiveness: float) -> Color:
	if effectiveness < 0.3:
		return Color.RED  # Not effective
	elif effectiveness < 0.7:
		return Color.YELLOW  # Somewhat effective
	elif effectiveness < 1.0:
		return Color.GREEN  # Effective
	else:
		return Color.CYAN  # Very effective


## Get effectiveness text for UI
func get_effectiveness_text(effectiveness: float) -> String:
	if effectiveness < 0.3:
		return "Not very effective..."
	elif effectiveness < 0.7:
		return "Making progress"
	elif effectiveness < 1.0:
		return "Working well!"
	else:
		return "Perfect match!"
