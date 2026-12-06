shader_type spatial;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D decay_texture : hint_default_black;
uniform float aberration_intensity : hint_range(0.0, 0.1) = 0.02;
uniform float time_scale = 2.0;

float voronoi(vec2 uv) {
	vec2 n = floor(uv);
	vec2 f = fract(uv);
	float m = 1.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 p = vec2(float(x), float(y));
			vec2 o = sin(n + p * 123.45) * 0.5 + 0.5;
			float d = length(p + o - f);
			m = min(m, d);
		}
	}
	return m;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float decay = texture(decay_texture, uv).r;
	float v = voronoi(uv * 10.0 + TIME * time_scale);
	
	vec2 displacement = vec2(v * decay * aberration_intensity);
	
	float r = texture(screen_texture, uv + displacement).r;
	float g = texture(screen_texture, uv).g;
	float b = texture(screen_texture, uv - displacement).b;
	
	ALBEDO = vec3(r, g, b);
}