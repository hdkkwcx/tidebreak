shader_type spatial;
// Window panes with a room behind each bay. UV is metres from the bay's lower left corner.
// COLOR.rgb are per-window random numbers; COLOR.a is the use: 0 home, 0.33 office, 0.66 shop, 1 industry.

uniform float night = 0.0;
uniform float daylight = 1.0;

varying vec3 to_eye;

void vertex() {
	vec3 up = abs(NORMAL.y) > 0.98 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	TANGENT = normalize(cross(up, NORMAL));
	BINORMAL = cross(NORMAL, TANGENT);
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX;
	to_eye = vec3(dot(eye, TANGENT), dot(eye, BINORMAL), dot(eye, NORMAL));
}

float rand(float n) { return fract(sin(n * 91.345) * 47453.5453); }

void fragment() {
	float seed = COLOR.r * 7.13 + COLOR.g * 3.77;
	bool shop = COLOR.a > 0.5 && COLOR.a < 0.8;
	bool office = COLOR.a > 0.2 && COLOR.a < 0.5;
	bool industry = COLOR.a > 0.9;
	vec3 size = vec3(3.0, 3.2, shop ? 5.5 : (office ? 6.0 : 3.6));
	vec3 at = vec3(clamp(UV.x, 0.01, 2.99), clamp(UV.y, 0.01, 3.19), 0.0);
	vec3 ray = normalize(-to_eye);
	ray.z = min(ray.z, -0.001);
	// Nearest wall, floor or back of the room along the ray.
	vec3 far_side = vec3(ray.x > 0.0 ? size.x : 0.0, ray.y > 0.0 ? size.y : 0.0, -size.z);
	vec3 t3 = (far_side - at) / (ray + vec3(equal(ray, vec3(0.0))) * 0.0001);
	float t = min(t3.x, min(t3.y, t3.z));
	vec3 hit = at + ray * t;
	vec3 paint = mix(vec3(0.62, 0.55, 0.45), vec3(0.42, 0.52, 0.54), rand(seed));
	if (office) { paint = vec3(0.6, 0.62, 0.62); }
	if (industry) { paint = vec3(0.3, 0.3, 0.29); }
	vec3 room = paint;
	if (t == t3.y) {
		room = ray.y > 0.0 ? paint * 1.15 : vec3(0.24, 0.17, 0.11);
		if (ray.y > 0.0 && (office || shop)) {
			// Ceiling panels.
			vec2 cell = abs(fract(hit.xz / vec2(1.5, 1.6)) - 0.5);
			room = mix(room, vec3(3.0), step(cell.x, 0.3) * step(cell.y, 0.12) * step(0.3, night));
		}
	} else if (t == t3.z) {
		// Furniture against the back wall: shelves in shops, a sofa line and a picture at home.
		if (shop) {
			float shelf = step(0.12, fract(hit.y * 1.9)) * step(hit.y, 2.3);
			vec2 box = floor(vec2(hit.x * 5.0, hit.y * 1.9));
			room = mix(vec3(0.2, 0.16, 0.12), 0.25 + 0.6 * vec3(rand(box.x + box.y * 7.0 + seed), rand(box.x * 3.0 + box.y + seed), rand(box.x + box.y * 5.0 + seed + 2.0)), shelf * 0.8);
		} else if (office) {
			room = mix(paint * 0.8, vec3(0.16), step(hit.y, 1.1) * step(0.12, fract(hit.x * 0.66 + seed)));
		} else {
			room = mix(room, vec3(0.2, 0.15, 0.13) + 0.2 * rand(seed + 3.0), step(hit.y, 0.85) * step(0.7, hit.x));
			vec2 frame = abs(hit.xy - vec2(1.3 + 0.6 * rand(seed + 1.0), 1.75));
			room = mix(room, vec3(0.15, 0.2, 0.22), step(frame.x, 0.4) * step(frame.y, 0.28));
		}
	}
	float depth_shade = 1.0 - 0.62 * clamp(-hit.z / size.z, 0.0, 1.0);
	// Curtains and blinds hang just inside the glass.
	float cover = 0.0;
	vec3 cloth = mix(vec3(0.75, 0.7, 0.6), vec3(0.45, 0.52, 0.5), rand(seed + 5.0));
	if (!shop && !industry) {
		float kind = rand(seed + 9.0);
		if (office || kind < 0.3) {
			float drop = 0.7 + 2.0 * rand(seed + 4.0);
			cover = step(drop, UV.y) * step(0.25, rand(seed + 6.0));
			cloth *= 0.72 + 0.28 * step(0.25, fract(UV.y * 14.0));
		} else if (kind < 0.8) {
			float open = 0.25 + 0.6 * rand(seed + 2.0);
			cover = step(open, abs(UV.x - 1.5) / 0.62);
			cloth *= 0.7 + 0.3 * sin(UV.x * 48.0 + sin(UV.y * 2.0));
		}
	}
	float awake = shop ? step(COLOR.b, 0.85) : (office ? step(COLOR.b, 0.42) : (industry ? step(COLOR.b, 0.35) : step(COLOR.b, 0.58)));
	// Windows switch on one after another as evening falls.
	float on = awake * smoothstep(COLOR.g * 0.6, COLOR.g * 0.6 + 0.12, night);
	vec3 lamp = office || shop ? vec3(1.0, 0.8, 0.56) : mix(vec3(1.0, 0.42, 0.12), vec3(1.0, 0.68, 0.36), COLOR.r);
	vec3 inside = room * depth_shade * mix(vec3(0.13, 0.14, 0.15) * daylight * (1.0 - night), lamp * 1.15, on);
	vec3 screen = cloth * mix(vec3(0.17) * daylight * (1.0 - night), lamp * 0.62, on);
	vec3 seen = mix(inside, screen, cover);
	float facing = clamp(normalize(to_eye).z, 0.0, 1.0);
	EMISSION = seen * mix(0.35, 0.9, facing);
	ALBEDO = vec3(0.012, 0.016, 0.017);
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.75;
	// Old glass is never quite flat.
	NORMAL_MAP = vec3(0.5 + 0.012 * sin(UV.x * 2.7 + seed * 40.0), 0.5 + 0.012 * sin(UV.y * 2.1 + seed * 23.0), 1.0);
}
