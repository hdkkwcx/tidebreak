shader_type spatial;
render_mode cull_back, depth_draw_always;
// The sea. Depth comes from the island's height map, so colour, wave size and shore foam agree at any distance.
uniform sampler2D ground : filter_linear, repeat_disable;  // metres above sea level
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float half_size = 1026.0;
uniform float night = 0.0;

varying vec3 world;
varying float shallow;

const vec4 WAVES[5] = {
	vec4(0.86, 0.51, 47.0, 0.34), vec4(0.98, -0.17, 29.0, 0.22), vec4(0.45, 0.89, 17.0, 0.12),
	vec4(-0.31, 0.95, 9.7, 0.06), vec4(0.71, -0.71, 5.9, 0.035) };

float ground_at(vec2 p) {
	vec2 uv = p / (half_size * 2.0) + 0.5;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) { return -34.0; }
	return texture(ground, uv).r;
}

// Swell dies away in shallow water and inside the bay.
float calm(vec2 p, float depth) {
	float bay = smoothstep(430.0, 240.0, length((p - vec2(50.0, 640.0)) * vec2(1.0, 0.8)));
	return clamp(depth / 9.0, 0.06, 1.0) * mix(1.0, 0.24, bay);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float depth = max(-ground_at(world.xz), 0.0);
	float strength = calm(world.xz, depth) * smoothstep(1500.0, 500.0, length(world.xz - CAMERA_POSITION_WORLD.xz));
	vec3 move = vec3(0.0);
	for (int i = 0; i < 5; i++) {
		vec4 wave = WAVES[i];
		float k = TAU / wave.z;
		float f = k * dot(wave.xy, world.xz) - sqrt(9.8 * k) * TIME;
		move += vec3(-wave.x * sin(f) * 0.7, cos(f), -wave.y * sin(f) * 0.7) * wave.w * strength;
	}
	VERTEX += move;
	world += move;
	shallow = depth;
}

void fragment() {
	float ground_height = ground_at(world.xz);
	float depth = max(world.y - ground_height, 0.0);
	float strength = calm(world.xz, depth);
	float away = length(VERTEX);
	// Large waves again per pixel for the normal, then two drifting ripple layers.
	vec2 slope = vec2(0.0);
	for (int i = 0; i < 5; i++) {
		vec4 wave = WAVES[i];
		float k = TAU / wave.z;
		slope += wave.xy * k * wave.w * sin(k * dot(wave.xy, world.xz) - sqrt(9.8 * k) * TIME) * strength;
	}
	float e = 0.012;
	vec2 a = world.xz * 0.11 + vec2(TIME * 0.021, TIME * 0.013);
	vec2 b = world.xz * 0.043 - vec2(TIME * 0.009, -TIME * 0.012);
	vec2 c = world.xz * 0.0071 + vec2(TIME * 0.002, 0.0);
	vec2 ripple = vec2(texture(noise_map, a + vec2(e, 0.0)).r - texture(noise_map, a - vec2(e, 0.0)).r,
			texture(noise_map, a + vec2(0.0, e)).r - texture(noise_map, a - vec2(0.0, e)).r) * 0.8;
	ripple += vec2(texture(noise_map, b + vec2(e, 0.0)).r - texture(noise_map, b - vec2(e, 0.0)).r,
			texture(noise_map, b + vec2(0.0, e)).r - texture(noise_map, b - vec2(0.0, e)).r) * 1.1;
	float patches = texture(noise_map, c).r;
	slope += ripple * mix(0.35, 1.0, smoothstep(0.3, 0.7, patches)) * mix(1.0, 0.35, smoothstep(60.0, 700.0, away));
	vec3 normal = normalize(vec3(-slope.x, 1.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);

	// See the bed through clear shallows, bent by the ripples.
	vec2 bent = SCREEN_UV + slope * 0.03 * clamp(depth * 0.5, 0.0, 1.0);
	float bed_z = texture(depth_map, bent).r;
	vec4 bed = INV_PROJECTION_MATRIX * vec4(bent * 2.0 - 1.0, bed_z, 1.0);
	float through = max(VERTEX.z - bed.z / bed.w, 0.0);
	if (through < 0.02) { bent = SCREEN_UV; through = depth; }
	vec3 absorb = exp(-vec3(0.42, 0.115, 0.10) * min(through, 60.0));
	vec3 under = textureLod(screen, bent, 0.0).rgb * absorb;
	vec3 deep = mix(vec3(0.012, 0.052, 0.062), vec3(0.006, 0.024, 0.038), smoothstep(2.0, 24.0, depth));

	// Foam: a lapping edge, broken crests on open water.
	float lace = texture(noise_map, world.xz * 0.085 + slope * 0.4 + vec2(TIME * 0.012, 0.0)).r;
	float lace2 = texture(noise_map, world.xz * 0.27 - vec2(0.0, TIME * 0.02)).r;
	float grain = lace * 0.6 + lace2 * 0.4;
	float swash = 0.5 + 0.5 * sin(depth * 3.6 + TIME * 0.9 + lace * 5.0);
	float foam = smoothstep(1.3, 0.1, depth) * smoothstep(0.52, 0.78, grain + swash * 0.26);
	foam = max(foam, smoothstep(0.16, 0.02, depth) * smoothstep(0.3, 0.55, grain));
	foam = max(foam, smoothstep(0.3, 0.62, world.y) * smoothstep(0.5, 0.72, grain) * 0.6);

	ALBEDO = mix(deep * 0.6, vec3(0.40, 0.43, 0.43), foam);
	EMISSION = under * (1.0 - foam) * smoothstep(40.0, 0.0, through);
	if (night > 0.01) {
		// City lights smeared toward the viewer. The lit shore stands in for lamps the reflection probe cannot see.
		vec2 ahead = normalize(world.xz - CAMERA_POSITION_WORLD.xz);
		vec2 across = vec2(-ahead.y, ahead.x);
		float reach = 0.0;
		for (int i = 1; i <= 6; i++) {
			float step_length = float(i) * 45.0;
			reach = max(reach, step(1.0, ground_at(world.xz + ahead * step_length)) * (1.0 - float(i) / 7.0));
		}
		float angle = atan(ahead.x, ahead.y) * 46.0 + slope.x * 2.2;
		float column = smoothstep(0.56, 0.8, texture(noise_map, vec2(angle * 0.11, 0.3)).r);
		float glitter = smoothstep(0.35, 0.75, texture(noise_map, vec2(dot(world.xz, across) * 0.05, dot(world.xz, ahead) * 0.16) + slope * 0.6).r);
		vec3 tone = mix(vec3(1.0, 0.5, 0.2), vec3(1.0, 0.82, 0.58), fract(floor(angle) * 0.37));
		EMISSION += tone * reach * column * (0.25 + glitter) * night * 0.22 * smoothstep(8.0, 60.0, away);
	}
	ROUGHNESS = mix(mix(0.05, 0.24, smoothstep(80.0, 1400.0, away)), 0.85, foam);
	SPECULAR = 0.5;
	METALLIC = 0.0;
	// Light entering wave crests from behind.
	BACKLIGHT = vec3(0.01, 0.06, 0.055) * clamp(world.y + 0.4, 0.0, 1.0);
}
