// Painted wood, cloth and metal indoors: clean colour with a faint grain, no weathering.
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;

// Returns the colour, and the roughness in a.
vec4 painted(vec4 tint, vec3 local, vec3 n) {
	vec2 along = abs(n.y) > 0.6 ? local.xz : vec2(local.x + local.z, local.y);
	float grain = texture(noise_map, along * vec2(1.7, 0.21)).r;
	float broad = texture(noise_map, along * 0.13).r;
	// Layer 1 is plaster, lino or tile: no grain, only the broad unevenness.
	if (abs(tint.a * 32.0 - 1.0) < 0.6) {
		grain = mix(0.5, texture(noise_map, along * 0.9).r, 0.35);
	}
	return vec4(tint.rgb * mix(0.80, 1.16, grain) * mix(0.9, 1.08, broad), mix(0.5, 0.8, grain));
}
