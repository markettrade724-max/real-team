#version 450
layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;
layout(set = 0, binding = 0, std430) buffer VertexBuffer {
	vec4 vertices[];
};
layout(set = 0, binding = 1, std430) buffer IdentityPool {
	float identity_health;
	float dissipation_rate;
};
layout(push_constant, std430) uniform Params {
	uint vertex_count;
	float time;
	float attack_intensity;
} params;
void main() {
	uint idx = gl_GlobalInvocationID.x;
	if (idx >= params.vertex_count) return;
	vec4 v = vertices[idx];
	if (identity_health <= 0.0) return;
	float noise = sin(v.x * 12.9898 + params.time) * cos(v.y * 78.233 + params.time);
	vec3 displacement = vec3(noise, cos(v.z + params.time), noise * sin(params.time)) * params.attack_intensity * (1.0 - identity_health);
	v.xyz += displacement;
	vertices[idx] = v;
}