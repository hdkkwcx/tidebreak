shader_type spatial;
// Carriageways, junctions, kerbs, pavements and verges.
// UV is (metres right of the centre line, metres along). UV2 is (metres from the near end, metres from the far end).
// COLOR: r = lanes each way / 8, g = lane width / 8, b = half width / 16, a = kind:
// 0.0 carriageway, 0.2 with parking bays, 0.4 with crossings at both ends, 0.5 parking and crossings, 0.6 bare junction,
// 0.7 kerb, 0.8 pavement, 0.9 cobbled pavement, 1.0 gravel verge.
#include "res://shaders/city_layers.gdshaderinc"
#include "res://shaders/wet.gdshaderinc"
#include "res://shaders/tube.gdshaderinc"

uniform float night = 0.0;
uniform vec3 lamp_colour : source_color = vec3(1.0, 0.66, 0.36);
const float LAMP_SPACING = 30.0;

varying vec3 world;
varying vec3 along_view;

// Cast iron set into the street: x is coverage, y the light on its raised pattern.
vec2 ironwork(vec2 at, bool round_lid, float half_size) {
	float d = round_lid ? length(at) : max(abs(at.x), abs(at.y));
	float blur = max(fwidth(d), 0.002);
	float cover = smoothstep(half_size + blur, half_size - blur, d);
	float ring = smoothstep(half_size * 0.8, half_size * 0.84, d);
	vec2 tread = abs(fract(at * 13.0 + (floor(at.yx * 13.0) * 0.5)) - 0.5);
	return vec2(cover, mix(0.55 + 0.6 * step(tread.x + tread.y, 0.42), 0.8, ring) * mix(1.0, 0.25, smoothstep(half_size * 0.95, half_size, d)));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, -1.0);
}

float line(float at, float centre, float width) {
	float blur = max(fwidth(at), 0.004);
	return smoothstep(width * 0.5 + blur, width * 0.5 - blur * 0.2, abs(at - centre)) * min(1.0, width / blur);
}

float dash(float at, float period, float filled) {
	float blur = max(fwidth(at), 0.01);
	float p = mod(at, period);
	return smoothstep(0.0, blur, p) * (1.0 - smoothstep(filled, filled + blur, p));
}

void fragment() {
	float kind = COLOR.a;
	float broad = texture(noise_map, world.xz * 0.017).r;
	float fine = texture(noise_map, world.xz * 0.19).r;
	vec3 colour;
	vec3 surface;
	float across = UV.x;
	float along = UV.y;
	if (kind < 0.65) {
		vec2 uv = world.xz;
		vec3 fresh = texture(colour_layers, vec3(uv / LAYER_METRES[18], 18.0)).rgb;
		vec3 old = texture(colour_layers, vec3(uv / LAYER_METRES[17], 17.0)).rgb;
		vec3 fresh_s = texture(surface_layers, vec3(uv / LAYER_METRES[18], 18.0)).rgb;
		vec3 old_s = texture(surface_layers, vec3(uv / LAYER_METRES[17], 17.0)).rgb;
		// Newer resurfaced stretches over old cracked tarmac.
		float patch_mask = smoothstep(0.48, 0.53, broad + (fine - 0.5) * 0.09);
		colour = mix(old * vec3(0.44, 0.455, 0.48), vec3(dot(fresh, vec3(0.33))) * vec3(0.98, 0.98, 1.0), patch_mask);
		surface = mix(old_s, fresh_s, patch_mask);
		float lanes = round(COLOR.r * 8.0);
		if (kind < 0.55 && lanes > 0.5) {
			float lane_width = COLOR.g * 8.0;
			float half_width = COLOR.b * 16.0;
			bool parking = (kind > 0.1 && kind < 0.3) || kind > 0.45;
			bool crossing = kind > 0.3;
			float end = min(UV2.x, UV2.y);
			// Tyres polish two tracks in every lane and leave a darker oil line between them.
			float in_lane = mod(abs(across), lane_width) - lane_width * 0.5;
			float lane_area = step(abs(across), lanes * lane_width);
			float tracks = exp(-pow((abs(in_lane) - 0.78) / 0.3, 2.0)) * lane_area;
			colour *= 1.0 - 0.12 * tracks - 0.14 * exp(-in_lane * in_lane * 7.0) * lane_area * (0.4 + broad);
			surface.b *= 1.0 - 0.12 * tracks;
			float paint = 0.0;
			float amber = 0.0;
			float clear = crossing ? smoothstep(5.6, 5.9, end) : 1.0;
			if (lanes > 1.5) {
				amber = max(line(abs(across), 0.13, 0.11), 0.0) * clear;
				paint = line(abs(across), lane_width, 0.12) * dash(along, 9.0, 3.0) * clear;
			} else {
				float solid = 1.0 - smoothstep(16.0, 17.0, end);
				paint = line(across, 0.0, 0.12) * max(dash(along, 7.5, 3.0), solid) * clear;
			}
			float edge = lanes * lane_width;
			if (parking) {
				float bays = smoothstep(9.8, 10.0, end);
				paint = max(paint, line(abs(across), edge, 0.1) * bays);
				paint = max(paint, line(mod(along, 6.4), 3.2, 0.1) * step(edge, abs(across)) * bays);
			} else {
				paint = max(paint, line(abs(across), half_width - 0.28, 0.1) * clear);
			}
			if (crossing) {
				// Zebra, then a stop line on the approaching side only.
				float bars = smoothstep(0.24, 0.27, abs(fract(across / 1.1) - 0.5)) * step(abs(across), half_width - 0.35);
				paint = max(paint, bars * smoothstep(0.75, 0.8, end) * smoothstep(3.75, 3.7, end));
				bool near_start = UV2.x < UV2.y;
				float approach = near_start ? step(across, -0.1) : step(0.1, across);
				paint = max(paint, line(end, 5.1, 0.42) * approach * step(abs(across), edge - 0.15));
			}
			float worn = smoothstep(0.2, 0.62, fine + 0.25 - 0.18 * tracks);
			colour = mix(colour, vec3(0.62, 0.62, 0.59), paint * worn * 0.86);
			colour = mix(colour, vec3(0.62, 0.37, 0.07), amber * worn * 0.86);
			surface.b = mix(surface.b, 0.6, max(paint, amber) * worn * 0.7);
		}
		if (kind < 0.55 && COLOR.b > 0.0) {
			// Drain lids in the lanes and gratings along the kerb.
			float block = floor(along / 41.0);
			float shift = hash21(vec2(block, floor(COLOR.b * 160.0)));
			vec2 lid = ironwork(vec2(across - (shift - 0.5) * 4.6, mod(along, 41.0) - 8.0 - shift * 24.0), true, 0.36);
			vec2 grate_at = vec2(COLOR.b * 16.0 - abs(across) - 0.26, mod(along, 27.0) - 13.5);
			float grate = step(max(abs(grate_at.x) / 0.2, abs(grate_at.y) / 0.42), 1.0);
			colour = mix(colour, vec3(0.085, 0.082, 0.08) * lid.y, lid.x);
			colour = mix(colour, vec3(0.05) * step(0.5, fract(grate_at.y * 12.0)), grate);
			surface.b = mix(surface.b, 0.5, lid.x);
		}
		// Grit gathers at the kerb.
		float gutter = smoothstep(0.9, 0.0, COLOR.b * 16.0 - abs(across));
		colour *= 1.0 - 0.3 * gutter * step(0.01, COLOR.b);
	} else {
		float layer = kind < 0.75 ? 12.0 : (kind < 0.85 ? 13.0 : (kind < 0.95 ? 14.0 : 19.0));
		vec2 uv = kind > 0.95 ? world.xz : vec2(along, across);
		uv /= LAYER_METRES[int(layer)];
		colour = texture(colour_layers, vec3(uv, layer)).rgb;
		surface = texture(surface_layers, vec3(uv, layer)).rgb;
		if (kind < 0.75) {
			// Dressed basalt kerbstones.
			colour *= vec3(0.70, 0.76, 0.86) * (0.6 + 0.4 * smoothstep(0.0, 0.012, abs(fract(along) - 0.5) - 0.0));
		} else if (kind < 0.85) {
			colour *= vec3(0.80, 0.88, 1.0);
		} else if (kind < 0.95) {
			colour *= vec3(0.80, 0.90, 1.02);
		} else {
			colour = mix(vec3(dot(colour, vec3(0.33))), colour, 0.35) * vec3(0.52, 0.5, 0.49);
		}
		if (kind > 0.75 && kind < 0.95 && along < 900.0) {
			// Years of repairs: slabs that never matched, tarmac let in over a trench, iron covers, chewing gum.
			float slab = hash21(floor(vec2(along, across) / vec2(1.3, 0.87)));
			colour *= mix(0.9, 1.1, slab);
			float stretch = floor(along / 19.0);
			float luck = hash21(vec2(stretch, floor(world.x * 0.01)));
			float at = mod(along, 19.0) - 3.0 - luck * 11.0;
			if (luck < 0.3) {
				float trench = step(abs(at), 0.45 + luck) * smoothstep(0.42, 0.5, across);
				colour = mix(colour, vec3(0.115, 0.115, 0.12) * (0.75 + fine * 0.5), trench * 0.92);
				surface.b = mix(surface.b, 0.9, trench);
			} else if (luck > 0.55) {
				vec2 lid = ironwork(vec2(across - 0.95, at), false, luck > 0.8 ? 0.3 : 0.17);
				colour = mix(colour, vec3(0.11, 0.105, 0.1) * lid.y, lid.x);
				surface.b = mix(surface.b, 0.45, lid.x);
			}
			vec2 spot = floor(vec2(along, across) * 2.6);
			vec2 middle = vec2(hash21(spot), hash21(spot + 9.0)) * 0.7 + 0.15;
			float gum = step(length(fract(vec2(along, across) * 2.6) - middle), 0.055) * step(0.62, hash21(spot + 21.0));
			colour *= 1.0 - 0.35 * gum;
		}
		colour *= mix(0.72, 1.12, broad) * mix(0.9, 1.05, fine);
	}
	vec3 relief = surface_normal(surface);
	float rough = clamp(surface.b, 0.3, 1.0);
	if (!in_tube(world)) wet_ground(colour, rough, relief, world.xz, mix(broad, fine, 0.45), length(VERTEX), TIME);
	ALBEDO = colour;
	NORMAL_MAP = relief;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	// Pools of lamplight for distances where no real lamp is lit.
	if (night > 0.0 && COLOR.b > 0.0 && kind < 0.55) {
		float distance_fade = smoothstep(55.0, 95.0, length(VERTEX));
		float side = mod(floor(along / LAMP_SPACING), 2.0) * 2.0 - 1.0;
		vec2 to_lamp = vec2(across - side * COLOR.b * 13.0, mod(along, LAMP_SPACING) - LAMP_SPACING * 0.5);
		EMISSION = colour * lamp_colour * exp(-dot(to_lamp, to_lamp) / 70.0) * night * distance_fade * 5.0;
	}
}
