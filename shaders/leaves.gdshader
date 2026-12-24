shader_type spatial;
render_mode cull_disabled;
// Foliage cards. Normals point out from the crown so the whole tree shades as one volume. UV2.x is how far a vertex may sway.
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = dot(world.xz, vec2(0.13, 0.17));
	float gust = sin(TIME * 0.9 + phase) * 0.6 + sin(TIME * 2.3 + phase * 2.7 + VERTEX.y) * 0.25;
	VERTEX.x += gust * UV2.x * 0.14;
	VERTEX.z += sin(TIME * 1.7 + phase * 1.9) * UV2.x * 0.08;
}

void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }  // undo the flip for back faces: the crown shades as one volume
	vec4 leaf = texture(sheet, UV);
	ALBEDO = leaf.rgb * COLOR.rgb * mix(0.4, 1.0, UV2.y);
	// Coverage shrinks with mip level; lift it so distant crowns stay full.
	ALPHA = leaf.a * (1.0 + max(textureQueryLod(sheet, UV).x, 0.0) * 0.28);
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 0.72;
	SPECULAR = 0.25;
	BACKLIGHT = leaf.rgb * COLOR.rgb * 0.55;
}
