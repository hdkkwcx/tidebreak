shader_type spatial;
render_mode cull_back;
// Every weapon part. Finish comes from vertex data (see tools/blender/build_weapons.py):
// COLOR.rgb sRGB colour, UV = metallic and roughness, UV2.x = what it is made of / 16: 1 metal, 2 wood, 3 moulded.

varying vec3 local;
varying flat int kind;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	local = VERTEX;
	kind = int(UV2.x * 16.0 + 0.5);
}

void fragment() {
	vec3 colour = pow(COLOR.rgb, vec3(2.2));
	float metal = UV.x;
	float rough = UV.y;
	vec3 p = local + 3.0;  // keeps the hash away from zero
	float near = clamp(1.3 - length(VERTEX) / 3.0, 0.0, 1.0);  // fine grain only where it can be seen
	float handling = noise(p * vec3(60.0, 40.0, 26.0)) * 0.6 + noise(p * 170.0) * 0.4;
	if (kind == 1) {
		// Fine brushing along the barrel, and dull patches where oil and salt have been.
		float brushed = noise(p * vec3(1500.0, 1500.0, 40.0)) - 0.5;
		rough += (brushed * 0.16) * near + (handling - 0.45) * 0.22;
		colour *= 1.0 + brushed * 0.16 * near + (handling - 0.5) * 0.22;
	} else if (kind == 2) {
		float bend = noise(p * vec3(22.0, 22.0, 5.0)) * 0.022;
		float rings = noise(vec3((p.x + bend) * 90.0, (p.y + bend * 2.0) * 130.0, p.z * 7.0));
		float pores = noise(p * vec3(900.0, 900.0, 60.0));
		colour *= mix(0.55, 1.35, rings) * (1.0 - 0.35 * smoothstep(0.62, 0.8, pores) * near);
		rough += (pores - 0.5) * 0.12 * near + (handling - 0.5) * 0.10;
	} else if (kind == 3) {
		float stipple = noise(p * 1100.0) - 0.5;
		colour *= 1.0 + stipple * 0.35 * near;
		rough += stipple * 0.18 * near;
	}
	ALBEDO = max(colour, vec3(0.0));
	METALLIC = metal;
	ROUGHNESS = clamp(rough, 0.12, 1.0);
	SPECULAR = 0.5;
}
