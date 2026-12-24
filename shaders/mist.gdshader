shader_type fog;
// Banks of sea mist drifting inland. They fill the low streets first and thin out up the hill.
uniform float amount = 0.0;
uniform vec2 drift = vec2(0.0);
uniform sampler2D noise_map : filter_linear, repeat_enable;

void fog() {
	vec2 at = WORLD_POSITION.xz + drift;
	float bank = textureLod(noise_map, at / 330.0, 0.0).r * 0.65 + textureLod(noise_map, at / 97.0 + WORLD_POSITION.y * 0.006, 0.0).r * 0.35;
	// The threshold falls as the mist thickens, so banks arrive one by one and then join.
	float thick = smoothstep(0.62, 0.78, bank + amount * 0.34);
	float low = exp(-max(WORLD_POSITION.y - 4.0, 0.0) / 32.0);
	DENSITY = thick * amount * mix(0.35, 1.0, low) * 0.036;
	ALBEDO = vec3(0.9, 0.94, 0.97);
}
