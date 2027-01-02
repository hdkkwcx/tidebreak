shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The lighthouse beam: a cone that thins out with distance.
uniform float night = 0.0;
uniform bool dies_out = false;  // towards its far end, so that one sees no edge there

void fragment() {
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.5);
	ALBEDO = vec3(1.0, 0.9, 0.7);
	ALPHA = night * rim * pow(UV.y, 2.2) * 0.32;
	if (dies_out) {
		float along = clamp(UV.y * 2.0, 0.0, 1.0);
		ALPHA = night * rim * (1.0 - along) * (1.0 - along) * 0.16;
	}
}
