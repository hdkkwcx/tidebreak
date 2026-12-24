shader_type particles;
// Drops fall from a square overhead until the height field under them says there is a roof, a car or the ground.
uniform vec3 fall = vec3(0.0, -13.0, 0.0);
uniform float reach = 17.0;

float rand(inout uint seed) {
	seed = seed * 747796405u + 2891336453u;
	uint word = ((seed >> ((seed >> 28u) + 4u)) ^ seed) * 277803737u;
	return float((word >> 22u) ^ word) / 4294967295.0;
}

void start() {
	uint seed = NUMBER * 1664525u + RANDOM_SEED;
	vec3 at = vec3(rand(seed) * 2.0 - 1.0, 0.0, rand(seed) * 2.0 - 1.0) * reach;
	at.y = rand(seed) * 2.0;
	VELOCITY = fall * (0.88 + 0.24 * rand(seed));
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = (EMISSION_TRANSFORM * vec4(at, 1.0)).xyz;
	CUSTOM = vec4(rand(seed));
}

void process() {
	if (COLLIDED) {
		mat4 spot = mat4(1.0);
		spot[3].xyz = TRANSFORM[3].xyz + COLLISION_NORMAL * COLLISION_DEPTH;
		emit_subparticle(spot, vec3(0.0), vec4(1.0), vec4(CUSTOM.x, 0.0, 0.0, 0.0), FLAG_EMIT_POSITION | FLAG_EMIT_CUSTOM);
		ACTIVE = false;
	}
}
