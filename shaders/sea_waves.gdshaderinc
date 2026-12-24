// The shape of the sea, shared by the water and by wakes lying on it. src/world/sea.gd repeats this sum for things that
// float: change both together.
uniform sampler2D ground : filter_linear, repeat_disable;  // metres above sea level
uniform float half_size = 1026.0;
uniform sampler2D ground_two : filter_linear, repeat_disable;  // the second island, once it is there
uniform vec2 middle_two = vec2(0.0);
uniform float half_two = 0.0;
uniform float clock = 0.0;  // seconds, the same as Sea.clock

const vec4 WAVES[5] = {
	vec4(0.86, 0.51, 47.0, 0.34), vec4(0.98, -0.17, 29.0, 0.22), vec4(0.45, 0.89, 17.0, 0.12),
	vec4(-0.31, 0.95, 9.7, 0.06), vec4(0.71, -0.71, 5.9, 0.035) };

float ground_at(vec2 p) {
	vec2 uv = p / (half_size * 2.0) + 0.5;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		uv = (p - middle_two) / (max(half_two, 1.0) * 2.0) + 0.5;
		if (half_two < 1.0 || uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) { return -34.0; }
		return textureLod(ground_two, uv, 0.0).r;
	}
	return textureLod(ground, uv, 0.0).r;
}

// Swell dies away in shallow water and inside the bay.
float calm(vec2 p, float depth) {
	float bay = smoothstep(430.0, 240.0, length((p - vec2(50.0, 640.0)) * vec2(1.0, 0.8)));
	return clamp(depth / 9.0, 0.06, 1.0) * mix(1.0, 0.24, bay);
}

vec3 swell(vec2 p, float strength) {
	vec3 move = vec3(0.0);
	for (int i = 0; i < 5; i++) {
		vec4 wave = WAVES[i];
		float k = TAU / wave.z;
		float f = k * dot(wave.xy, p) - sqrt(9.8 * k) * clock;
		move += vec3(-wave.x * sin(f) * 0.7, cos(f), -wave.y * sin(f) * 0.7) * wave.w * strength;
	}
	return move;
}
