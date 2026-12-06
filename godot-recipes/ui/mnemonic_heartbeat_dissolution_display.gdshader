shader_type canvas_item;

uniform float identity_loss : hint_range(0.0, 1.0) = 0.0;
uniform float hunter_proximity : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D noise_texture : hint_default_white;

float random(vec2 st) {
	return fract(sin(dot(st.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}

void fragment() {
	vec2 uv = UV;
	float total_decay = clamp(identity_loss + hunter_proximity * 0.8, 0.0, 1.0);
	
	vec4 noise = texture(noise_texture, uv * 4.0 + TIME * 2.0);
	float erode = step(noise.r, total_decay);
	
	if (erode > 0.5) {
		discard;
	}
	
	vec2 offset = vec2(0.02 * total_decay * (random(vec2(TIME)) - 0.5), 0.0);
	float r = texture(TEXTURE, uv + offset).r;
	float g = texture(TEXTURE, uv).g;
	float b = texture(TEXTURE, uv - offset).b;
	float a = texture(TEXTURE, uv).a;
	
	COLOR = vec4(r, g, b, a * (1.0 - total_decay * 0.5));
}