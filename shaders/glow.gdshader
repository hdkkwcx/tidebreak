shader_type spatial;
render_mode unshaded;
// Lamp glass and signal lights. COLOR is the light, UV.x its strength by day, UV.y by night.
uniform float night = 0.0;

void fragment() {
	ALBEDO = COLOR.rgb * mix(UV.x, UV.y, night);
}
