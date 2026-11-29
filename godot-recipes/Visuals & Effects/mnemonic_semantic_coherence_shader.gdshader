shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

uniform float coherence_strength : hint_range(0.0, 1.0) = 1.0; // 1.0 = full coherence, 0.0 = no coherence
uniform float paradox_intensity : hint_range(0.0, 10.0) = 2.0; // Overall strength of visual distortion
uniform float distortion_speed : hint_range(0.1, 5.0) = 1.0;   // Speed of distortion animation
uniform float distortion_scale : hint_range(0.1, 10.0) = 2.0;  // Scale of noise pattern for displacement
uniform vec4 base_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D noise_texture; // A grayscale noise texture for distortion patterns

void vertex() {
	float inverse_coherence = 1.0 - coherence_strength;
	
	// Calculate noise value based on world position and time
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 uv_noise = world_pos.xz * distortion_scale + TIME * distortion_speed;
	float noise_val = texture(noise_texture, uv_noise).r;
	
	// Generate a chaotic displacement direction using multiple noise samples
	vec3 displacement_direction = normalize(
		vec3(
			texture(noise_texture, uv_noise * 1.0).r,
			texture(noise_texture, uv_noise * 1.5).g,
			texture(noise_texture, uv_noise * 2.0).b
		) * 2.0 - 1.0
	);
	
	// Apply vertex displacement, stronger with less coherence
	VERTEX += displacement_direction * noise_val * paradox_intensity * inverse_coherence;
}

void fragment() {
	float inverse_coherence = 1.0 - coherence_strength;
	
	// Base color and alpha
	ALBEDO = base_color.rgb;
	ALPHA = base_color.a;
	
	// Visual inconsistencies: make parts transparent or flicker
	if (inverse_coherence > 0.01) {
		vec2 screen_uv = SCREEN_UV;
		float flicker_noise = texture(noise_texture, screen_uv * 5.0 + TIME * 2.0).r;
		
		// Simulate "illusory gaps" by reducing alpha in noisy patterns
		float dissolve_threshold = 0.5 + (flicker_noise * 0.4 - 0.2) * inverse_coherence;
		if (flicker_noise < dissolve_threshold * inverse_coherence * 2.0) {
			ALPHA *= (1.0 - inverse_coherence * 0.8); // More transparency with less coherence
		}
		
		// Apply a subtle color shift for the paradox effect
		ALBEDO = mix(ALBEDO, vec3(0.8, 0.2, 0.1), inverse_coherence * 0.3); // Reddish tint for decay
	}
}
