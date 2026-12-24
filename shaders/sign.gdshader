shader_type spatial;
// Painted shop signs from the generated sheet, with a little self-light after dark. Posters use alpha 0 to stay unlit.
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
uniform float night = 0.0;

void fragment() {
	vec4 paint = texture(sheet, UV);
	ALBEDO = paint.rgb * COLOR.rgb * 0.85;
	ROUGHNESS = 0.55;
	EMISSION = paint.rgb * COLOR.a * night * 0.9;
}
