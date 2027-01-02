shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Threads of water thrown up by a fountain. UV.x runs across a thread from -1 to 1, UV.y along its way from 0 to 1; COLOR.r tells threads apart.

uniform float night = 0.0;

float hash(float n) { return fract(sin(n) * 43758.5453); }
float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	float seed = COLOR.r * 57.0;
	float run = UV.y * 13.0 - TIME * 5.5 + seed;
	// It leaves the nozzle whole and comes apart on the way.
	float whole = 1.0 - smoothstep(0.1, 0.75, UV.y);
	float drops = mix(smoothstep(0.35, 0.7, noise(run * 2.1 + floor(UV.x * 2.5) * 7.3)), 0.9, whole);
	float edge = 1.0 - smoothstep(0.35, 1.0, abs(UV.x) + (noise(run * 1.3) - 0.5) * 0.5 * (1.0 - whole));
	ALBEDO = vec3(0.62, 0.70, 0.73);
	ROUGHNESS = 0.25;
	EMISSION = vec3(1.0, 0.72, 0.42) * night * 0.3 * (1.0 - UV.y * 0.55);
	ALPHA = edge * drops * 0.5;
}
