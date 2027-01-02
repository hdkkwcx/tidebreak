shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Lamps of an airfield: a glow that faces the viewer and never gets smaller than a dot, so that a runway shows from another island.

uniform float night = 0.0;
uniform float from = 0.0;  // metres from which it shows: nearer, the real lamp does
varying float seen;

void vertex() {
	vec4 middle = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	float away = max(-middle.z, 0.0);
	float size = max(0.9, away * mix(0.013, 0.0075, smoothstep(100.0, 1400.0, away)));  // eight pixels or so, whatever the distance
	seen = mix(0.10, 1.0, night) * exp(-away / 3200.0) * smoothstep(from, from * 2.5 + 0.01, away);
	middle.xy += VERTEX.xy * size;
	POSITION = PROJECTION_MATRIX * middle;
}

void fragment() {
	float out_from = length(UV - 0.5) * 2.0;
	float core = smoothstep(0.34, 0.12, out_from);
	ALBEDO = (COLOR.rgb * exp(-out_from * out_from * 5.0) * 0.8 + mix(COLOR.rgb, vec3(1.0), 0.15) * core * 1.5) * seen * step(out_from, 1.0);
}
