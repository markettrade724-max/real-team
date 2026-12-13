shader_type canvas_item;

uniform float identity_decay : hint_range(0.0, 1.0) = 0.3;
uniform float hunter_proximity : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

float random(vec2 st) {
	return fract(sin(dot(st.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float time = TIME * (1.0 + hunter_proximity * 5.0);
	float glitch_intensity = identity_decay * 0.05 + hunter_proximity * 0.15;
	
	float slice = floor(uv.y * 40.0);
	float noise_val = random(vec2(slice, floor(time)));
	if (noise_val < glitch_intensity) {
		uv.x += (random(vec2(time, slice)) - 0.5) * glitch_intensity * 0.5;
	}
	
	vec2 offset = vec2(glitch_intensity * 0.02, 0.0);
	float r = texture(screen_texture, uv + offset).r;
	float g = texture(screen_texture, uv).g;
	float b = texture(screen_texture, uv - offset).b;
	
	vec3 color = vec3(r, g, b);
	
	float vignette = uv.x * uv.y * (1.0 - uv.x) * (1.0 - uv.y);
	vignette = clamp(pow(16.0 * vignette, 0.25 + hunter_proximity * 0.5), 0.0, 1.0);
	color *= mix(vec3(0.1, 0.0, 0.2), vec3(1.0), vignette);
	
	float scanline = sin(uv.y * 600.0) * 0.04;
	color -= scanline;
	
	COLOR = vec4(color, 1.0);
}