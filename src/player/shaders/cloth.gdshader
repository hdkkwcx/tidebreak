shader_type spatial;
render_mode cull_back;
// Garments. Every colour comes from the character's look; the map only holds shading, pattern and occlusion.

uniform sampler2D map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normals : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float relief = 1.0;
uniform float gloss = 0.0;
instance uniform vec3 colour_a : source_color = vec3(0.4);
instance uniform vec3 colour_b : source_color = vec3(0.6);
instance uniform vec3 colour_c : source_color = vec3(0.8);
instance uniform float pattern = 1.0;
instance uniform float wear = 0.3;

void fragment() {
	vec4 cloth = texture(map, UV);
	float third = max(COLOR.g, cloth.g * pattern);
	vec3 colour = mix(mix(colour_a, colour_b, COLOR.r), colour_c, third);
	float shade = cloth.r * 2.0;
	// Worn cloth fades unevenly instead of only darkening.
	vec3 faded = mix(colour, vec3(dot(colour, vec3(0.33))) + 0.06, 0.35);
	colour = mix(colour, faded, clamp((shade - 1.0) * 1.6, 0.0, 1.0) * wear);
	// Fibres catch light at grazing angles.
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = colour * mix(1.0, shade, 0.85) + colour * edge * 0.35 * (1.0 - gloss);
	NORMAL_MAP = texture(normals, UV).xyz;
	NORMAL_MAP_DEPTH = relief;
	ROUGHNESS = mix(0.92, 0.38, gloss);
	SPECULAR = mix(0.25, 0.5, gloss);
	AO = cloth.b;
	AO_LIGHT_AFFECT = 0.25;
}
