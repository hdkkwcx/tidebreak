shader_type spatial;
// Distant characters: one merged mesh with colours baked into the vertices. Alpha is 1 on skin, 0 on cloth and hair.

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = COLOR.rgb * (1.0 + vec3(0.30, 0.10, 0.06) * edge * COLOR.a);
	ROUGHNESS = mix(0.85, 0.52, COLOR.a);
	SPECULAR = mix(0.25, 0.42, COLOR.a);
}
