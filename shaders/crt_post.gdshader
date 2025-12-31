shader_type canvas_item;

// PS1 CRT Post-Process Effect (Optional)
// Features: Scanlines, slight color bleed, vignette

uniform float scanline_intensity : hint_range(0.0, 1.0) = 0.3;
uniform float scanline_count : hint_range(100.0, 800.0) = 240.0;
uniform float vignette_intensity : hint_range(0.0, 1.0) = 0.2;
uniform float color_bleed : hint_range(0.0, 0.01) = 0.002;

void fragment() {
	vec2 uv = UV;
	
	// Color bleed (chromatic aberration)
	float r = texture(TEXTURE, uv + vec2(color_bleed, 0.0)).r;
	float g = texture(TEXTURE, uv).g;
	float b = texture(TEXTURE, uv - vec2(color_bleed, 0.0)).b;
	vec3 color = vec3(r, g, b);
	
	// Scanlines
	float scanline = sin(uv.y * scanline_count * 3.14159) * 0.5 + 0.5;
	scanline = mix(1.0, scanline, scanline_intensity);
	color *= scanline;
	
	// Vignette
	vec2 center = uv - 0.5;
	float vignette = 1.0 - dot(center, center) * vignette_intensity * 2.0;
	color *= vignette;
	
	COLOR = vec4(color, 1.0);
}
