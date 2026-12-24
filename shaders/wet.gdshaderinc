// Rain on the ground. Weather sets both globals. Include this and call wet_ground() just before writing ALBEDO.
global uniform float wetness;
global uniform float rainfall;

float wet_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Rings spreading from drops, as a slope.
vec2 drop_rings(vec2 at, float time) {
	vec2 slope = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		vec2 p = at * (i == 0 ? 3.1 : 4.7) + float(i) * 17.3;
		vec2 cell = floor(p);
		float beat = time * 1.5 + wet_hash(cell) * 9.0;
		vec2 middle = 0.3 + 0.4 * vec2(wet_hash(cell + floor(beat) * 1.7), wet_hash(cell + floor(beat) * 2.9 + 5.0));
		vec2 away = fract(p) - middle;
		float r = length(away);
		float age = fract(beat);
		float ring = sin((r - age * 0.45) * 42.0) * smoothstep(0.1, 0.0, abs(r - age * 0.45)) * (1.0 - age);
		slope += away / max(r, 0.01) * ring * step(wet_hash(cell + floor(beat) + 3.0), 0.25 + rainfall);
	}
	return slope;
}

// `packed` is the value for NORMAL_MAP, `low` is noise from 0 to 1 whose low parts hold puddles, and `away` is the distance to the eye.
void wet_ground(inout vec3 colour, inout float rough, inout vec3 packed, vec2 at, float low, float away, float time) {
	if (wetness < 0.004) { return; }
	float damp = smoothstep(0.0, 0.5, wetness);
	float puddle = smoothstep(0.6, 0.43, low + (1.0 - wetness) * 0.3) * smoothstep(0.3, 0.8, wetness);
	colour *= mix(1.0, 0.52, damp);
	colour *= mix(1.0, 0.75, puddle);
	rough = mix(rough, min(rough * 0.45, 0.38), damp);
	rough = mix(rough, 0.05, puddle);
	packed.xy = mix(packed.xy, vec2(0.5), max(damp * 0.35, puddle * 0.97));
	if (rainfall > 0.01 && away < 22.0) {
		packed.xy += clamp(drop_rings(at, time), -1.0, 1.0) * 0.1 * (0.25 + 0.75 * puddle) * smoothstep(22.0, 8.0, away) * min(rainfall * 2.0, 1.0);
	}
}
