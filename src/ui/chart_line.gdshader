shader_type canvas_item;
// Roads and courses as ribbons with a true width in metres, a least width on screen, and soft edges at any zoom.
// COLOR.rg is the sideways direction, COLOR.b half the width in 16 metre units. UV.y runs -1 to 1 across the ribbon.
// Round joints use both UV parts as a disc; courses set `along`, and UV.x is then metres from the start.

uniform vec4 tint : source_color = vec4(1.0);
uniform float scale = 1.0;
uniform float least = 1.2;  // half width in pixels
uniform float grow = 0.0;  // extra pixels each side, for a casing
uniform vec2 middle;  // of the view, on the canvas
uniform float radius = 0.0;
uniform bool along = false;
uniform float dash = 0.0;  // pixels
uniform float from = 0.0;  // metres already travelled

varying vec2 shape;
varying float half_width;
varying vec2 place;

void vertex() {
	vec2 side = (COLOR.rg - 0.5) / 0.35;
	half_width = max(COLOR.b * 16.0 * scale, least) + grow;
	float reach = half_width + 1.0;
	VERTEX += side * reach / scale;
	shape = along ? vec2(UV.x, UV.y * reach / half_width) : UV * reach / half_width;
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float d = (along ? abs(shape.y) : length(shape)) * half_width - half_width;
	float cover = clamp(0.5 - d, 0.0, 1.0);
	if (along) {
		if (shape.x < from) {
			discard;
		}
		if (dash > 0.0) {
			float beat = fract(shape.x * scale / (dash * 1.6)) * dash * 1.6;
			cover *= clamp(min(beat, dash - beat) + 0.5, 0.0, 1.0);
		}
	}
	if (radius > 0.0) {
		cover *= clamp(radius - distance(place, middle) + 0.5, 0.0, 1.0);
	}
	COLOR = vec4(tint.rgb, tint.a * cover);
}
