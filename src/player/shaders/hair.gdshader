shader_type spatial;
render_mode cull_disabled;
// Hair cards. Vertex blue holds height above the hat line, so hats can hide what they cover.

uniform sampler2D map : filter_linear_mipmap_anisotropic;
uniform sampler2D normals : hint_normal, filter_linear_mipmap_anisotropic;
uniform float lift = 0.0;  // metres, for a close cut made for a slightly smaller head
instance uniform vec3 hair_colour : source_color, instance_index(1) = vec3(0.1, 0.07, 0.05);
instance uniform float hat_cut : instance_index(4) = 2.0;

void vertex() {
	VERTEX += NORMAL * lift;
}

void fragment() {
	vec4 strands = texture(map, UV);
	if (COLOR.b > hat_cut) {
		discard;
	}
	float shade = strands.r * 2.0;
	// Strand contrast that suits dark hair looks like wire on grey, so pale hair gets less.
	float contrast = mix(0.8, 0.3, clamp(dot(hair_colour, vec3(0.6)) * 2.0, 0.0, 1.0));
	ALBEDO = hair_colour * mix(1.0, clamp(shade, 0.2, 1.5), contrast);
	NORMAL_MAP = texture(normals, UV).xyz;
	ALPHA = strands.a;
	ALPHA_SCISSOR_THRESHOLD = 0.3;
	ROUGHNESS = 0.55;
	SPECULAR = 0.3 * clamp(shade, 0.4, 1.0);
	BACKLIGHT = hair_colour * 0.25;
}
