shader_type spatial;
render_mode cull_disabled;
// A railing drawn on a strip of 1.1 m: UV is metres along and up. Between its bars one sees through.
uniform float night = 0.0;

void fragment() {
	vec2 pixel = max(fwidth(UV), vec2(0.0005));
	float post = abs(fract(UV.x / 1.6) - 0.5) * 1.6;
	float solid = smoothstep(0.028 + pixel.x, 0.028 - pixel.x, post) * min(1.0, 0.056 / pixel.x);
	for (int i = 1; i <= 4; i++) {
		float wide = i == 4 ? 0.032 : 0.013;
		solid = max(solid, smoothstep(wide + pixel.y, wide - pixel.y, abs(UV.y - float(i) * 0.27)) * min(1.0, wide * 2.0 / pixel.y));
	}
	if (solid < 0.22) { discard; }
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.5;
	EMISSION = COLOR.rgb * 0.10 * night;
}
