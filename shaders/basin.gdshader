shader_type spatial;
render_mode shadows_disabled;
// The water of a basin: dark and nearly still, with small rings where the fountains fall into it.

uniform float night = 0.0;
varying vec3 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float ripple(vec2 p) {
	return noise(p * 1.7 + vec2(TIME * 0.5, TIME * 0.3)) + 0.5 * noise(p * 4.1 - vec2(TIME * 0.7, -TIME * 0.4));
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz;
	float stir = COLOR.r;  // how much falls in here
	float here = ripple(p);
	vec3 up = normalize(vec3((here - ripple(p + vec2(0.06, 0.0))) * (0.25 + stir), 1.0, (here - ripple(p + vec2(0.0, 0.06))) * (0.25 + stir)));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	ALBEDO = mix(vec3(0.008, 0.045, 0.05), vec3(0.35, 0.45, 0.46), stir * smoothstep(0.9, 1.3, here) * 0.5);
	ROUGHNESS = 0.05 + stir * 0.12;
	METALLIC = 0.0;
	SPECULAR = 0.45;
	// Lamps under the water.
	EMISSION = vec3(0.04, 0.20, 0.19) * night * (0.22 + 0.4 * stir) * (0.75 + 0.35 * here);
}
