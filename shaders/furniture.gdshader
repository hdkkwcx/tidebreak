shader_type spatial;
// Painted wood, cloth and metal indoors: clean colour with a faint grain, no weathering.
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(local), dFdy(local)));
	vec2 along = abs(n.y) > 0.6 ? local.xz : vec2(local.x + local.z, local.y);
	float grain = texture(noise_map, along * vec2(1.7, 0.21)).r;
	float broad = texture(noise_map, along * 0.13).r;
	// Layer 1 is plaster, lino or tile: no grain, only the broad unevenness.
	if (abs(COLOR.a * 32.0 - 1.0) < 0.6) {
		grain = mix(0.5, texture(noise_map, along * 0.9).r, 0.35);
	}
	vec3 colour = COLOR.rgb;
	ALBEDO = colour * mix(0.80, 1.16, grain) * mix(0.9, 1.08, broad);
	ROUGHNESS = mix(0.5, 0.8, grain);
	SPECULAR = 0.4;
}
