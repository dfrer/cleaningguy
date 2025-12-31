extends CharacterBody3D
## First-person player controller
## Handles movement, mouse look, and interaction

# Movement settings
@export var move_speed: float = 5.0
@export var sprint_speed: float = 8.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.002

# Head bob settings
@export var head_bob_enabled: bool = true
@export var head_bob_speed: float = 14.0
@export var head_bob_amount: float = 0.05

# Node references
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interaction_ray: RayCast3D = $Head/InteractionRay
@onready var tool_holder: Node3D = $Head/ToolHolder

# State
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var head_bob_time: float = 0.0
var is_sprinting: bool = false

# Interaction
var current_interactable: Node = null


func _ready() -> void:
	# Capture mouse for FPS controls
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _input(event: InputEvent) -> void:
	# Mouse look
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-89), deg_to_rad(89))
	
	# Toggle mouse capture
	if event.is_action_pressed("pause"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	
	# Interaction
	if event.is_action_pressed("interact"):
		try_interact()


func _physics_process(delta: float) -> void:
	# Apply gravity
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	# Jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	
	# Get movement input
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	# Determine speed
	var current_speed := sprint_speed if is_sprinting else move_speed
	
	# Apply movement
	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
		
		# Head bob
		if head_bob_enabled and is_on_floor():
			head_bob_time += delta * head_bob_speed
			camera.transform.origin.y = sin(head_bob_time) * head_bob_amount
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)
		
		# Reset head bob
		camera.transform.origin.y = move_toward(camera.transform.origin.y, 0, delta * 2)
	
	move_and_slide()
	
	# Check for interactables
	check_interaction_ray()


func check_interaction_ray() -> void:
	if interaction_ray.is_colliding():
		var collider := interaction_ray.get_collider()
		if collider != current_interactable:
			# New interactable
			if collider.has_method("get_interaction_prompt"):
				current_interactable = collider
				# TODO: Show interaction prompt in HUD
			else:
				current_interactable = null
	else:
		current_interactable = null


func try_interact() -> void:
	if current_interactable and current_interactable.has_method("interact"):
		current_interactable.interact(self)


func get_look_direction() -> Vector3:
	return -camera.global_transform.basis.z


func get_aim_point() -> Vector3:
	if interaction_ray.is_colliding():
		return interaction_ray.get_collision_point()
	else:
		return camera.global_position + get_look_direction() * 10.0
