shader_type spatial;
render_mode unshaded;

// Distance fog shader for PS1 aesthetic
// Creates atmospheric fog that fades objects into the background

uniform vec4 fog_color : source_color = vec4(0.5, 0.55, 0.6, 1.0);
uniform float fog_start : hint_range(0.0, 50.0) = 5.0;
uniform float fog_end : hint_range(1.0, 100.0) = 30.0;
uniform float fog_density : hint_range(0.0, 1.0) = 0.5;
uniform bool height_fog_enabled = true;
uniform float height_fog_start : hint_range(-10.0, 10.0) = 0.0;
uniform float height_fog_density : hint_range(0.0, 1.0) = 0.3;

varying float fog_amount;
varying float height_fog_amount;

void vertex() {
	// Calculate distance-based fog
	vec4 world_pos = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float distance = length(world_pos.xyz - CAMERA_POSITION_WORLD);
	fog_amount = clamp((distance - fog_start) / (fog_end - fog_start), 0.0, 1.0);
	fog_amount *= fog_density;
	
	// Calculate height-based fog
	if (height_fog_enabled) {
		height_fog_amount = clamp((height_fog_start - world_pos.y) / 5.0, 0.0, 1.0);
		height_fog_amount *= height_fog_density;
	} else {
		height_fog_amount = 0.0;
	}
}

void fragment() {
	// Combine distance and height fog
	float total_fog = clamp(fog_amount + height_fog_amount, 0.0, 1.0);
	
	ALBEDO = fog_color.rgb;
	ALPHA = total_fog;
}
