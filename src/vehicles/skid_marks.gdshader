shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

varying float strength;

void vertex() {
	strength = COLOR.a;
}

void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float ribs = 0.75 + 0.25 * sin(UV.x * 28.0);
	ALBEDO = vec3(0.008);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	ALPHA = strength * 0.88 * ribs * (1.0 - smoothstep(0.75, 1.0, across));
}
