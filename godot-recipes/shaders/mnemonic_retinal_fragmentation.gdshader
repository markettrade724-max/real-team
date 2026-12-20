shader_type canvas_item;

uniform float fragmentation_intensity : hint_range(0.0, 1.0) = 0.5;
uniform float chromatic_strength : hint_range(0.0, 0.05) = 0.015;
uniform float time_scale : hint_range(0.1, 5.0) = 1.0;

// Fast procedural hash for Voronoi cell displacement
vec2 random2(vec2 st) {
	st = vec2(dot(st, vec2(127.1, 311.7)), dot(st, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(st) * 43758.5453123);
}

float voronoi(vec2 st) {
	vec2 n = floor(st);
	vec2 f = fract(st);
	float m_dist = 1.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 neighbor = vec2(float(x), float(y));
			vec2 point = random2(n + neighbor);
			point = 0.5 + 0.5 * sin(TIME * time_scale + 6.2831 * point);
			vec2 diff = neighbor + point - f;
			float dist = length(diff);
			m_dist = min(m_dist, dist);
		}
	}
	return m_dist;
}

void fragment() {
	vec2 uv = UV;
	float v = voronoi(uv * 8.0);
	
	// Shear UV boundaries based on Voronoi cells when fragmentation is active
	vec2 shear_uv = uv + (vec2(v) - 0.5) * fragmentation_intensity * 0.1;
	
	// Derivative-Based Chromatic Aberration splitting RGB channels
	vec2 red_offset = vec2(chromatic_strength * fragmentation_intensity, 0.0);
	vec2 blue_offset = vec2(-chromatic_strength * fragmentation_intensity, 0.0);
	
	float r = texture(TEXTURE, shear_uv + red_offset).r;
	float g = texture(TEXTURE, shear_uv).g;
	float b = texture(TEXTURE, shear_uv - blue_offset).b;
	float a = texture(TEXTURE, shear_uv).a;
	
	COLOR = vec4(r, g, b, a);
}