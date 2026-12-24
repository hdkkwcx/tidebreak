shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;
// A falling streak, or with `splash` set, the crown a drop throws up. Lit from every side, so lamps catch it at night.
uniform bool splash = false;
uniform vec3 fall = vec3(0.0, -13.0, 0.0);
uniform float strength = 1.0;

varying float age;
varying float near_fade;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 to_eye = CAMERA_POSITION_WORLD - centre;
	vec3 along = splash ? vec3(0.0, 1.0, 0.0) : normalize(-fall);
	vec3 side = normalize(cross(along, to_eye) + vec3(0.0001, 0.0, 0.0));
	float away = length(to_eye);
	age = INSTANCE_CUSTOM.y;
	// Never thinner than about a pixel, but fainter instead.
	float width = splash ? 1.0 + age : max(1.0, away * 0.09);
	near_fade = splash ? smoothstep(24.0, 12.0, away) : smoothstep(0.7, 2.2, away) / width;
	vec3 at = centre + side * VERTEX.x * width + along * VERTEX.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float shape;
	if (splash) {
		// A ring seen at a slant, with a few beads above it.
		float ring = length(vec2(p.x, (UV.y - 0.8) * 4.0)) - mix(0.25, 0.85, age);
		float beads = smoothstep(0.16, 0.05, length(vec2(abs(p.x) - mix(0.15, 0.6, age), UV.y - 0.8 + sin(age * PI) * 0.6)));
		shape = max(smoothstep(0.22, 0.0, abs(ring)), beads) * (1.0 - age);
	} else {
		shape = (1.0 - p.x * p.x) * smoothstep(1.0, 0.3, abs(p.y));
	}
	ALBEDO = vec3(0.78, 0.83, 0.88);
	ROUGHNESS = 1.0;
	ALPHA = shape * strength * near_fade * (splash ? 0.55 : 0.5);
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? 0.12 : 0.3);
}
