shader_type spatial;
// Distant characters: one merged mesh with colours baked into the vertices.

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
