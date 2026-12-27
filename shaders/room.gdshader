shader_type spatial;
// A room from near by: its own lamps, and the sun and moon of the engine.
#include "res://shaders/room_lamps.gdshaderinc"

void fragment() {
	vec4 paint = painted(COLOR, local, normalize(cross(dFdx(local), dFdy(local))));
	ALBEDO = paint.rgb;
	ROUGHNESS = paint.a;
	SPECULAR = 0.4;
	EMISSION = lamplit(paint.rgb);
	AO = 0.0;  // the sky stays outside, the sun does not
}
