shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// The flame behind a rocket nozzle, summed along the line of sight inside a box. A box is needed because she mostly looks along
// it from behind, where a painted tube would show nothing. Only the far faces are drawn, so the camera may stand in it.

uniform float burn : hint_range(0.0, 1.0) = 1.0;
uniform vec3 size = vec3(2.0, 2.0, 7.0);  // of the box; the nozzle is at its -Z end
uniform float mouth = 0.5;
uniform float seed = 0.0;

const int STEPS = 12;

varying vec3 spot;
varying vec3 eye;

// Three crossed waves: enough to fray the edge, and far cheaper than noise at every step of every pixel.
float rough_at(vec3 p) {
	vec3 q = p * vec3(6.3, 6.3, 2.6) + vec3(seed, 0.0, -TIME * 38.0);
	return sin(q.x + 1.7 * sin(q.z * 0.83)) * sin(q.y + 1.3 * sin(q.z * 1.31 + 2.0)) * 0.3 + sin(q.z * 2.1 + q.x * 1.9 - q.y * 1.4) * 0.17;
}

void vertex() {
	spot = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

vec3 fire(vec3 p) {
	float reach = size.z * mix(0.25, 0.94, burn);
	float z = p.z + size.z * 0.5;
	float t = z / reach;
	if (t < 0.0 || t > 1.0) {
		return vec3(0.0);
	}
	float r = length(p.xy);
	if (r > mouth * 1.7) {
		return vec3(0.0);
	}
	float rough = rough_at(p);
	float edge = mouth * (0.86 + 0.75 * smoothstep(0.0, 0.3, t)) * (1.0 - t * t * 0.86) + rough * 0.5 * t * mouth;
	float shell = smoothstep(edge, edge * 0.45, r);
	float core = exp(-pow(r / (mouth * 0.44 * (1.0 - t * 0.85)), 2.0));
	// Bright knots, where the jet squeezes itself together again and again.
	float beat = z / (mouth * 2.1);
	float knots = pow(0.5 + 0.5 * cos(6.2832 * (beat - 0.62)), 5.0) * exp(-t * 2.6);
	float fades = 1.0 - smoothstep(0.45, 1.0, t + rough * 0.3);
	vec3 outside = mix(vec3(0.42, 0.36, 1.0), vec3(1.0, 0.34, 0.07), smoothstep(0.02, 0.24, t));
	vec3 inside = mix(vec3(1.0, 0.80, 0.55), vec3(1.0, 0.52, 0.16), t);
	return (outside * shell * 1.5 + inside * core * (1.6 + 7.0 * knots)) * fades;
}

void fragment() {
	vec3 way = normalize(spot - eye);
	vec3 half_size = size * 0.5;
	vec3 a = (-half_size - eye) / way;
	vec3 b = (half_size - eye) / way;
	vec3 lower = min(a, b);
	float from = max(max(max(lower.x, lower.y), lower.z), 0.0);
	float to = length(spot - eye);
	float a2 = dot(way.xy, way.xy);
	float half_b = dot(eye.xy, way.xy);
	float under = half_b * half_b - a2 * (dot(eye.xy, eye.xy) - mouth * mouth * 2.9);
	if (under <= 0.0 && a2 > 0.0001) {
		discard;
	}
	if (a2 > 0.0001) {
		float root = sqrt(under);
		from = max(from, (-half_b - root) / a2);
		to = min(to, (-half_b + root) / a2);
	}
	if (to <= from) {
		discard;
	}
	float stride = max(to - from, 0.0) / float(STEPS);
	float at = from + stride * fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	vec3 sum = vec3(0.0);
	for (int i = 0; i < STEPS; i++) {
		sum += fire(eye + way * at) * stride;
		at += stride;
	}
	ALBEDO = min(sum * burn * 1.25, vec3(9.0));
}
