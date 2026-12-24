shader_type spatial;
// Buildings beyond the detailed area. COLOR.rgb is the finished wall colour, UV counts bays and floors, UV2.x is the
// share of each bay that is window (negative for roofs), UV2.y the use plus 2 where the ground floor is shops.

uniform float night = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	if (UV2.x > 0.0) {
		vec2 cell = floor(UV);
		vec2 p = fract(UV);
		vec2 blur = max(fwidth(UV), vec2(0.001));
		bool shop_floor = UV2.y > 1.5 && cell.y < 0.5;
		float use = UV2.y > 1.5 ? UV2.y - 2.0 : UV2.y;
		float share = shop_floor ? 0.88 : UV2.x;
		vec2 low = vec2(0.5 - share * 0.5, shop_floor ? 0.12 : 0.26);
		vec2 high = vec2(0.5 + share * 0.5, 0.8);
		vec2 mask = smoothstep(low - blur, low + blur, p) * smoothstep(high + blur, high - blur, p);
		// When windows are smaller than a pixel, settle to their average instead of shimmering.
		float far = smoothstep(0.35, 0.9, max(blur.x, blur.y));
		float window = mix(mask.x * mask.y, share * 0.54, far) * step(0.0, UV.y);
		float seed = hash21(cell + COLOR.a * 917.0);
		float later = hash21(cell.yx + COLOR.a * 311.0);
		float lit = step(seed, shop_floor ? 0.85 : (use > 0.2 ? 0.42 : 0.58)) * smoothstep(later * 0.6, later * 0.6 + 0.12, night);
		lit = mix(lit, 0.45 * night, far);
		ALBEDO = mix(COLOR.rgb, vec3(0.03, 0.036, 0.04), window);
		ROUGHNESS = mix(0.85, 0.12, window * (1.0 - far));
		SPECULAR = mix(0.3, 0.7, window);
		EMISSION = mix(vec3(1.0, 0.62, 0.32), vec3(1.0, 0.82, 0.6), later) * window * lit * 0.95;
	}
}
