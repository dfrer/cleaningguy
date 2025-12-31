extends Node
class_name StainSpawner
## Utility for spawning stains on surfaces based on job templates

## Spawn stains on a surface based on job template
static func spawn_stains_for_job(surface: CleanableSurface, job_data: Dictionary) -> Array[Stain]:
	var spawned_stains: Array[Stain] = []
	
	var stain_types: Array = job_data.get("stain_types", ["dust"])
	var stain_count: Dictionary = job_data.get("stain_count", {"min": 5, "max": 10})
	
	var min_count: int = stain_count.get("min", 5)
	var max_count: int = stain_count.get("max", 10)
	var count: int = randi_range(min_count, max_count)
	
	for i in count:
		# Pick random stain type from job's stain pool
		var stain_type: String = stain_types[randi() % stain_types.size()]
		
		# Random position on surface (assuming unit scale, adjust based on mesh)
		var pos: Vector3 = Vector3(
			randf_range(-1.0, 1.0),
			0.01,  # Slightly above surface
			randf_range(-1.0, 1.0)
		)
		
		# Random intensity (weighted toward higher for more challenge)
		var stain_intensity: float = randf_range(0.5, 1.0)
		
		var stain: Stain = surface.add_stain(stain_type, pos, stain_intensity)
		spawned_stains.append(stain)
	
	return spawned_stains


## Spawn a single random stain
static func spawn_random_stain(surface: CleanableSurface, possible_types: Array = []) -> Stain:
	if possible_types.is_empty():
		possible_types = ["dust", "grease", "mud", "coffee"]
	
	var stain_type: String = possible_types[randi() % possible_types.size()]
	var pos: Vector3 = Vector3(
		randf_range(-1.0, 1.0),
		0.01,
		randf_range(-1.0, 1.0)
	)
	var stain_intensity: float = randf_range(0.3, 1.0)
	
	return surface.add_stain(stain_type, pos, stain_intensity)


## Spawn stains in a pattern (e.g., splatter)
static func spawn_splatter(
	surface: CleanableSurface,
	center: Vector3,
	stain_type: String,
	count: int = 5,
	radius: float = 0.5
) -> Array[Stain]:
	var spawned: Array[Stain] = []
	
	# Main stain at center
	var main_stain: Stain = surface.add_stain(stain_type, center, 1.0)
	spawned.append(main_stain)
	
	# Surrounding splatter
	for i in count - 1:
		var angle: float = randf() * TAU
		var dist: float = randf_range(0.1, radius)
		var offset: Vector3 = Vector3(cos(angle) * dist, 0, sin(angle) * dist)
		var splatter_intensity: float = randf_range(0.2, 0.7)
		
		var stain: Stain = surface.add_stain(stain_type, center + offset, splatter_intensity)
		spawned.append(stain)
	
	return spawned


## Spawn stains in a line (e.g., drip trail)
static func spawn_trail(
	surface: CleanableSurface,
	start: Vector3,
	end: Vector3,
	stain_type: String,
	count: int = 4
) -> Array[Stain]:
	var spawned: Array[Stain] = []
	
	for i in count:
		var t: float = float(i) / float(count - 1) if count > 1 else 0.5
		var pos: Vector3 = start.lerp(end, t)
		
		# Add slight random offset
		pos.x += randf_range(-0.05, 0.05)
		pos.z += randf_range(-0.05, 0.05)
		
		# Intensity decreases along trail
		var stain_intensity: float = lerp(1.0, 0.3, t)
		
		var stain: Stain = surface.add_stain(stain_type, pos, stain_intensity)
		spawned.append(stain)
	
	return spawned


## Get stain types appropriate for a surface type
static func get_appropriate_stains_for_surface(surface_type: String) -> Array:
	match surface_type:
		"glass":
			return ["dust", "hard_water", "bird_droppings"]
		"tile":
			return ["soap_scum", "mold", "mildew", "grease", "lime_scale"]
		"wood":
			return ["dust", "coffee", "wine", "wax", "mud"]
		"metal":
			return ["rust", "grease", "oil", "hard_water"]
		"fabric", "carpet":
			return ["coffee", "wine", "mud", "pet_urine", "dust"]
		"concrete":
			return ["oil", "grease", "mud", "graffiti", "gum"]
		"porcelain":
			return ["lime_scale", "soap_scum", "mold"]
		_:
			return ["dust", "mud", "grease"]
