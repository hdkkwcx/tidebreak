shader_type spatial;
// A few gulls behind a fishing boat. Each circles by itself; nothing moves them but the clock.
render_mode cull_disabled, diffuse_burley;

varying float tip;

void vertex() {
	float n = float(INSTANCE_ID);
	float a = fract(sin(n * 12.9898) * 43758.5453);
	float b = fract(sin(n * 78.233) * 12543.123);
	float way = a > 0.4 ? 1.0 : -1.0;
	float t = TIME * (0.32 + 0.22 * b) * way + n * 1.7;
	vec3 at = vec3(cos(t) * (4.0 + 7.0 * a), 2.5 + 5.0 * b + sin(TIME * 0.7 + n) * 1.1, sin(t) * (5.0 + 8.0 * b));
	vec3 ahead = normalize(vec3(-sin(t) * (4.0 + 7.0 * a), 0.0, cos(t) * (5.0 + 8.0 * b)) * way);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), ahead));
	// Flaps for a while, then glides with the wings a little up.
	float beats = smoothstep(-0.2, 0.5, sin(TIME * 0.5 + n * 2.1));
	float out_there = abs(VERTEX.x);
	tip = out_there;
	float lift = out_there * (0.22 + 0.75 * beats * sin(TIME * 13.0 + n * 3.0 - out_there * 1.5));
	VERTEX = at + side * VERTEX.x + ahead * VERTEX.z + vec3(0.0, VERTEX.y + lift, 0.0);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	ALBEDO = mix(vec3(0.78, 0.79, 0.80), vec3(0.12, 0.12, 0.13), smoothstep(0.52, 0.60, tip));
	ROUGHNESS = 0.9;
}
