// Everything a big ship is made of, drawn in her own metres, so that nothing slides over her while she moves.
// COLOR.rgb tints, COLOR.a picks the kind (ShipMesh.Kind), UV is metres along and up, UV2.x how strongly lamps light it at night, UV2.y a number for more.
global uniform float wetness;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float night = 0.0;
uniform float gone = 0.0;  // 1 when she has melted into the haze

varying flat int kind;

void vertex() {
	kind = int(COLOR.a * 255.0) / 8;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 31.7);
}

// 1 between a and b, with edges as wide as a pixel.
float between(float x, float a, float b, float wide) {
	return smoothstep(a - wide, a + wide, x) * smoothstep(b + wide, b - wide, x);
}

// A thin line every `step` metres, which fades to its share of the surface before it can flicker.
float line(float x, float step_, float wide, float pixel) {
	float off = abs(fract(x / step_ + 0.5) - 0.5) * step_;
	float w = max(wide, pixel);
	return smoothstep(w, 0.0, off - wide * 0.5) * min(1.0, wide / pixel) * smoothstep(step_ * 0.6, step_ * 0.2, pixel);
}

vec3 warm(float n) {
	return mix(vec3(1.0, 0.50, 0.18), vec3(1.0, 0.70, 0.40), n);
}

void fragment() {
#ifdef FADING
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) < gone) { discard; }
#endif
	vec2 uv = UV;
	vec2 pixel = max(fwidth(uv), vec2(0.0005));
	float fine = max(pixel.x, pixel.y);
	vec3 colour = COLOR.rgb;
	float rough = 0.55;
	float metal = 0.0;
	float shine = 0.4;
	vec3 lit = vec3(0.0);
	float flood = UV2.x;
	vec2 bump = vec2(0.0);
	float broad = texture(noise_map, uv * vec2(0.031, 0.047)).r;
	float small = texture(noise_map, uv * 0.37).r;
	if (kind == 0) {  // painted steel
		colour *= mix(0.93, 1.05, broad) * mix(0.97, 1.03, small);
		rough = 0.66;
		shine = 0.3;
	} else if (kind == 1) {  // shell plating
		float seams = max(line(uv.y + 0.7, 2.45, 0.035, pixel.y), line(uv.x + 3.0 * floor((uv.y + 0.7) / 2.45 + 0.5), 9.6, 0.035, pixel.x));
		colour *= 1.0 - 0.20 * seams;
		colour *= mix(0.90, 1.07, broad) * mix(0.96, 1.04, small);
		// Plates dent a little between the frames behind them.
		bump.x = 0.022 * sin(uv.x * 7.85) * smoothstep(0.35, 0.05, pixel.x) * (0.4 + broad);
		float wear = UV2.y;
		float streak = texture(noise_map, vec2(uv.x * 0.41, uv.y * 0.020)).r;
		float rust = smoothstep(0.60, 0.80, streak) * smoothstep(0.30, 0.62, broad + 0.1) + seams * smoothstep(0.5, 0.75, small) * 0.5;
		colour = mix(colour, vec3(0.075, 0.030, 0.014) * mix(0.6, 1.5, small), clamp(rust * wear * 0.8, 0.0, 0.7));
		// Wet and weedy at the waterline.
		colour *= mix(0.55, 1.0, smoothstep(0.25, 0.75, uv.y + small * 0.5));
		colour = mix(vec3(0.02, 0.035, 0.018), colour, smoothstep(-0.5, 0.25, uv.y + small * 0.6 - 0.3));
		rough = mix(0.36, 0.7, clamp(rust * wear + broad * 0.3, 0.0, 1.0));
		rough *= mix(0.4, 1.0, smoothstep(0.3, 0.8, uv.y));
	} else if (kind == 2) {  // steel deck
		float scuff = smoothstep(0.45, 0.75, texture(noise_map, uv * vec2(0.11, 0.05)).r);
		colour *= mix(0.82, 1.14, broad) * mix(0.92, 1.08, small);
		colour = mix(colour, colour * 0.62 + vec3(0.03, 0.012, 0.004), scuff * 0.55);
		colour *= 1.0 - 0.25 * max(line(uv.x, 3.0, 0.05, pixel.x), line(uv.y, 8.0, 0.05, pixel.y));
		rough = 0.85;
	} else if (kind == 3 || kind == 4) {  // a container: long side, doors
		float own = hash(floor(UV2.yy * 997.0));
		float fade = smoothstep(0.16, 0.05, pixel.x);
		if (kind == 3) {
			float wave = fract(uv.x / 0.278);
			bump.x = (between(wave, 0.10, 0.24, 0.03) - between(wave, 0.60, 0.74, 0.03)) * 0.75 * fade;
			colour *= mix(1.0, mix(0.80, 1.06, between(wave, 0.24, 0.60, 0.05)), fade);
			// Some owners paint a mark on them.
			vec2 mark = vec2(mod(uv.x, 12.2) - 4.0, mod(uv.y, 2.6) - 0.75);
			if (own > 0.42) {
				float cells = step(0.28, hash(vec2(floor(mark.x / 0.52), floor(own * 91.0))));
				float letters = between(mark.y, 0.0, 0.85, pixel.y) * between(mark.x, 0.0, 4.2, pixel.x) * between(fract(mark.x / 0.52), 0.10, 0.84, min(pixel.x / 0.52, 0.5)) * cells;
				colour = mix(colour, own > 0.74 ? vec3(0.72) : vec3(0.05, 0.06, 0.07), letters * 0.85);
			}
		} else {
			float bars = max(line(uv.x + 0.61, 0.61, 0.045, pixel.x), line(uv.y, 1.3, 0.03, pixel.y));
			colour *= mix(1.0, 0.62, bars);
			colour = mix(colour, vec3(0.30), line(uv.x + 0.30, 0.61, 0.03, pixel.x) * 0.6);
		}
		float edge = 1.0 - between(mod(uv.y, 2.6), 0.09, 2.50, pixel.y);
		colour *= 1.0 - 0.35 * edge * smoothstep(1.2, 0.3, pixel.y);
		float streak = texture(noise_map, vec2(uv.x * 0.9 + own * 7.0, uv.y * 0.05)).r;
		colour = mix(colour, vec3(0.11, 0.045, 0.02), smoothstep(0.58, 0.8, streak) * 0.55);
		colour *= mix(0.82, 1.08, broad) * mix(0.85, 1.1, own);
		rough = 0.62;
	} else if (kind == 5) {  // portholes in a painted shell
		colour *= mix(0.94, 1.05, broad);
		vec2 cell = vec2(floor(uv.x / 2.4), floor(uv.y / 2.6));
		vec2 at = vec2((fract(uv.x / 2.4) - 0.5) * 2.4, (fract(uv.y / 2.6) - 0.5) * 2.6);
		float off = length(at);
		float soft = max(fine, 0.01);
		float here = step(abs(uv.x + 2.0), UV2.y);  // none in her very ends
		float pane = smoothstep(0.34 + soft, 0.34 - soft, off) * here;
		float rim = smoothstep(0.43 + soft, 0.43 - soft, off) * here - pane;
		float seed = hash(cell + 3.7);
		colour = mix(colour, vec3(0.42, 0.40, 0.34), rim * 0.7);
		colour = mix(colour, vec3(0.012, 0.018, 0.022), pane);
		rough = mix(0.36, 0.06, pane);
		lit = warm(fract(seed * 7.0)) * pane * step(0.34, seed) * (1.2 + 2.0 * fract(seed * 13.0));
	} else if (kind == 6) {  // cabin windows, one to each 2.4 m
		colour *= mix(0.93, 1.04, broad);
		vec2 cell = vec2(floor(uv.x / 2.4), floor(uv.y / 2.9));
		vec2 at = vec2(fract(uv.x / 2.4) * 2.4, fract(uv.y / 2.9) * 2.9);
		float pane = between(at.x, 0.68, 1.72, pixel.x) * between(at.y, 1.02, 2.02, pixel.y);
		float frame = between(at.x, 0.60, 1.80, pixel.x) * between(at.y, 0.94, 2.10, pixel.y) - pane;
		float seed = hash(cell + 11.3);
		colour *= 1.0 - 0.35 * frame;
		colour = mix(colour, vec3(0.014, 0.020, 0.024), pane);
		rough = mix(0.48, 0.07, pane);
		lit = warm(fract(seed * 7.0)) * pane * step(0.45, seed) * (0.8 + 1.8 * fract(seed * 13.0)) * (at.y < 1.5 || fract(seed * 31.0) > 0.5 ? 1.0 : 0.35);
	} else if (kind == 7) {  // behind a balcony: a glass door and a window from wall to wall, a cabin to each 3.2 m
		vec2 cell = vec2(floor(uv.x / 3.2), floor(uv.y / 2.9));
		vec2 at = vec2(fract(uv.x / 3.2) * 3.2, fract(uv.y / 2.9) * 2.9);
		float pane = between(at.x, 0.32, 2.88, pixel.x) * between(at.y, 0.10, 2.30, pixel.y);
		pane *= 1.0 - 0.9 * between(at.x, 1.52, 1.60, pixel.x);
		float seed = hash(cell + 23.1);
		float drawn = fract(seed * 17.0);  // how far the curtain is drawn
		float cloth = drawn > 0.55 ? 1.0 : smoothstep(drawn * 2.4 + 0.3, drawn * 2.4 + 0.25, at.x);
		vec3 behind = mix(vec3(0.020, 0.024, 0.026), vec3(0.30, 0.28, 0.24), cloth * 0.7);
		colour = mix(colour * 0.85, behind, pane);
		rough = mix(0.5, 0.10, pane);
		lit = warm(fract(seed * 7.0)) * pane * step(0.30, seed) * (0.9 + 1.7 * fract(seed * 13.0)) * mix(1.0, 0.45, cloth) * mix(0.6, 1.1, at.y / 2.3);
	} else if (kind == 8) {  // one long window with posts, as of a lounge or a bridge. UV2.y: how bright it is inside
		float posts = max(line(uv.x, 1.6, 0.10, pixel.x), line(uv.y, 2.9, 0.16, pixel.y));
		float seed = hash(vec2(floor(uv.x / 1.6), floor(uv.y / 2.9)));
		colour = mix(colour, vec3(0.5), posts);
		rough = mix(0.05, 0.5, posts);
		shine = 0.6;
		// What one makes out behind it: a bright ceiling with its lamps, a darker wall, tables and chairs along the glass.
		float high = fract(uv.y / 2.9);
		float clear = smoothstep(0.25, 0.08, pixel.x);
		float lamps = between(abs(fract(uv.x / 3.2) - 0.5), -0.1, 0.07, pixel.x * 0.3) * between(high, 0.66, 0.72, pixel.y * 0.4);
		float chairs = smoothstep(0.02, -0.02, high - 0.13 - 0.10 * smoothstep(0.30, 0.16, abs(fract(uv.x / 0.9 + seed * 0.3) - 0.5)));
		float curtain = between(abs(fract(uv.x / 1.6) - 0.5), 0.33, 0.5, 0.02);
		float inside = mix(0.55, mix(0.42, 1.0, smoothstep(0.55, 0.95, high)) * mix(1.0, 0.25, chairs) * mix(1.0, 0.55, curtain) + lamps * 2.5, clear);
		lit = warm(0.35 + 0.45 * seed) * (1.0 - posts) * UV2.y * (0.8 + 0.4 * seed) * inside * 2.0;
		colour = mix(colour, vec3(0.05, 0.042, 0.032) * inside, 0.6 * (1.0 - posts) * step(0.2, UV2.y));
	} else if (kind == 9) {  // laid planks
		float planks = line(uv.x, 0.14, 0.012, pixel.x);
		vec2 plank = vec2(floor(uv.x / 0.14 + 0.5), floor((uv.y + 2.7 * hash(vec2(floor(uv.x / 0.14 + 0.5), 1.0)) * 3.0) / 5.5));
		colour *= mix(0.86, 1.12, mix(0.5, hash(plank), smoothstep(0.10, 0.03, pixel.x))) * mix(0.86, 1.08, broad);
		colour *= mix(0.94, 1.05, texture(noise_map, uv * vec2(3.1, 0.23)).r);
		colour = mix(colour, vec3(0.03), planks * 0.8);
		rough = 0.78;
	} else if (kind == 10) {  // glass before a balcony, with a rail on top
		float top = fract(uv.y / 1.1);
		float rail = step(0.92, top);
		float posts = line(uv.x, 1.6, 0.05, pixel.x);
		colour = mix(mix(colour * 0.75, colour * 1.15, top), vec3(0.62), max(rail, posts));
		rough = mix(0.10, 0.4, rail);
		shine = 0.55;
		lit = warm(0.5) * 0.10 * (1.0 - rail);
	} else if (kind == 11) {  // grain, heaped up
		colour *= mix(0.72, 1.15, small) * mix(0.85, 1.1, texture(noise_map, uv * 1.7).r);
		rough = 0.95;
	} else if (kind == 12) {  // rubber, rope, soot
		colour *= mix(0.85, 1.1, small);
		rough = 0.9;
	} else if (kind == 13) {  // a lamp. UV2: its strength by day and by night
		lit = COLOR.rgb * mix(UV2.x, UV2.y, night);
		colour = COLOR.rgb * 0.4;
		flood = 0.0;
	} else if (kind == 14) {  // water of a pool, lit from below
		float ripple = texture(noise_map, uv * 0.21 + vec2(TIME * 0.018, TIME * 0.011)).r - texture(noise_map, uv * 0.27 - vec2(TIME * 0.013, TIME * 0.019)).r;
		bump = vec2(ripple) * 0.35;
		colour *= 0.8 + 0.7 * ripple;
		rough = 0.05;
		lit = COLOR.rgb * 1.3 * (1.0 + ripple);
	} else if (kind == 15) {  // bare or galvanised metal
		colour *= mix(0.85, 1.1, small);
		metal = 0.7;
		rough = 0.42;
	} else if (kind == 16) {  // the tiles and lines of a sports court, of canvas
		colour *= 1.0 - 0.5 * line(uv.x, 1.2, 0.04, pixel.x);
		rough = 0.9;
	}
	if (bump != vec2(0.0)) {
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec2 ux = dFdx(UV);
		vec2 uy = dFdy(UV);
		vec3 along = dx * uy.y - dy * ux.y;
		vec3 up = dy * ux.x - dx * uy.x;
		float turned = ux.x * uy.y - uy.x * ux.y < 0.0 ? -1.0 : 1.0;
		NORMAL = normalize(NORMAL - turned * (normalize(along + 1e-9) * bump.x + normalize(up + 1e-9) * bump.y));
	}
	float soaked = wetness * smoothstep(0.3, 0.8, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	ALBEDO = colour * (1.0 - 0.38 * soaked);
	ROUGHNESS = clamp(rough * (1.0 - 0.6 * soaked), 0.04, 1.0);
	METALLIC = metal;
	SPECULAR = shine;
	EMISSION = kind == 13 ? lit : lit * night + colour * flood * vec3(1.0, 0.90, 0.74) * night;
}
