shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;
// A falling streak, or with `splash` set, the crown a drop throws up. Lit from every side, so lamps catch it at night.
uniform bool splash = false;
uniform vec3 fall = vec3(0.0, -13.0, 0.0);
uniform float strength = 1.0;

varying float age;
varying float near_fade;
varying flat float seed;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 to_eye = CAMERA_POSITION_WORLD - centre;
	vec3 along = splash ? vec3(0.0, 1.0, 0.0) : normalize(-fall);
	vec3 side = normalize(cross(along, to_eye) + vec3(0.0001, 0.0, 0.0));
	float away = length(to_eye);
	age = INSTANCE_CUSTOM.y;
	seed = fract(centre.x * 3.7 + centre.z * 5.3);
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
		// Five beads thrown out in uneven arcs, each with a short tail back to where it came from.
		shape = 0.0;
		for (int i = 0; i < 5; i++) {
			float pick = fract(sin(seed * 91.7 + float(i) * 12.99) * 43758.5);
			float lift = 0.35 + 0.6 * fract(pick * 7.3);
			vec2 at = vec2((float(i) - 2.0 + pick - 0.5) * 0.36 * age, 1.0 - lift * 3.6 * age * (1.0 - age));
			vec2 tail = vec2((float(i) - 2.0 + pick - 0.5) * 0.36, -lift * 3.6 * (1.0 - 2.0 * age)) * -0.16;
			vec2 q = vec2(p.x, UV.y) - at;
			q -= tail * clamp(dot(q, tail) / max(dot(tail, tail), 0.0001), 0.0, 1.0);
			shape = max(shape, smoothstep(0.075, 0.015, length(q * vec2(1.0, 0.8))));
		}
		shape *= 1.0 - age * age;
	} else {
		shape = (1.0 - p.x * p.x) * smoothstep(1.0, 0.3, abs(p.y));
	}
	ALBEDO = vec3(0.78, 0.83, 0.88);
	ROUGHNESS = 1.0;
	ALPHA = shape * strength * near_fade * (splash ? 0.6 : 0.75);
}

void light() {
	vec3 lit = LIGHT_COLOR * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? 0.12 : 0.3);
	DIFFUSE_LIGHT += lit / max(1.0, max(lit.r, max(lit.g, lit.b)));
}
