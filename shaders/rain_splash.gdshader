shader_type particles;
// One small crown of water for each drop that lands. CUSTOM: x random, y age from 0 to 1.
void start() {
	if (!RESTART_CUSTOM) { CUSTOM = vec4(0.0); }
	CUSTOM.y = 0.0;
	VELOCITY = vec3(0.0);
}

void process() {
	CUSTOM.y += DELTA / LIFETIME;
}
