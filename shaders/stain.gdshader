shader_type spatial;
render_mode unshaded;

// Stain overlay shader for cleanable surfaces
// Supports intensity-based visibility and color tinting

uniform sampler2D stain_texture : source_color, filter_nearest;
uniform vec4 stain_color : source_color = vec4(0.4, 0.3, 0.2, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 1.0;
uniform vec2 uv_offset = vec2(0.0);
uniform vec2 uv_scale = vec2(1.0);

void fragment() {
	vec2 adjusted_uv = UV * uv_scale + uv_offset;
	vec4 tex_color = texture(stain_texture, adjusted_uv);
	
	// Apply stain color tint
	vec3 final_color = tex_color.rgb * stain_color.rgb;
	
	// Intensity controls opacity
	float final_alpha = tex_color.a * stain_color.a * intensity;
	
	ALBEDO = final_color;
	ALPHA = final_alpha;
}
