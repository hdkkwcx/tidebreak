shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
// Every opaque vehicle surface. Finish comes from vertex data (see tools/blender/vehicle_kit.py):
// COLOR.rgb sRGB colour, UV = metallic and roughness, UV2.x = lamp channel / 16.
// Dents, lamps and dirt are per-instance, so all cars share two materials.

#include "res://src/vehicles/vehicle_dents.gdshaderinc"

uniform bool is_paint = false;

instance uniform vec4 paint : source_color, instance_index(9) = vec4(0.5, 0.5, 0.5, 0.35);  // a = flake strength
instance uniform vec4 lamps_a : instance_index(10) = vec4(0.0);  // head, running, tail, brake
instance uniform vec4 lamps_b : instance_index(11) = vec4(0.0);  // reverse, left, right, sign
instance uniform vec4 wear : instance_index(12) = vec4(0.0);     // beacon a, beacon b, soot, dirt
instance uniform vec4 lamp_tint : instance_index(13) = vec4(1.0);  // of the headlamps, compared with plain ones
instance uniform vec4 band : source_color, instance_index(14) = vec4(0.851, 0.839, 0.784, 0.0);  // second colour of an aircraft, a = 16ths of what wears it, see Livery

varying vec3 local;
varying flat int channel;
varying float crumple;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	local = VERTEX + part_origin;
	crumple = apply_dents(VERTEX, NORMAL);
	channel = int(UV2.x * 16.0 + 0.5);
}

void fragment() {
	vec3 colour = pow(COLOR.rgb, vec3(2.2));
	float metal = UV.x;
	float rough = UV.y;
	bool lamp = channel > 0 && channel < 11;
	bool second = channel == 11 || (channel > 11 && (int(band.a * 16.0 + 0.5) >> (channel - 12) & 1) == 1);
	if (second && !is_paint) {
		colour = band.rgb;
	}
	if (is_paint) {
		colour = second ? band.rgb : paint.rgb;
		// Flake sparkles close up and averages out with distance.
		float near = clamp(1.0 - length(VERTEX) / 9.0, 0.0, 1.0);
		float flake = hash(floor(local * 900.0)) - 0.5;
		float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		metal = paint.a * 0.75;
		rough = mix(0.42, 0.30, paint.a) + flake * 0.10 * near * paint.a;
		colour *= 1.0 + (flake * 0.35 * near + (facing - 0.6) * 0.25) * paint.a;
		CLEARCOAT = 1.0;
		CLEARCOAT_ROUGHNESS = 0.09;
	}
	float patches = noise(local * vec3(3.0, 5.0, 3.0)) * 0.6 + noise(local * 17.0) * 0.4;
	float road = smoothstep(0.75, 0.15, local.y) * patches;
	float dirt = clamp(road * (0.35 + wear.w) + wear.w * patches * 0.5, 0.0, 0.85) * (lamp ? 0.0 : 1.0);
	colour = mix(colour, vec3(0.105, 0.092, 0.075), dirt * 0.6);
	rough = mix(rough, 0.9, dirt * 0.7);
	metal *= 1.0 - dirt * 0.8;
	// Scraped to primer and steel where it has been hit hard.
	float scrape = smoothstep(0.45, 1.0, crumple) * smoothstep(0.60, 0.72, noise(local * vec3(14.0, 60.0, 9.0)) * 0.7 + noise(local * 23.0) * 0.3);
	colour = mix(colour, vec3(0.13, 0.125, 0.12), scrape * 0.7);
	rough = mix(rough, 0.55, scrape);
	float soot = clamp(wear.z * (0.75 + 0.5 * patches), 0.0, 1.0);
	colour = mix(colour, vec3(0.012, 0.011, 0.010) + vec3(0.05, 0.022, 0.01) * patches * patches, soot);
	rough = mix(rough, 0.95, soot);
	metal *= 1.0 - soot;
	if (is_paint) {
		CLEARCOAT *= (1.0 - dirt) * (1.0 - scrape) * (1.0 - soot);
	}
	float glow = 0.0;
	if (lamp) {
		float level[11] = float[](0.0, lamps_a.x * 9.0, lamps_a.y * 3.0, lamps_a.z * 1.6, lamps_a.w * 6.0, lamps_b.x * 4.0,
				lamps_b.y * 5.0, lamps_b.z * 5.0, wear.x * 14.0, wear.y * 14.0, lamps_b.w * 0.9);
		glow = level[channel];
	}
	vec3 shine = channel == 1 || channel == 2 ? lamp_tint.rgb : vec3(1.0);
	ALBEDO = colour;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	EMISSION = colour * shine * glow * (1.0 - soot);
	AO = 1.0 - 0.35 * smoothstep(0.35, 0.1, local.y);
}
