shader_type spatial;
// Furniture under the lamps of the engine.
#include "res://shaders/painted.gdshaderinc"

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec4 paint = painted(COLOR, local, normalize(cross(dFdx(local), dFdy(local))));
	ALBEDO = paint.rgb;
	ROUGHNESS = paint.a;
	SPECULAR = 0.4;
}
