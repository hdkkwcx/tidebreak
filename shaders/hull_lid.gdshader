shader_type spatial;
render_mode unshaded, depth_draw_always, cull_back, shadows_disabled;
// An unseen cover over a boat's cockpit. It is drawn before the sea and writes only depth, so no water shows inside the hull.

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
