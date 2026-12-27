shader_type sky;
render_mode use_half_res_pass;
// The whole sky. Clouds are marched through a layer of noise in the half-resolution pass and laid over the rest.
// DayCycle sets every colour. Below the horizon the reflection map holds light bounced off streets and sea, which is
// what fills shaded walls; the visible sky keeps the fog colour there instead.

uniform vec3 sun_direction = vec3(0.0, 1.0, 0.0);
uniform vec3 moon_direction = vec3(0.0, 1.0, 0.0);
uniform vec3 zenith = vec3(0.1, 0.27, 0.6);
uniform vec3 horizon = vec3(0.6, 0.7, 0.8);
uniform vec3 bounce = vec3(0.3, 0.26, 0.22);
uniform vec3 sun_colour = vec3(1.0);  // the disc and its glow; black once the sun has set
uniform vec3 cloud_light = vec3(1.0);
uniform vec3 cloud_shade = vec3(0.4);
uniform float cover = 0.3;  // share of the sky under cloud, roughly
uniform float haze = 0.0;  // 0 clear air, 1 thick mist
uniform int steps = 24;  // samples through the cloud layer; Settings lowers it on weaker machines
uniform float starlight = 0.0;
uniform float moonlight = 0.0;
uniform float star_turn = 0.0;  // radians the star field has turned
uniform vec2 drift = vec2(0.0);  // metres the clouds have moved
uniform float flash = 0.0;  // lightning
uniform vec3 flash_direction = vec3(0.0, 0.3, -1.0);
uniform sampler2D cover_map : filter_linear_mipmap, repeat_enable;
uniform sampler3D detail_map : filter_linear, repeat_enable;

const float BASE = 900.0;
const float DEEP = 620.0;
const float PLANET = 900000.0;  // smaller than life, so clouds sink towards the horizon

float hash31(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float to_shell(float up, float height) {
	float b = PLANET * up;
	return -b + sqrt(b * b + 2.0 * PLANET * height);
}

// p.y is the share of the way up through the layer.
float density(vec2 at, float h, bool fine) {
	float broad = textureLod(cover_map, at / 15000.0, 0.0).r;
	float lumps = textureLod(cover_map, at / 5600.0 + 0.31, 0.0).r;
	float mass = broad * 0.55 + lumps * 0.45;
	float d = mass - mix(0.61, 0.2, cover);
	// Flat bases, and only the thickest parts reach the top.
	d -= h * h * mix(0.17, 0.05, cover);
	if (fine && d > 0.0) {
		vec3 q = vec3(at.x, h * DEEP, at.y);
		float rough = textureLod(detail_map, q / 2300.0, 0.0).r * 0.55 + textureLod(detail_map, q / 790.0, 0.0).r * 0.3
				+ textureLod(detail_map, q / 260.0, 0.0).r * 0.15;
		d -= rough * mix(0.24, 0.12, cover);
	}
	return clamp(d * 9.0, 0.0, 1.0) * smoothstep(0.0, 0.08, h);
}

vec4 clouds(vec3 eye, float jitter, int count) {
	if (eye.y < 0.012) { return vec4(0.0); }
	float near = to_shell(eye.y, BASE);
	float far = to_shell(eye.y, BASE + DEEP);
	float stride = (far - near) / float(count);
	// Steps longer than the layer is deep would skip clouds, so thin them near the horizon instead.
	float optical = min(stride, 260.0) * 0.012;
	float clear = 1.0;
	vec3 colour = vec3(0.0);
	vec3 to_light = sun_direction.y > -0.05 ? sun_direction : moon_direction;
	vec2 lean = to_light.xz / max(to_light.y, 0.35);
	float toward = max(dot(eye, to_light), 0.0);
	float edge_glow = 0.5 + 1.6 * pow(toward, 14.0);
	vec3 rim = sun_colour * pow(max(dot(eye, sun_direction), 0.0), 9.0) * (1.0 - haze) * 0.42;
	for (int i = 0; i < count; i++) {
		float h = (float(i) + jitter) / float(count);
		vec2 at = eye.xz * (near + (far - near) * h) + drift;
		float d = density(at, h, true);
		if (d <= 0.003) { continue; }
		// How much cloud stands between here and the sun.
		float above = density(at + lean * 0.14 * DEEP, min(h + 0.14, 1.0), true) + 1.7 * density(at + lean * 0.4 * DEEP, min(h + 0.4, 1.0), false);
		float lit = exp(-above * 1.9) + 0.22 * exp(-above * 0.5);
		vec3 tone = cloud_shade * mix(0.62, 1.15, h) * mix(1.25, 0.7, smoothstep(0.35, 0.65, textureLod(cover_map, at / 7000.0, 0.0).r) * cover) + cloud_light * lit * mix(edge_glow, 1.0, d * 0.6);
		tone += vec3(0.75, 0.82, 1.0) * flash * (0.1 + 0.8 * pow(max(dot(eye, flash_direction), 0.0), 6.0));
		tone += rim * lit * (1.0 - d);
		float part = 1.0 - exp(-d * optical * mix(1.0, 1.6, cover));
		colour += tone * part * clear;
		clear *= 1.0 - part;
		if (clear < 0.02) { break; }
	}
	// Distance turns cloud into haze.
	float fade = exp(-near / mix(15000.0, 9000.0, haze)) * smoothstep(0.012, 0.06, eye.y);
	return vec4(colour, 1.0 - clear) * fade * (1.0 - 0.8 * haze);
}

vec3 stars(vec3 eye) {
	float c = cos(star_turn);
	float s = sin(star_turn);
	// Turn about a pole tilted toward the north.
	vec3 pole = vec3(0.0, 0.6, -0.8);
	vec3 d = eye * c + cross(pole, eye) * s + pole * dot(pole, eye) * (1.0 - c);
	vec3 total = vec3(0.0);
	float latitude = dot(d, normalize(vec3(0.7, 0.3, 0.55))) * 3.2;
	float band = exp(-latitude * latitude);
	for (int i = 0; i < 2; i++) {
		float grid = i == 0 ? 70.0 : 150.0;
		vec3 p = d * grid;
		vec3 cell = floor(p);
		float pick = hash31(cell + float(i) * 57.0);
		float wanted = i == 0 ? 0.026 : 0.05 + 0.1 * band;
		if (pick < wanted) {
			vec3 at = cell + 0.5 + 0.35 * (vec3(hash31(cell + 11.0), hash31(cell + 23.0), hash31(cell + 37.0)) * 2.0 - 1.0);
			float away = length(cross(normalize(at), d)) * grid;
			float power = pow(hash31(cell + 71.0), 5.0) * (i == 0 ? 3.2 : 0.7) + 0.16;
			vec3 tint = mix(vec3(1.0, 0.78, 0.58), vec3(0.66, 0.8, 1.0), hash31(cell + 91.0));
			total += tint * power * smoothstep(0.2, 0.0, away);
		}
	}
	float dust = textureLod(cover_map, d.xy * 0.9 + d.z * 0.37, 0.0).r;
	return total + vec3(0.02, 0.022, 0.033) * band * smoothstep(0.3, 0.75, dust);
}

vec3 moon(vec3 eye) {
	const float SIZE = 0.017;
	vec3 side = normalize(cross(moon_direction, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, moon_direction);
	vec2 p = vec2(dot(eye, side), dot(eye, up)) / SIZE;
	float facing = dot(eye, moon_direction);
	vec3 glow = vec3(0.35, 0.45, 0.7) * (0.10 * pow(max(facing, 0.0), 900.0) + 0.03 * pow(max(facing, 0.0), 60.0));
	float r = length(p);
	if (facing < 0.0 || r > 1.05) { return glow; }
	vec3 n = vec3(p, sqrt(max(1.0 - r * r, 0.0)));
	float seas = textureLod(cover_map, p * 0.16 + 0.2, 0.0).r;
	float day = smoothstep(-0.1, 0.35, dot(n, normalize(vec3(0.55, 0.25, 0.6))));
	return glow + vec3(0.95, 0.96, 1.0) * mix(0.5, 1.15, smoothstep(0.38, 0.6, seas)) * (0.02 + day) * smoothstep(1.05, 0.95, r) * 1.6;
}

vec3 air(vec3 eye) {
	float up = max(eye.y, 0.0);
	float thin = pow(1.0 - up, mix(5.5, 1.6, haze));
	vec3 colour = mix(zenith, horizon, clamp(thin, 0.0, 1.0));
	float twilight = 1.0 - smoothstep(0.02, 0.31, abs(sun_direction.y - 0.025));
	float belt = smoothstep(0.0, 0.13, up) * (1.0 - smoothstep(0.13, 0.46, up));
	float opposite = max(-dot(eye, sun_direction), 0.0);
	vec3 rose = horizon * vec3(1.16, 0.72, 1.12) + zenith * vec3(0.25, 0.18, 0.52);
	colour = mix(colour, rose, twilight * belt * opposite * (1.0 - cover) * 0.78);
	return mix(colour, horizon, haze * 0.9);
}

void sky() {
	vec3 eye = EYEDIR;
	if (AT_HALF_RES_PASS) {
		float jitter = AT_CUBEMAP_PASS ? 0.5 : fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))) + floor(TIME * 60.0) * 0.618034);
		vec4 c = clouds(eye, jitter, AT_CUBEMAP_PASS ? 8 : steps);
		COLOR = c.rgb;
		ALPHA = c.a;
	} else {
		vec3 colour = air(eye);
		float toward = max(dot(eye, sun_direction), 0.0);
		float low = 1.0 - smoothstep(0.0, 0.5, sun_direction.y);
		// Broad warm scatter hugging the horizon at dawn and dusk, and a tight glow around the disc.
		float near_horizon = exp(-max(eye.y, 0.0) * mix(2.5, 5.0, low));
		colour += sun_colour * (0.2 * pow(toward, 4.0) * near_horizon * low + 0.05 * pow(toward, 24.0) + 0.16 * pow(toward, 260.0)) * (1.0 - 0.6 * haze);
		vec4 c = HALF_RES_COLOR;
		if (!AT_CUBEMAP_PASS) {
			float above = smoothstep(0.0, 0.12, eye.y);
			if (starlight > 0.001) { colour += stars(eye) * starlight * above; }
			if (moonlight > 0.001) { colour += moon(eye) * moonlight * smoothstep(-0.02, 0.05, eye.y); }
			colour += sun_colour * 9.0 * smoothstep(0.99992, 0.99996, toward) * (1.0 - haze);
		}
		colour = colour * (1.0 - c.a) + c.rgb;
		colour += vec3(0.6, 0.7, 1.0) * flash * 0.05;
		if (AT_CUBEMAP_PASS) {
			// Light has bounced about a street before it reaches the shade, which takes the edge off the blue.
			colour = mix(colour, vec3(dot(colour, vec3(0.3, 0.55, 0.15))), 0.4);
			colour = mix(colour, bounce, smoothstep(0.1, -0.12, eye.y));
		}
		COLOR = colour;
	}
}
