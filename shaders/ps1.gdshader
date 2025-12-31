shader_type spatial;
render_mode unshaded, vertex_lighting;

// PS1 Aesthetic Shader
// Features: Vertex snapping (jitter), affine texture mapping, color banding

uniform sampler2D albedo_texture : source_color, filter_nearest;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float vertex_snap_strength : hint_range(0.0, 1.0) = 0.5;
uniform float color_depth : hint_range(1.0, 32.0) = 16.0;
uniform float affine_strength : hint_range(0.0, 1.0) = 1.0;

// Vertex snapping resolution (lower = more snapping)
const float SNAP_RESOLUTION = 160.0;

varying vec3 vertex_world;
varying float vertex_depth;

void vertex() {
	// Get vertex position in clip space
	vec4 clip_pos = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	
	// Vertex snapping (PS1 jitter effect)
	if (vertex_snap_strength > 0.0) {
		vec2 snap_res = vec2(SNAP_RESOLUTION) * (1.0 - vertex_snap_strength * 0.5);
		clip_pos.xy = floor(clip_pos.xy * snap_res / clip_pos.w) * clip_pos.w / snap_res;
	}
	
	// Store depth for affine correction
	vertex_depth = clip_pos.w;
	vertex_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	
	// Apply affine texture mapping (divide UVs by w for perspective-incorrect mapping)
	if (affine_strength > 0.0) {
		UV *= mix(1.0, clip_pos.w, affine_strength);
	}
	
	POSITION = clip_pos;
}

void fragment() {
	// Correct UV for affine mapping
	vec2 corrected_uv = UV;
	if (affine_strength > 0.0) {
		corrected_uv = UV / mix(1.0, vertex_depth, affine_strength);
	}
	
	// Sample texture with nearest filtering
	vec4 tex_color = texture(albedo_texture, corrected_uv);
	vec4 final_color = tex_color * albedo_color;
	
	// Color banding (reduce color depth)
	final_color.rgb = floor(final_color.rgb * color_depth) / color_depth;
	
	ALBEDO = final_color.rgb;
	ALPHA = final_color.a;
}
