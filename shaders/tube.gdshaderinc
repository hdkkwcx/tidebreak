// The road tunnel, which rain does not reach: its two ends, set by the city that has one.
uniform vec3 tube_from = vec3(0.0);
uniform vec3 tube_to = vec3(0.0);

bool in_tube(vec3 at) {
	vec3 run = tube_to - tube_from;
	float t = dot(at - tube_from, run) / max(dot(run, run), 1.0);
	vec3 away = at - tube_from - run * t;
	return t > 0.0 && t < 1.0 && abs(away.y - 3.0) < 4.5 && length(away.xz) < 6.5;
}
