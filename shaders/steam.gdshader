shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;
// Upright plume that turns to the viewer. UV.y runs from 1 at the vent to 0 at the top. INSTANCE_CUSTOM.x offsets the drift.
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float density = 0.6;
varying float phase;
varying flat vec2 span;

void vertex() {
	phase = INSTANCE_CUSTOM.x * 7.0 + MODEL_MATRIX[3].x * 0.37;
	vec3 base = MODEL_MATRIX[3].xyz;
	float wide = length(MODEL_MATRIX[0].xyz);
	float high = length(MODEL_MATRIX[1].xyz);
	span = vec2(wide, high);
	vec3 to_eye = CAMERA_POSITION_WORLD - base;
	vec3 side = normalize(vec3(to_eye.z, 0.0, -to_eye.x));
	float up = 1.0 - UV.y;
	// Leans and spreads downwind as it rises.
	vec3 at = base + side * (UV.x - 0.5) * wide * (0.35 + up * 1.5) + vec3(0.0, up * high, 0.0) + vec3(0.42, 0.0, 0.2) * up * up * high;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0));
}

void fragment() {
	float up = 1.0 - UV.y;
	// Billows keep their shape whatever the plume's proportions, and grow as they climb.
	float grain = 0.55 / span.x;
	vec2 p = vec2((UV.x - 0.5) * (0.35 + up * 1.5) * span.x, UV.y * span.y) * grain / (0.8 + up * 0.7);
	float n = texture(noise_map, p * 0.7 + vec2(phase, TIME * 1.6 * grain)).r;
	n = n * 0.6 + texture(noise_map, p * 1.9 + vec2(phase + TIME * 0.02, TIME * 3.4 * grain)).r * 0.4;
	float edge = 1.0 - pow(abs(UV.x - 0.5) * 2.0, 1.6);
	float body = smoothstep(0.42, 0.78, n + edge * 0.34 - up * 0.2);
	float a = body * edge * smoothstep(0.0, 0.06, up) * pow(1.0 - up, 1.1) * density;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r, 1.0);
	a *= clamp((VERTEX.z - behind.z / behind.w) * 0.5, 0.0, 1.0);
	// Lit all through, so far darker paint than it looks.
	ALBEDO = vec3(0.40, 0.41, 0.42) * (0.8 + 0.4 * n);
	ALPHA = a;
	ROUGHNESS = 1.0;
}
