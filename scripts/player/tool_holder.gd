extends Node3D
## Tool Holder
## Manages equipped tool and handles tool usage

signal tool_equipped(tool_id: String)
signal tool_unequipped()
signal tool_used(tool_id: String)

@onready var tool_mesh: MeshInstance3D = $ToolMesh

var equipped_tool_id: String = ""
var equipped_tool_data: Dictionary = {}
var is_using_tool: bool = false

# Bob animation for tool use
var use_bob_time: float = 0.0
var original_position: Vector3


func _ready() -> void:
	original_position = position


func _process(delta: float) -> void:
	# Tool use animation
	if is_using_tool:
		use_bob_time += delta * 10.0
		var bob_offset := sin(use_bob_time) * 0.05
		position = original_position + Vector3(0, bob_offset, bob_offset * 0.5)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("use_tool") and equipped_tool_id != "":
		start_using_tool()
	elif event.is_action_released("use_tool"):
		stop_using_tool()


func equip_tool(tool_id: String) -> void:
	if tool_id == equipped_tool_id:
		return
	
	# Unequip current tool first
	if equipped_tool_id != "":
		unequip_tool()
	
	# Load tool data
	equipped_tool_data = DataManager.get_tool(tool_id)
	if equipped_tool_data.is_empty():
		push_warning("[ToolHolder] Unknown tool: " + tool_id)
		return
	
	equipped_tool_id = tool_id
	
	# Set up tool mesh (placeholder box for now)
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.1, 0.1, 0.3)
	tool_mesh.mesh = box_mesh
	tool_mesh.visible = true
	
	tool_equipped.emit(tool_id)
	EventBus.tool_equipped.emit(tool_id)


func unequip_tool() -> void:
	if equipped_tool_id == "":
		return
	
	equipped_tool_id = ""
	equipped_tool_data = {}
	tool_mesh.mesh = null
	tool_mesh.visible = false
	
	tool_unequipped.emit()
	EventBus.tool_unequipped.emit()


func start_using_tool() -> void:
	if equipped_tool_id == "" or is_using_tool:
		return
	
	is_using_tool = true
	use_bob_time = 0.0
	
	tool_used.emit(equipped_tool_id)
	EventBus.cleaning_started.emit(null)  # Will pass target later


func stop_using_tool() -> void:
	is_using_tool = false
	position = original_position
	
	EventBus.cleaning_stopped.emit()


func get_tool_effectiveness() -> Dictionary:
	if equipped_tool_data.is_empty():
		return {}
	
	return equipped_tool_data.get("effectiveness", {})


func get_tool_properties() -> Dictionary:
	return {
		"tool_id": equipped_tool_id,
		"absorbency": equipped_tool_data.get("absorbency", 50),
		"stiffness": equipped_tool_data.get("stiffness", 50),
		"tool_type": equipped_tool_data.get("tool_type", "generic")
	}


func is_tool_equipped() -> bool:
	return equipped_tool_id != ""
