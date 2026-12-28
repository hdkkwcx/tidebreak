shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// Windows and lamp lenses. Cracks spread from the dents and with overall damage.

#include "res://src/vehicles/vehicle_dents.gdshaderinc"

instance uniform vec4 wear : instance_index(12) = vec4(0.0);  // unused, unused, soot, dirt
instance uniform float cracked : instance_index(14) = 0.0;  // not 13: a windscreen on a fork shares its mesh with lamps

varying vec3 local;
varying float crumple;
varying vec3 facing_out;

vec2 cell(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Distance to the nearest Voronoi edge.
float shards(vec2 x) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	vec2 mr = vec2(0.0);
	float best = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + cell(n + g) - f;
			if (dot(r, r) < best) {
				best = dot(r, r);
				mr = r;
			}
		}
	}
	best = 8.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + cell(n + g) - f;
			if (dot(mr - r, mr - r) > 0.0001) {
				best = min(best, dot(0.5 * (mr + r), normalize(r - mr)));
			}
		}
	}
	return best;
}

void vertex() {
	local = VERTEX + part_origin;
	facing_out = NORMAL;
	crumple = apply_dents(VERTEX, NORMAL);
}

void fragment() {
	vec3 tint = pow(COLOR.rgb, vec3(2.2));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, 4.0);
	float clear_lens = step(0.3, max(COLOR.r, COLOR.g));
	float coloured = clear_lens * step(COLOR.g, COLOR.r * 0.5);
	float alpha = mix(0.44, 0.10, clear_lens);
	alpha = mix(alpha, 0.55, coloured);
	tint *= mix(1.0, 0.15, clear_lens * (1.0 - coloured));
	float crack = 0.0;
	if (cracked > 0.01) {
		// Unroll the pane so shards keep their shape on raked screens.
		vec2 at = abs(facing_out.x) > 0.6 ? local.zy : vec2(local.x, local.y * 0.5 - local.z * 0.87 * sign(facing_out.z));
		float wide = shards(at * 3.4);
		float fine = shards(at * 13.0);
		crack = (1.0 - smoothstep(0.004, 0.014, wide)) + 0.7 * (1.0 - smoothstep(0.0, 0.04, fine)) * smoothstep(0.55, 1.1, cracked);
		crack = clamp(crack, 0.0, 1.0) * smoothstep(0.0, 0.3, cracked);
		crack *= mix(1.0, smoothstep(0.05, 0.3, crumple), clear_lens);
	}
	ALBEDO = mix(tint, vec3(0.55, 0.6, 0.6), crack * 0.8);
	ALPHA = clamp(alpha + fresnel * 0.4 + crack * 0.42 + wear.z * 0.6, 0.0, 1.0);
	ROUGHNESS = mix(0.03, 0.5, max(crack, wear.z));
	METALLIC = 0.0;
	SPECULAR = 0.6;
}
