shader_type spatial;
render_mode unshaded;
// Lamp glass and signal lights. COLOR is the light, UV.x its strength by day, UV.y by night. Below 0 by day: it blinks, as over a tall roof.
uniform float night = 0.0;

void fragment() {
	ALBEDO = COLOR.rgb * mix(abs(UV.x), UV.y, night) * (UV.x < 0.0 ? 0.12 + 0.88 * smoothstep(0.35, 0.5, abs(fract(TIME * 0.4) - 0.5)) : 1.0);
}
