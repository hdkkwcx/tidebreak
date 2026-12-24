shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Rain too far off to draw drop by drop: streaks on a drum around the camera. Whatever stands nearer hides it.
uniform float strength = 0.0;
uniform vec3 tint = vec3(0.5);
uniform float across = 90.0;  // streaks around the drum
uniform float speed = 1.6;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	float total = 0.0;
	for (int i = 0; i < 2; i++) {
		float n = across * (1.0 + float(i) * 0.7);
		float column = floor(UV.x * n);
		float pick = hash21(vec2(column, float(i) * 7.0));
		float y = UV.y * (2.2 + pick) - TIME * speed * (0.8 + 0.4 * pick) + pick * 31.0;
		float row = floor(y);
		float drop = hash21(vec2(column, row + float(i) * 13.0));
		float x = fract(UV.x * n) - 0.2 - 0.6 * hash21(vec2(row, column));
		float at = fract(y);
		total += smoothstep(0.09, 0.0, abs(x)) * smoothstep(0.5, 0.75, at) * smoothstep(1.0, 0.9, at) * step(drop, 0.25 + 0.6 * strength);
	}
	ALBEDO = tint;
	// Melt away in front of whatever stands close behind, or the drum would draw a line along the ground.
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_map, SCREEN_UV, 0.0).r, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	ALPHA = min(total, 1.0) * strength * 0.32 * smoothstep(0.0, 9.0, gap) * smoothstep(0.02, 0.25, UV.y) * smoothstep(0.98, 0.75, UV.y);
}
