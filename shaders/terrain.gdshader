shader_type spatial;
// Island ground. COLOR: r = paved yards, g = black sand, b = lushness, a = ash and cinder.
#include "res://shaders/city_layers.gdshaderinc"
#include "res://shaders/wet.gdshaderinc"

varying vec3 world;
varying vec3 ground_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ground_normal = NORMAL;
	TANGENT = normalize(cross(vec3(0.0, 0.0, -1.0), NORMAL));
	BINORMAL = cross(NORMAL, TANGENT);
}

struct Sample { vec3 colour; vec3 surface; };

void add(inout vec3 colour, inout vec3 surface, inout float total, vec2 at, float layer, vec3 tint, float weight, vec2 dx, vec2 dy) {
	if (weight < 0.02) { return; }
	float m = 1.0 / LAYER_METRES[int(layer)];
	vec3 c = textureGrad(colour_layers, vec3(at * m, layer), dx * m, dy * m).rgb;
	vec3 s = textureGrad(surface_layers, vec3(at * m, layer), dx * m, dy * m).rgb;
	// Brighter grains win near a border, which reads as stones poking through.
	float w = weight * weight * (0.25 + dot(c, vec3(1.2)));
	colour += c * tint * w;
	surface += s * w;
	total += w;
}

void fragment() {
	vec3 n = normalize(ground_normal);
	vec2 flat_dx = dFdx(world.xz);
	vec2 flat_dy = dFdy(world.xz);
	float broad = texture(noise_map, world.xz * 0.006).r;
	float mid = texture(noise_map, world.xz * 0.041 + 0.37).r;
	float steep = smoothstep(0.86, 0.68, n.y + (mid - 0.5) * 0.16);
	float level = 1.0 - steep;
	float paved = COLOR.r * level;
	float sand = COLOR.g * (1.0 - paved) * level;
	float ash = COLOR.a * (1.0 - paved) * (1.0 - sand) * level;
	float green = max(level - paved - sand - ash, 0.0);
	float lush = smoothstep(0.35, 0.65, COLOR.b + (mid - 0.5) * 0.7) * green;
	vec3 colour = vec3(0.0);
	vec3 surface = vec3(0.0);
	float total = 0.0001;
	if (steep > 0.02) {
		// Rock is projected from the side it faces.
		float side = smoothstep(0.35, 0.65, abs(n.x) / (abs(n.x) + abs(n.z)));
		vec2 face = side > 0.5 ? world.zy : world.xy;
		vec2 face_dx = side > 0.5 ? dFdx(world.zy) : dFdx(world.xy);
		vec2 face_dy = side > 0.5 ? dFdy(world.zy) : dFdy(world.xy);
		// Two scales, slowly shifted, hide the repeat; lava beds show as faint level bands.
		vec2 bend = (vec2(texture(noise_map, face * 0.0021).r, texture(noise_map, face * 0.0021 + 0.5).r) - 0.5) * 7.0;
		float mix_rock = smoothstep(0.38, 0.62, texture(noise_map, face * 0.013).r);
		float bed = texture(noise_map, vec2(face.x * 0.004, world.y * 0.055)).r;
		vec3 tone = mix(vec3(0.72, 0.76, 0.84), vec3(1.25, 1.2, 1.15), smoothstep(0.35, 0.65, bed));
		add(colour, surface, total, face * 0.55 + bend, 15.0, vec3(1.3, 1.6, 1.95) * tone, steep * mix_rock, face_dx * 0.55, face_dy * 0.55);
		add(colour, surface, total, face * vec2(0.8, 0.62) + bend, 16.0, vec3(0.62, 0.78, 1.0) * tone, steep * (1.0 - mix_rock), face_dx * 0.8, face_dy * 0.62);
	}
	add(colour, surface, total, world.xz, 14.0, vec3(0.60, 0.69, 0.80), paved * smoothstep(0.2, 0.42, mid), flat_dx, flat_dy);
	add(colour, surface, total, world.xz, 12.0, vec3(0.40, 0.47, 0.60), paved * (1.0 - smoothstep(0.2, 0.42, mid)), flat_dx, flat_dy);
	add(colour, surface, total, world.xz, 20.0, vec3(0.036, 0.078, 0.215), sand, flat_dx, flat_dy);
	add(colour, surface, total, world.xz, 19.0, vec3(0.17, 0.185, 0.25), ash, flat_dx, flat_dy);
	add(colour, surface, total, world.xz, 21.0, vec3(0.62, 0.95, 0.75), green - lush, flat_dx, flat_dy);
	add(colour, surface, total, world.xz, 23.0, vec3(0.2, 0.42, 0.24), lush, flat_dx, flat_dy);
	colour /= total;
	surface /= total;
	colour *= mix(0.62, 1.3, broad) * mix(0.82, 1.12, mid);
	// Grass is never one green: straw where it dries out, moss in the hollows, a finer mottle underfoot.
	float fine = texture(noise_map, world.xz * 0.23).r;
	float dry = smoothstep(0.5, 0.72, texture(noise_map, world.xz * 0.017 + 0.61).r + (fine - 0.5) * 0.35);
	colour = mix(colour, colour * vec3(1.35, 1.14, 0.78), dry * clamp(green, 0.0, 1.0) * 0.75);
	colour *= mix(1.0, mix(0.7, 1.28, smoothstep(0.3, 0.7, fine)), clamp(green, 0.0, 1.0));
	// Snow on the tops of The Glassback. Port Maren's ridge is lower and warmer.
	float cold = smoothstep(2000.0, 2600.0, world.x) * smoothstep(146.0, 188.0, world.y + (mid - 0.5) * 60.0 + (broad - 0.5) * 40.0) * smoothstep(0.46, 0.74, n.y + (fine - 0.5) * 0.25);
	colour = mix(colour, vec3(0.50, 0.54, 0.60) * mix(0.88, 1.06, fine), cold);
	surface = mix(surface, vec3(0.5, 0.5, 0.85), cold);
	// Tide lines and drifts on the sand: pale grit left behind by the last few waves, glassy grains in the sun.
	float tide = texture(noise_map, vec2(world.x * 0.006, world.z * 0.006)).r;
	float grit = smoothstep(0.46, 0.5, fract(world.y * 1.35 + tide * 2.2)) * smoothstep(0.56, 0.5, fract(world.y * 1.35 + tide * 2.2));
	colour += vec3(0.030, 0.031, 0.032) * grit * sand * smoothstep(0.35, 0.6, fine);
	float spark = step(0.988, hash21(floor(world.xz * 90.0))) * smoothstep(14.0, 4.0, length(VERTEX));
	colour += vec3(0.09, 0.1, 0.12) * spark * sand;
	// Wet band at the waterline.
	float wet = smoothstep(1.5, 0.1, world.y);
	vec3 relief = surface_normal(surface);
	float rough = clamp(surface.b, 0.5, 1.0);
	// Earth drinks the rain, so only paving holds puddles.
	wet_ground(colour, rough, relief, world.xz, mix(1.0, mid, paved), length(VERTEX), TIME);
	ALBEDO = colour * mix(1.0, 0.5, wet);
	NORMAL_MAP = relief;
	ROUGHNESS = mix(rough, 0.28, wet);
	SPECULAR = 0.35;
	// Sunlight does not glint off sand that lies under water.
	float sunk = smoothstep(0.05, -0.4, world.y);
	ROUGHNESS = mix(ROUGHNESS, 1.0, sunk);
	SPECULAR *= 1.0 - sunk;
}
