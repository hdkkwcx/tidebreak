shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// A spinning rotor as the eye sees it: a faint disc, with a smear behind each blade.

uniform float blades = 4.0;
uniform float turn = 0.0;
uniform float blur = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x) + turn;
	float between = fract(angle / TAU * blades);  // 0 at a blade, rising behind it
	float smear = pow(1.0 - between, 5.0) + pow(between, 40.0);
	float edge = smoothstep(1.0, 0.985, r) * smoothstep(0.05, 0.12, r);
	float tip = smoothstep(0.93, 0.95, r) * smoothstep(0.99, 0.97, r);
	ALBEDO = mix(vec3(0.035, 0.037, 0.04), vec3(0.35, 0.29, 0.10), tip * 0.6);
	ALPHA = blur * edge * (0.07 + 0.34 * smear);
}
