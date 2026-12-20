shader_type canvas_item;

uniform float identity_loss : hint_range(0.0, 1.0) = 0.0;
uniform float aberration_intensity : hint_range(0.0, 0.1) = 0.02;
uniform vec2 shatter_center = vec2(0.5, 0.5);
uniform float shatter_radius : hint_range(0.0, 1.0) = 0.0;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 center_dir = uv - shatter_center;
	float dist = length(center_dir);

	if (dist < shatter_radius) {
		uv += normalize(center_dir) * (shatter_radius - dist) * 0.1;
	}

	float shear = sin(uv.y * 50.0 + identity_loss * 20.0) * identity_loss * 0.05;
	uv.x += shear;

	float current_aberration = aberration_intensity * (1.0 + identity_loss * 4.0);
	
	float r = texture(SCREEN_TEXTURE, uv + vec2(current_aberration, 0.0)).r;
	float g = texture(SCREEN_TEXTURE, uv).g;
	float b = texture(SCREEN_TEXTURE, uv - vec2(current_aberration, 0.0)).b;
	
	float vignette = smoothstep(0.8, 0.2, length(SCREEN_UV - vec2(0.5)));
	
	COLOR = vec4(r, g, b, 1.0) * mix(vec4(1.0), vec4(0.8, 0.2, 0.2, 1.0), identity_loss * (1.0 - vignette));
}