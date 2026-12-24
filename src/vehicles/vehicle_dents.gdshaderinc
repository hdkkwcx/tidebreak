// Up to four remembered hits, pushed into the bodywork in the vertex stage.
instance uniform vec4 dent_a : instance_index(0) = vec4(0.0);  // position in car space, radius
instance uniform vec4 dent_b : instance_index(1) = vec4(0.0);
instance uniform vec4 dent_c : instance_index(2) = vec4(0.0);
instance uniform vec4 dent_d : instance_index(3) = vec4(0.0);
instance uniform vec4 push_a : instance_index(4) = vec4(0.0);  // displacement
instance uniform vec4 push_b : instance_index(5) = vec4(0.0);
instance uniform vec4 push_c : instance_index(6) = vec4(0.0);
instance uniform vec4 push_d : instance_index(7) = vec4(0.0);
instance uniform vec3 part_origin : instance_index(8) = vec3(0.0);

float ripple(vec3 p) {
	return sin(p.x * 10.0 + p.y * 7.0) * sin(p.y * 13.0 - p.z * 5.0 + 1.0) + 0.5 * sin(p.z * 17.0 + p.x * 9.0);
}

vec3 dent(vec3 p, vec4 at, vec4 push) {
	if (at.w <= 0.0) {
		return vec3(0.0);
	}
	float d = distance(p, at.xyz) / at.w;
	float f = 1.0 - smoothstep(0.0, 1.0, d);
	return push.xyz * f * (1.0 + 0.38 * ripple(p));
}

vec3 all_dents(vec3 p) {
	return dent(p, dent_a, push_a) + dent(p, dent_b, push_b) + dent(p, dent_c, push_c) + dent(p, dent_d, push_d);
}

// Moves the vertex, tilts its normal to match and returns how crumpled the spot is.
float apply_dents(inout vec3 vertex, inout vec3 normal) {
	if (dent_a.w + dent_b.w + dent_c.w + dent_d.w <= 0.0) {
		return 0.0;
	}
	vec3 p = vertex + part_origin;
	vec3 move = all_dents(p);
	vec3 t = normalize(abs(normal.y) < 0.9 ? cross(normal, vec3(0, 1, 0)) : cross(normal, vec3(1, 0, 0)));
	vec3 b = cross(normal, t);
	const float e = 0.05;
	vec3 dt = t * e + all_dents(p + t * e) - move;
	vec3 db = b * e + all_dents(p + b * e) - move;
	vec3 n = cross(dt, db);
	normal = normalize(dot(n, normal) < 0.0 ? -n : n);
	vertex += move;
	return clamp(length(move) / 0.12, 0.0, 1.0);
}
