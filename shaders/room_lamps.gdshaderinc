// A room and its furniture under lamps that never move. Their light is worked out here, by the engine's own formulas:
// a real lamp costs every pixel it reaches, those of the street as well. Interiors sets it up.
#include "res://shaders/painted.gdshaderinc"

const int MOST_LAMPS = 10;
uniform vec3 lamp_at[MOST_LAMPS];  // in the space of the mesh, all shining down
uniform float lamp_power[MOST_LAMPS];
uniform float lamp_range[MOST_LAMPS];
uniform int lamp_count = 0;
uniform vec3 lamp_colour : source_color = vec3(1.0);
uniform float lamp_cone = 0.309;  // cosine of the half angle
uniform vec3 fill_at;
uniform vec3 fill_colour : source_color = vec3(1.0);
uniform float fill_power = 0.0;
uniform float fill_range = 8.0;
uniform vec3 shade_colour : source_color = vec3(0.62, 0.55, 0.47);
uniform float shade_power = 0.8;
uniform vec3 day_colour : source_color = vec3(0.80, 0.90, 1.0);  // of the sky, through the windows
uniform float daylight = 0.0;
uniform float lamplight = 1.0;  // less when the room is shut
uniform vec2 real_lamp = vec2(6.0, 4.0);  // up to here, and over this length, the first lamp is a real one, for its shadow

varying vec3 local;
varying vec3 facing;
varying flat float first;

void vertex() {
	local = VERTEX;
	facing = NORMAL;
	float away = distance((MODEL_MATRIX * vec4(lamp_at[0], 1.0)).xyz, CAMERA_POSITION_WORLD);
	first = 1.0 - smoothstep(0.0, 1.0, 1.0 - (away - real_lamp.x) / real_lamp.y);
}

float reach(float away, float range, float decay) {
	float share = away / range;
	share *= share;
	share = max(1.0 - share * share, 0.0);
	return share * share * pow(max(away, 0.0001), -decay);
}

// What the lamps, and the sky through the windows, make of a paint.
vec3 lamplit(vec3 paint) {
	vec3 n = normalize(facing);
	float lamps = 0.0;
	for (int i = 0; i < lamp_count; i++) {
		vec3 way = lamp_at[i] - local;
		float away = length(way);
		way /= away;
		float rim = max((1.0 - max(way.y, lamp_cone)) / (1.0 - lamp_cone), 0.0001);
		lamps += (i == 0 ? first : 1.0) * lamp_power[i] * max(dot(n, way), 0.0) * reach(away, lamp_range[i], 0.8) * (1.0 - sqrt(rim));
	}
	vec3 way = fill_at - local;
	float fill = fill_power * max(dot(n, normalize(way)), 0.0) * reach(length(way), fill_range, 0.5);
	return paint * (lamplight * (lamp_colour * lamps + fill_colour * fill + shade_colour * shade_power) + day_colour * daylight);
}
