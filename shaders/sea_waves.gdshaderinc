// The shape of the sea, shared by the water and by wakes lying on it. src/world/sea.gd repeats this sum for things that
// float: change both together.
uniform sampler2D ground : filter_linear, repeat_disable;  // metres above sea level
uniform float half_size = 1026.0;
uniform sampler2D ground_two : filter_linear, repeat_disable;  // the second island, once it is there
uniform vec2 middle_two = vec2(0.0);
uniform float half_two = 0.0;
uniform sampler2D ground_three : filter_linear, repeat_disable;  // and the third
uniform vec2 middle_three = vec2(0.0);
uniform float half_three = 0.0;
uniform float tide = 0.0;  // how high the water stands in Saltmarsh, as Sea.tide
uniform float clock = 0.0;  // seconds, the same as Sea.clock

const vec4 WAVES[5] = {
	vec4(0.86, 0.51, 47.0, 0.34), vec4(0.98, -0.17, 29.0, 0.22), vec4(0.45, 0.89, 17.0, 0.12),
	vec4(-0.31, 0.95, 9.7, 0.06), vec4(0.71, -0.71, 5.9, 0.035) };

float ground_at(vec2 p) {
	vec2 uv = p / (half_size * 2.0) + 0.5;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		uv = (p - middle_two) / (max(half_two, 1.0) * 2.0) + 0.5;
		if (half_two < 1.0 || uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
			uv = (p - middle_three) / (max(half_three, 1.0) * 2.0) + 0.5;
			if (half_three < 1.0 || uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) { return -34.0; }
			return textureLod(ground_three, uv, 0.0).r;
		}
		return textureLod(ground_two, uv, 0.0).r;
	}
	return textureLod(ground, uv, 0.0).r;
}

// The surface without its waves. Saltmarsh.reach() repeats this.
float tide_reach(vec2 p) {
	p -= vec2(3980.0, -100.0);
	return smoothstep(-480.0, -300.0, p.x) * (1.0 - smoothstep(1060.0, 1300.0, p.x)) * smoothstep(760.0, 860.0, p.y) * (1.0 - smoothstep(1500.0, 2100.0, p.y));
}

float level_at(vec2 p) {
	return tide * tide_reach(p);
}

// 1 behind the moles of Tarrowmouth: Tarrow.SHELTER, as Sea._in_port() has it.
float in_port(vec2 p) {
	vec2 d = abs(p - vec2(2642.0, 1590.0)) - vec2(478.0, 350.0);
	return smoothstep(60.0, -20.0, length(max(d, 0.0)) + min(max(d.x, d.y), 0.0));
}

// Swell dies away in shallow water, inside the bay and in the port.
float calm(vec2 p, float depth) {
	float bay = smoothstep(430.0, 240.0, length((p - vec2(50.0, 640.0)) * vec2(1.0, 0.8)));
	return clamp(depth / 9.0, 0.06, 1.0) * mix(1.0, 0.24, max(bay, in_port(p)));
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
