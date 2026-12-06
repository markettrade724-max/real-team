shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float time_distortion : hint_range(-10.0, 10.0) = 0.0;
uniform vec3 ghost_position = vec3(0.0);
uniform float memory_decay : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	vec4 world_pos = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float dist = length(world_pos.xyz - ghost_position);
	if (dist < 5.0) {
		VERTEX += NORMAL * sin(TIME * 10.0 + dist) * time_distortion * 0.2;
	}
}

void fragment() {
	vec2 base_uv = UV;
	vec4 tex_color = texture(SCREEN_TEXTURE, SCREEN_UV + vec2(time_distortion * 0.01, 0.0));
	vec3 final_color = mix(tex_color.rgb, vec3(0.1, 0.05, 0.2), memory_decay);
	ROUGHNESS = 0.4;
	ALBEDO = final_color;
}