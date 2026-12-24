shader_type spatial;
render_mode cull_disabled;
// Real grass round the viewer. Nothing is placed by the game: each instance is one cell of a grid that is fixed to the
// world, and finds its own ground, density and colour in the maps below. Instances with nothing to grow fold away.
// Mesh: UV = (across the blade -1 to 1, up it 0 to 1), UV2 = (root x, root z), COLOR = (turn, height, bend, 1 for a flower head).
uniform sampler2D ground : filter_nearest, repeat_disable;  // metres
uniform sampler2D cover : filter_linear, repeat_disable;  // r how much grows, g (metres to the kerb + 8) / 16, b lushness
uniform sampler2D built : filter_linear, repeat_disable;  // r where a building, steps or a yard stand
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform vec3 eye;
uniform float spacing = 0.4;
uniform int side = 120;
uniform float inner = 0.0;  // the finer patch covers everything nearer than this
uniform float blade = 0.011;  // half width in metres
uniform float tall = 0.3;
uniform vec2 corner = vec2(-1024.0);  // of the map
uniform float samples = 513.0;  // along a side of it
const float CELL = 4.0;

varying float up;
varying vec3 tone;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// The same two triangles per cell as the ground mesh.
float level(vec2 at) {
	vec2 g = clamp((at - corner) / CELL, vec2(0.0), vec2(samples - 1.01));
	ivec2 i = ivec2(g);
	vec2 f = g - vec2(i);
	float b = texelFetch(ground, i + ivec2(1, 0), 0).r;
	float c = texelFetch(ground, i + ivec2(0, 1), 0).r;
	if (f.x + f.y <= 1.0) {
		float a = texelFetch(ground, i, 0).r;
		return a + (b - a) * f.x + (c - a) * f.y;
	}
	float d = texelFetch(ground, i + ivec2(1, 1), 0).r;
	return d + (c - d) * (1.0 - f.x) + (b - d) * (1.0 - f.y);
}

void vertex() {
	vec2 cell = floor(eye.xz / spacing) + vec2(float(INSTANCE_ID % side), float(INSTANCE_ID / side)) - float(side / 2);
	float one = hash21(cell * 0.137 + 3.0);
	float two = hash21(cell.yx * 0.271 + 11.0);
	vec2 at = (cell + vec2(one, two)) * spacing;
	float reach = float(side) * spacing * 0.5;
	float away = length(at - eye.xz);
	vec4 here = textureLod(cover, ((at - corner) / CELL + 0.5) / samples, 0.0);
	float grows = here.r * smoothstep(0.52, 0.56, here.g) * (1.0 - smoothstep(0.2, 0.6, textureLod(built, (at - corner) / ((samples - 1.0) * CELL), 0.0).r));
	float patches = textureLod(noise_map, at * 0.03, 0.0).r;
	// Thick where it is lush, thin and gappy where the soil is poor.
	grows *= smoothstep(0.12, 0.5, patches + here.b * 0.45 - 0.1);
	float keep = step(fract(one * 7.31 + two * 3.17), grows);
	float fade = smoothstep(reach, reach * 0.72, away) * smoothstep(inner * 0.86, inner, away + 0.001);
	float size = keep * fade;
	if (size < 0.02) {
		VERTEX = vec3(0.0, -200.0, 0.0);
	} else {
		float dry = smoothstep(0.54, 0.76, textureLod(noise_map, at * 0.017 + 0.61, 0.0).r + (one - 0.5) * 0.3);
		bool head = COLOR.a > 0.5;
		float bloom = step(0.93, fract(two * 13.7)) * step(0.42, patches);
		float turn = COLOR.r * TAU + one * TAU;
		vec2 out_dir = vec2(cos(turn), sin(turn));
		float high = tall * (0.55 + COLOR.g * 0.75) * (0.65 + patches * 0.9) * mix(0.8, 1.15, here.b) * size;
		float bend = (0.15 + COLOR.b * 0.65) * high;
		float gust = sin(TIME * 1.3 + dot(at, vec2(0.31, 0.23))) * 0.6 + sin(TIME * 3.1 + dot(at, vec2(0.9, 1.3)) + COLOR.r * 9.0) * 0.3;
		float lift = UV.y;
		vec2 root = at + (mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * UV2) * spacing * 1.3;
		vec2 lean = out_dir * bend * lift * lift + vec2(0.8, 0.4) * gust * 0.10 * high * lift * lift;
		vec2 flat_side = vec2(-out_dir.y, out_dir.x);
		float width = blade * (1.0 - lift * 0.85) * (0.7 + size * 0.3);
		float y = level(root) - 0.03;
		vec3 p = vec3(root.x + lean.x, y + high * lift * (1.0 - 0.18 * COLOR.b), root.y + lean.y);
		p.xz += flat_side * UV.x * width;
		tone = mix(vec3(0.062, 0.125, 0.026), vec3(0.10, 0.155, 0.036), COLOR.g) * mix(0.75, 1.15, patches);
		tone = mix(tone, vec3(0.175, 0.155, 0.062), dry * (0.45 + 0.5 * COLOR.r));
		if (head) {
			float r = 0.022 * bloom * size;
			vec2 stand = at + out_dir * 0.05;
			p = vec3(stand.x, level(stand) + tall * 1.25 * size * bloom, stand.y) + vec3(UV.x * flat_side.x, (UV.y - 0.5) * 1.6, UV.x * flat_side.y) * r;
			tone = mix(vec3(0.62, 0.55, 0.12), mix(vec3(0.55, 0.52, 0.5), vec3(0.35, 0.16, 0.42), step(0.5, one)), step(0.35, two * 13.7 - floor(two * 13.7) - 0.93 + one * 0.7));
			lift = 1.0;
		}
		VERTEX = p;
		NORMAL = normalize(vec3(out_dir.x * 0.45, 1.0, out_dir.y * 0.45));
		up = lift;
	}
}

void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = tone * mix(0.85, 1.75, up);
	AO = mix(0.7, 1.0, up);
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	BACKLIGHT = tone * 0.5 * up;
}
