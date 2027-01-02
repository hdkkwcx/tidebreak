shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap;
// Foam left behind a boat, lying on the waves. UV.x runs across the wake, UV.y is its age from 0 to 1, COLOR.r how hard it was made.

#include "res://shaders/sea_waves.gdshaderinc"
instance uniform float strong = 1.0;  // more for the big ships
instance uniform float lift = 0.07;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float level = level_at(world.xz);
	vec3 move = swell(world.xz, calm(world.xz, max(level - ground_at(world.xz), 0.0))) + vec3(0.0, level, 0.0);
	VERTEX = vec3(VERTEX.x, lift + move.y, VERTEX.z);
}

void fragment() {
	float age = UV.y;
	float across = abs(UV.x * 2.0 - 1.0);
	float inside = smoothstep(1.0, 0.8, across);  // wandering edges must fade before the ribbon ends
	float grain = texture(noise_map, world.xz * 0.13).r * 0.5 + texture(noise_map, world.xz * 0.41).r * 0.5;
	float wander = texture(noise_map, world.xz * 0.055).r - 0.5;
	across = clamp(across + wander * 0.28, 0.0, 1.0);
	// A churned middle that dies quickly, and two crests that spread and last.
	float middle = smoothstep(0.55, 0.0, across) * pow(1.0 - age, 2.2);
	float crest = smoothstep(0.5, 0.86, across) * smoothstep(1.0, 0.93, across) * pow(1.0 - age, 1.3);
	float level = (middle * 0.78 + crest * 0.62) * COLOR.r * strong;
	float foam = smoothstep(1.02 - level, 1.42 - level, grain + 0.30);
	ALBEDO = vec3(0.80, 0.84, 0.84);
	ROUGHNESS = 0.9;
	// Aerated water glows pale between the flecks.
	float milk = (middle * 0.30 + crest * 0.12) * COLOR.r * strong;
	ALPHA = clamp(max(foam * 0.8, milk) * inside * smoothstep(0.0, 0.03, age), 0.0, 1.0);
}
