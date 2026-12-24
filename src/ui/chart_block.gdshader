shader_type canvas_item;
// Building outlines from the lot plan.

uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 middle;
uniform float radius = 0.0;
varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	COLOR = tint;
	if (radius > 0.0) {
		COLOR.a *= clamp(radius - distance(place, middle) + 0.5, 0.0, 1.0);
	}
}
