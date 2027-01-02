shader_type spatial;
// Buildings beyond the detailed area. COLOR.rgb is the finished wall colour, UV counts bays and floors, UV2.x is the
// share of each bay that is window (negative for roofs), UV2.y the use plus 2 where the ground floor is shops.
// UV2.x of -2 is a lamp as bright as UV2.y by night, -3 one that blinks, -4 a great pane with such a light behind it (lantern.gdshader from afar).

uniform float night = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float bar(float at, float half_width, float blur) {
	return smoothstep(half_width + blur, half_width - blur, at) * min(1.0, half_width * 2.0 / blur);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	if (UV2.x < -3.5) {
		ALBEDO = vec3(0.20, 0.35, 0.33) * mix(1.0, 0.25, night);
		METALLIC = 0.55;
		ROUGHNESS = 0.12;
		SPECULAR = 0.7;
		EMISSION = COLOR.rgb * UV2.y * night;
	} else if (UV2.x < -1.5) {
		EMISSION = COLOR.rgb * UV2.y * mix(0.15, 1.0, night) * (UV2.x < -2.5 ? 0.12 + 0.88 * smoothstep(0.35, 0.5, abs(fract(TIME * 0.4) - 0.5)) : 1.0);
	}
	if (UV2.x > 0.0) {
		vec2 cell = floor(UV);
		vec2 p = fract(UV);
		vec2 blur = max(fwidth(UV), vec2(0.001));
		bool above = UV.y > 0.0;
		bool shop_floor = UV2.y > 1.5 && cell.y < 0.5;
		float use = UV2.y > 1.5 ? UV2.y - 2.0 : UV2.y;
		// Sheer glass, stone fins or separate windows, told apart by how much of the bay is glazed.
		bool sheer = !shop_floor && UV2.x > 0.9;
		bool fins = !shop_floor && UV2.x > 0.83 && UV2.x < 0.9;
		bool ribbon = !shop_floor && UV2.x > 0.79 && UV2.x < 0.81;
		float share = shop_floor ? 0.88 : UV2.x;
		vec2 low = vec2(0.5 - share * 0.5, shop_floor ? 0.12 : 0.26);
		vec2 high = vec2(0.5 + share * 0.5, 0.8);
		if (sheer) { low = vec2(-1.0, 0.18); high = vec2(2.0); }
		if (fins) { low = vec2(-1.0, 0.22); high = vec2(2.0); }
		if (ribbon) { low = vec2(-1.0, 0.31); high = vec2(2.0, 0.86); }
		vec2 mask = smoothstep(low - blur, low + blur, p) * smoothstep(high + blur, high - blur, p);
		float window = mask.x * mask.y;
		float from_edge = min(p.x, 1.0 - p.x);
		if (fins) { window *= 1.0 - max(bar(from_edge, 0.075, blur.x), bar(abs(p.x - 0.5), 0.05, blur.x)); }
		// When windows are smaller than a pixel, settle to their average, but let whole groups of rooms differ.
		float far = smoothstep(0.35, 0.9, max(blur.x, blur.y));
		vec2 group = floor(UV / vec2(2.0, 3.0)) + 31.0;
		float patches = hash21(group + COLOR.a * 53.0);
		float average = (sheer ? 0.82 : (fins ? 0.62 : share * 0.54)) * mix(0.84, 1.12, patches);
		// Tall buildings carry a plant floor here and there, louvred and dark.
		float storey = mod(cell.y + floor(COLOR.a * 97.0), 11.0);
		float louvre = (use > 0.2 && cell.y > 5.5 && storey < 0.5) ? 1.0 : 0.0;
		window = mix(window, average, far) * float(above) * (1.0 - louvre * 0.85);
		float seed = hash21(cell + COLOR.a * 917.0);
		float later = hash21(cell.yx + COLOR.a * 311.0);
		float other = hash21(cell * 1.7 + COLOR.a * 71.0);
		float lit = step(seed, shop_floor ? 0.85 : (use > 0.2 ? 0.42 : 0.58)) * smoothstep(later * 0.6, later * 0.6 + 0.12, night);
		lit = mix(lit, 0.45 * night * (0.5 + patches), far);
		// Wall: courses at each floor, a joint at each bay, panels that weathered apart, damp below.
		float close = 1.0 - far;
		float wall_tone = mix(1.0, 0.9 + 0.2 * hash21(cell + 7.0), 0.6 * close) * mix(0.93, 1.07, patches);
		wall_tone *= 1.0 - 0.3 * bar(min(p.y, 1.0 - p.y), 0.03, blur.y) - 0.12 * bar(from_edge, 0.02, blur.x);
		wall_tone *= mix(0.82, 1.0, smoothstep(-0.5, 3.0, UV.y));
		if (sheer || fins) { wall_tone *= 0.72; }
		// Glass: dark rooms, some with pale blinds part way down, and panes that lean a little so they catch the sky apart.
		vec3 pane = mix(vec3(0.02, 0.028, 0.034), vec3(0.055, 0.07, 0.075), other);
		float blind = step(0.62, other) * step(1.0 - (0.2 + 0.5 * later), p.y);
		pane = mix(pane, vec3(0.34, 0.33, 0.3), mix(blind, 0.16, far) * (sheer ? 0.45 : 0.8));
		if (!fins) { pane *= 1.0 - 0.75 * bar(abs(fract(p.x * (sheer ? 3.0 : 2.0) + (sheer ? 0.0 : 0.5)) - 0.5), sheer ? 0.06 : 0.04, blur.x * 3.0) * close; }
		// Coated panes give the sky back in their own colour. See glass.gdshader.
		float coat = step(0.2, use) * step(0.035, abs(use - 0.33)) * step(use, 0.5);
		vec3 tint = use < 0.245 ? vec3(0.20, 0.42, 0.39) : (use < 0.3 ? vec3(0.22, 0.34, 0.48) : (use < 0.43 ? vec3(0.50, 0.34, 0.20) : vec3(0.52, 0.55, 0.56)));
		pane = mix(pane, tint * mix(0.75, 1.1, other), coat * 0.9);
		vec3 wall = COLOR.rgb * wall_tone * mix(1.0, 0.4, louvre * step(0.5, fract(p.y * 7.0)) * close + louvre * 0.5 * far);
		ALBEDO = mix(wall, pane, window);
		vec2 lean = (vec2(seed, later) - 0.5) * (sheer ? 0.1 : 0.05) * window * mix(1.0, 0.3, far);
		NORMAL = normalize(NORMAL + vec3(lean, 0.0));
		ROUGHNESS = mix(0.85, 0.14, window * (1.0 - far * 0.7));
		SPECULAR = mix(0.3, sheer ? 0.85 : 0.6, window);
		METALLIC = window * coat * 0.8;
		EMISSION = mix(vec3(1.0, 0.45, 0.14), vec3(1.0, 0.76, 0.48), later) * window * lit * 0.7;
	}
}
