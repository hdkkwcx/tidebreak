shader_type spatial;
render_mode cull_disabled;
// Hair cards. Vertex blue holds height above the hat line, so hats can hide what they cover.

uniform sampler2D map : filter_linear_mipmap_anisotropic;
instance uniform vec3 hair_colour : source_color = vec3(0.1, 0.07, 0.05);
instance uniform float hat_cut = 2.0;

void fragment() {
	vec4 strands = texture(map, UV);
	if (COLOR.b > hat_cut) {
		discard;
	}
	float shade = strands.r * 2.0;
	ALBEDO = hair_colour * mix(0.45, 1.25, clamp(shade * 0.6, 0.0, 1.0));
	ALPHA = strands.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ROUGHNESS = 0.48;
	SPECULAR = 0.35 * clamp(shade, 0.3, 1.2);
	BACKLIGHT = hair_colour * 0.25;
}
