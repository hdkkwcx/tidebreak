shader_type spatial;
render_mode depth_draw_never;
// Grooved tram rails, laid over the carriageway so that its markings stay visible between them.
// UV is (metres from the rail's middle, positive towards the other rail; metres along).
global uniform float wetness;

void vertex() {
	// Drawn a little nearer to the eye than they are: a few millimetres over the road would flicker far away.
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	VERTEX += (eye - VERTEX) * 0.003;
}

float band(float at, float from, float to, float blur) {
	return clamp((at - from) / blur + 0.5, 0.0, 1.0) * clamp((to - at) / blur + 0.5, 0.0, 1.0) * min(1.0, (to - from) / blur);
}

void fragment() {
	float blur = max(fwidth(UV.x), 0.0015);
	float seam = band(UV.x, -0.075, 0.105, blur) * 0.62;
	float head = band(UV.x, -0.036, 0.026, blur);
	float groove = band(UV.x, 0.026, 0.064, blur);
	float lip = band(UV.x, 0.064, 0.082, blur);
	float worn = 0.85 + 0.15 * sin(UV.y * 1.7) * sin(UV.y * 0.31);
	float steel = max(head, lip * 0.7);
	float cover = max(seam, max(steel, groove));
	ALBEDO = mix(mix(vec3(0.045, 0.043, 0.04), vec3(0.008), groove), vec3(0.50, 0.49, 0.47) * worn, steel);
	METALLIC = 0.85 * steel;
	ROUGHNESS = mix(mix(0.9, 0.35, wetness), 0.33, steel);
	ALPHA = cover * smoothstep(230.0, 120.0, length(VERTEX));
}
