shader_type spatial;
render_mode unshaded;
// The same room from across the street, by night or with the sun behind the house: nobody can tell that sun and moon are missing.
#include "res://shaders/room_lamps.gdshaderinc"

void fragment() {
	ALBEDO = lamplit(painted(COLOR, local, normalize(cross(dFdx(local), dFdy(local)))).rgb);
}
