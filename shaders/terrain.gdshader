shader_type spatial;
// Island ground. COLOR: r = paved yards, g = black sand, b = lushness, a = ash and cinder.
#include "res://shaders/city_layers.gdshaderinc"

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
		add(colour, surface, total, world.zy, 15.0, vec3(1.5, 1.5, 1.55), steep * side, dFdx(world.zy), dFdy(world.zy));
		add(colour, surface, total, world.xy, 16.0, vec3(1.15, 1.17, 1.22), steep * (1.0 - side), dFdx(world.xy), dFdy(world.xy));
	}
	add(colour, surface, total, world.xz, 14.0, vec3(0.62, 0.64, 0.68), paved * smoothstep(0.35, 0.45, mid), flat_dx, flat_dy);
	add(colour, surface, total, world.xz, 12.0, vec3(0.66, 0.66, 0.68), paved * (1.0 - smoothstep(0.35, 0.45, mid)), flat_dx, flat_dy);
	add(colour, surface, total, world.xz, 20.0, vec3(0.2, 0.21, 0.24), sand, flat_dx, flat_dy);
	add(colour, surface, total, world.xz, 19.0, vec3(0.34, 0.33, 0.35), ash, flat_dx, flat_dy);
	add(colour, surface, total, world.xz, 21.0, vec3(0.62, 0.72, 0.62), green - lush, flat_dx, flat_dy);
	add(colour, surface, total, world.xz, 23.0, vec3(0.5, 0.62, 0.42), lush, flat_dx, flat_dy);
	colour /= total;
	surface /= total;
	colour *= mix(0.62, 1.3, broad) * mix(0.82, 1.12, mid);
	// Wet band at the waterline.
	float wet = smoothstep(1.5, 0.1, world.y);
	ALBEDO = colour * mix(1.0, 0.5, wet);
	NORMAL_MAP = surface_normal(surface);
	ROUGHNESS = mix(clamp(surface.b, 0.5, 1.0), 0.28, wet);
	SPECULAR = 0.35;
}
