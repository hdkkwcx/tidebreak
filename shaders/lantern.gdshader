shader_type spatial;
render_mode cull_back;
// Great panes that are really open to the sun: domes, vaults and crowns of glass. Blended, so that they throw no shadow, and seen from outside only.
// By day they give back the sky, by night all the light within stands in them.
// COLOR.rgb is that light, COLOR.a a quarter of its strength; UV.x tells panes apart, UV.y from 0 to 1 runs up the pane.

uniform float night = 0.0;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float apart = fract(sin(UV.x * 91.345) * 47453.5);
	ALBEDO = mix(vec3(0.16, 0.30, 0.28), vec3(0.24, 0.40, 0.37), apart) * mix(1.0, 0.25, night);
	METALLIC = 0.55;
	ROUGHNESS = 0.09;
	SPECULAR = 0.7;
	// Brighter below, where the lamps are, and a little uneven from pane to pane.
	EMISSION = COLOR.rgb * COLOR.a * 4.0 * night * mix(1.15, 0.6, UV.y) * mix(0.82, 1.12, apart) * mix(0.7, 1.0, facing);
	ALPHA = mix(mix(0.86, 0.46, facing), 0.72, night);
	NORMAL = normalize(NORMAL + vec3(apart - 0.5, fract(apart * 7.0) - 0.5, 0.0) * 0.05);
}
