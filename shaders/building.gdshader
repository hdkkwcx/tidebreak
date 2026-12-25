shader_type spatial;
// Every opaque man-made surface: walls, roofs, trim, kerbs, props. COLOR.rgb tints, COLOR.a picks the layer,
// UV is (metres above the building's own ground, baked occlusion).
#include "res://shaders/city_layers.gdshaderinc"
global uniform float wetness;
#include "res://shaders/tube.gdshaderinc"
// Rooms that can be entered, where rain does not reach: world to room, and half the size of each.
uniform mat4 rooms[8];
uniform vec3 room_half[8];
uniform int room_count = 0;

varying vec2 metres;
varying flat int layer;
varying vec3 world;

void vertex() {
	vec3 up = abs(NORMAL.y) > 0.98 ? vec3(0.0, 0.0, -sign(NORMAL.y)) : vec3(0.0, 1.0, 0.0);
	TANGENT = normalize(cross(up, NORMAL));
	BINORMAL = cross(NORMAL, TANGENT);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 t = mat3(MODEL_MATRIX) * TANGENT;
	vec3 b = mat3(MODEL_MATRIX) * BINORMAL;
	metres = vec2(dot(world, t), -dot(world, b));
	layer = int(COLOR.a * 255.0) / 8;
}

void fragment() {
	vec2 uv = metres / LAYER_METRES[layer];
	vec3 colour = texture(colour_layers, vec3(uv, float(layer))).rgb;
	vec3 surface = texture(surface_layers, vec3(uv, float(layer))).rgb;
	if (layer == 16) {
		// Dressed basalt: sawn faces with fine joints. The cliff rock itself reads as rubble on a column or a step.
		vec2 fine_uv = metres / 1.7;
		vec3 sawn = texture(colour_layers, vec3(fine_uv, 11.0)).rgb;
		colour = mix(vec3(dot(sawn, vec3(0.33))) * vec3(0.20, 0.19, 0.18), colour, 0.12);
		surface = texture(surface_layers, vec3(fine_uv, 11.0)).rgb;
		float course = floor(metres.y / 0.46);
		vec2 block = vec2(fract(metres.x / 0.92 + 0.5 * mod(course, 2.0)) * 0.92, fract(metres.y / 0.46) * 0.46);
		float joint = min(min(block.x, 0.92 - block.x), min(block.y, 0.46 - block.y));
		float blur = max(fwidth(metres.x) + fwidth(metres.y), 0.004);
		colour *= 1.0 - 0.45 * smoothstep(0.007 + blur, 0.007, joint) * min(1.0, 0.014 / blur);
		colour *= mix(0.88, 1.1, hash21(vec2(floor(metres.x / 0.92 + 0.5 * mod(course, 2.0)), course)));
	}
	// Broad stains break up the repeat; walls are dirtier near the ground and streaked by rain.
	float broad = texture(noise_map, world.xz * 0.021 + world.y * 0.013).r;
	float streak = texture(noise_map, vec2(metres.x * 0.32, metres.y * 0.018)).r;
	vec3 n = normalize(cross(dFdx(world), dFdy(world)));
	float wall = 1.0 - smoothstep(0.3, 0.7, abs(n.y));
	float dirt = wall * (smoothstep(1.6, 0.0, UV.x) * (0.25 + 0.5 * broad) + smoothstep(0.52, 0.78, streak) * 0.3);
	colour *= COLOR.rgb * mix(0.84, 1.14, broad);
	colour = mix(colour, colour * vec3(0.46, 0.42, 0.37), dirt);
	ALBEDO = colour * mix(0.45, 1.0, UV.y);
	AO = UV.y;
	NORMAL_MAP = surface_normal(surface);
	NORMAL_MAP_DEPTH = 1.0;
	// Rain darkens and polishes what faces up, and walls a little.
	float soaked = wetness * mix(0.3, 1.0, smoothstep(0.3, 0.8, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y));
	if (soaked > 0.0) {
		if (in_tube(world)) { soaked = 0.0; }
		for (int i = 0; i < room_count; i++) {
			vec3 in_room = abs((rooms[i] * vec4(world, 1.0)).xyz) - room_half[i];
			if (max(in_room.x, max(in_room.y - 0.2, in_room.z)) < 0.03) { soaked = 0.0; }
		}
	}
	ALBEDO *= 1.0 - 0.38 * soaked;
	ROUGHNESS = clamp(surface.b, 0.25, 1.0) * (1.0 - 0.55 * soaked);
	SPECULAR = 0.4;
}
