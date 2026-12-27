shader_type canvas_item;
// Land, contour lines and water depth, worked out from the city's height grid at whatever zoom is shown.

uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D heights_two : filter_linear, repeat_disable;  // the second island's
uniform vec3 square = vec3(-1024.0, -1024.0, 513.0);  // the corner a height grid starts from, and its points per side
uniform vec3 square_two = vec3(0.0);
uniform sampler2D heights_three : filter_linear, repeat_disable;  // and the third's
uniform vec3 square_three = vec3(0.0);
uniform bool has_heights = false;
uniform vec2 centre;  // world x and z in the middle of the view
uniform vec2 extent;  // size of the view in pixels
uniform float turn;
uniform float scale = 1.0;  // pixels per metre
uniform float radius = 0.0;  // above 0 cuts the chart to a circle

const vec3 DEEP = vec3(0.022, 0.070, 0.086);
const vec3 SHALLOW = vec3(0.070, 0.225, 0.240);
const vec3 LAND = vec3(0.128, 0.158, 0.142);
const vec3 HIGH = vec3(0.225, 0.232, 0.196);
const vec3 LINE = vec3(0.72, 0.80, 0.74);

// Smooth between grid points (a cubic spline in four samples), so shores and contours stay round when zoomed in.
float smooth_height(sampler2D from, vec3 grid, vec2 world) {
	vec2 p = (world - grid.xy) / 4.0;
	vec2 cell = floor(p);
	vec2 f = p - cell;
	vec2 g = 1.0 - f;
	vec2 w0 = g * g * g / 6.0;
	vec2 w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0;
	vec2 w3 = f * f * f / 6.0;
	vec2 w2 = 1.0 - w0 - w1 - w3;
	vec2 low = w0 + w1;
	vec2 high = w2 + w3;
	vec2 a = (cell - 0.5 + w1 / low) / grid.z;
	vec2 b = (cell + 1.5 + w3 / high) / grid.z;
	return low.y * (low.x * texture(from, a).r + high.x * texture(from, vec2(b.x, a.y)).r)
		+ high.y * (low.x * texture(from, vec2(a.x, b.y)).r + high.x * texture(from, b).r);
}

// Metres from the edge of a grid's square, negative outside it.
float inside(vec3 grid, vec2 world) {
	vec2 half_side = vec2((grid.z - 1.0) * 2.0);
	vec2 off = half_side - abs(world - grid.xy - half_side);
	return min(off.x, off.y);
}

float height_at(vec2 world) {
	if (inside(square, world) > 0.0) { return smooth_height(heights, square, world); }
	if (square_two.z > 0.0 && inside(square_two, world) > 0.0) { return smooth_height(heights_two, square_two, world); }
	if (square_three.z > 0.0 && inside(square_three, world) > 0.0) { return smooth_height(heights_three, square_three, world); }
	return -34.0;
}

float line_at(float value, float every, float width) {
	float lines = value / every;
	float reach = max(fwidth(lines), 0.00001);
	return 1.0 - smoothstep(width - 0.5, width + 0.5, abs(fract(lines - 0.5) - 0.5) / reach);
}

void fragment() {
	vec2 p = (UV - 0.5) * extent;
	float c = cos(turn);
	float s = sin(turn);
	vec2 world = centre + vec2(p.x * c + p.y * s, -p.x * s + p.y * c) / scale;
	vec3 colour = LAND;
	if (has_heights) {
		float h = height_at(world);
		float shore = clamp(h / max(fwidth(h), 0.00001) + 0.5, 0.0, 1.0);
		// Water darkens in steps, with a line at each step, as on a printed chart.
		float step_depth = -h < 2.0 ? 0.0 : (-h < 5.0 ? 1.0 : (-h < 10.0 ? 2.0 : (-h < 20.0 ? 3.0 : 4.0)));
		vec3 sea = mix(SHALLOW, DEEP, step_depth / 4.0);
		float lifted = clamp(h / 130.0, 0.0, 1.0);
		vec3 land = mix(LAND, HIGH, sqrt(lifted));
		float east = height_at(world + vec2(5.0, 0.0)) - height_at(world - vec2(5.0, 0.0));
		float south = height_at(world + vec2(0.0, 5.0)) - height_at(world - vec2(0.0, 5.0));
		land *= 1.0 + clamp((east + south) * 0.035, -0.28, 0.28);
		float fine = smoothstep(0.25, 0.7, scale);
		land = mix(land, LINE, line_at(h, 10.0, 0.6) * 0.10 * fine + line_at(h, 50.0, 0.9) * 0.16);
		float edge_of_map = inside(square, world);
		if (square_two.z > 0.0) { edge_of_map = max(edge_of_map, inside(square_two, world)); }
		if (square_three.z > 0.0) { edge_of_map = max(edge_of_map, inside(square_three, world)); }
		sea = mix(sea, DEEP, smoothstep(144.0, 9.0, edge_of_map));
		colour = mix(sea, land, shore);
		float edge = 1.0 - smoothstep(0.6, 1.7, abs(h) / max(fwidth(h), 0.00001));
		colour = mix(colour, LINE, edge * 0.75);
		colour = mix(colour, DEEP, step(edge_of_map, 2.0));
	}
	COLOR = vec4(colour, 1.0);
	if (radius > 0.0) {
		COLOR.a = clamp(radius - length(p) + 0.5, 0.0, 1.0);
	}
}
