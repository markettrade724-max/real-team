shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture;
uniform sampler2D memory_atlas;
uniform float memory_integrity = 1.0; // 0.0 (fully forgotten) to 1.0 (perfect memory)
uniform float trauma_level = 0.0;     // 0.0 (no trauma) to 1.0 (high trauma)
uniform float bleed_speed = 1.0;      // Speed of the flickering effect
uniform float bleed_intensity = 0.5;  // Max opacity of the bleed effect

// A simple pseudo-random hash function for noise generation
float hash12(vec2 p) {
	vec3 p3  = fract(p.xyx * .1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec4 screen_color = texture(screen_texture, uv);

	// Generate a base noise value for determining bleed zones
	float noise_val = hash12(uv * 10.0 + TIME * bleed_speed);

	// Calculate an effective threshold for bleed based on memory integrity and trauma.
	// Lower memory integrity or higher trauma leads to a lower threshold, meaning more bleed zones.
	float effective_bleed_threshold = mix(0.8, 0.2, 1.0 - memory_integrity); // Integrity: 1.0 -> 0.8, 0.0 -> 0.2
	effective_bleed_threshold = mix(effective_bleed_threshold, 0.0, trauma_level); // Trauma: 0.0 -> current, 1.0 -> 0.0

	// Create a binary mask: 1.0 if in a bleed zone, 0.0 otherwise
	float bleed_mask = step(effective_bleed_threshold, noise_val);

	// Apply the bleed effect only within the determined zones
	if (bleed_mask > 0.5) {
		// Generate a chaotic UV offset for sampling the memory_atlas, making fragments appear distorted
		vec2 memory_uv_offset = vec2(hash12(uv * 20.0 + TIME * bleed_speed * 1.5) - 0.5,
		                             hash12(uv * 30.0 + TIME * bleed_speed * 2.0) - 0.5) * 0.1;

		// Sample the memory_atlas with distorted UVs
		vec4 memory_color = texture(memory_atlas, fract(uv + memory_uv_offset));

		// Determine the final blend factor for the bleed effect.
		// It's stronger with lower memory integrity and higher trauma.
		float final_bleed_factor = bleed_mask * bleed_intensity * (1.0 - memory_integrity + trauma_level);
		final_bleed_factor = clamp(final_bleed_factor, 0.0, 1.0);

		// Blend the screen color with the memory fragment color
		COLOR = mix(screen_color, memory_color, final_bleed_factor);
	} else {
		// Outside bleed zones, render the screen normally
		COLOR = screen_color;
	}
}
