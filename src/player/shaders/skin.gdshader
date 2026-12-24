shader_type spatial;
render_mode cull_back;
// Skin with brows, beard shadow and scalp painted in the character's hair colour.

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D face_map : filter_linear_mipmap_anisotropic, hint_default_black;
uniform sampler2D age_map : filter_linear_mipmap_anisotropic, hint_default_black;  // relief, darkness and freckles
uniform sampler2D pores : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float pore_scale = 3.0;
uniform float pore_depth = 0.6;
// Skin and hair share one mesh, so their instance values need fixed, matching slots.
instance uniform vec3 skin_tint : source_color, instance_index(0) = vec3(1.0);
instance uniform vec3 hair_colour : source_color, instance_index(1) = vec3(0.1, 0.07, 0.05);
instance uniform float beard : instance_index(2) = 0.0;
instance uniform float scalp : instance_index(3) = 1.0;
instance uniform float age : instance_index(5) = 0.0;
instance uniform float freckles : instance_index(6) = 0.0;

void fragment() {
	vec3 skin = texture(albedo_map, UV).rgb * skin_tint;
	vec3 face = texture(face_map, UV).rgb;
	vec4 lines = texture(age_map, UV);
	skin *= mix(vec3(1.0), vec3(0.62, 0.50, 0.46), lines.b * age);
	skin *= mix(vec3(1.0), vec3(0.72, 0.55, 0.44), lines.a * clamp(freckles + age * 0.45, 0.0, 1.0));
	skin = mix(skin, hair_colour * 0.75, face.b * scalp);
	skin = mix(skin, mix(skin * 0.55, hair_colour, 0.6), face.g * beard);
	skin = mix(skin, hair_colour * 0.6, face.r * 0.92);
	float covered = max(face.r, max(face.b * scalp, face.g * beard));
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = skin * (1.0 + vec3(0.30, 0.10, 0.06) * edge);
	vec3 relief = texture(pores, UV * pore_scale).xyz;
	relief.xy += (lines.xy - 0.5) * age;
	NORMAL_MAP = relief;
	NORMAL_MAP_DEPTH = pore_depth;
	ROUGHNESS = mix(0.52, 0.85, covered);
	SPECULAR = mix(0.42, 0.2, covered);
	SSS_STRENGTH = 0.22 * (1.0 - covered);
}
