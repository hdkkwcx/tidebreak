class_name ChartMarks
extends RefCounted
## Small line symbols for places, drawn in a square from -1 to 1.

const LINES := {
	&"anchor": [[Vector2(0, -0.55), Vector2(0, 0.8)], [Vector2(-0.4, -0.25), Vector2(0.4, -0.25)],
		[Vector2(-0.75, 0.2), Vector2(-0.55, 0.62), Vector2(0, 0.82), Vector2(0.55, 0.62), Vector2(0.75, 0.2)]],
	&"house": [[Vector2(-0.8, 0.0), Vector2(0, -0.75), Vector2(0.8, 0.0)], [Vector2(-0.55, -0.1), Vector2(-0.55, 0.75), Vector2(0.55, 0.75), Vector2(0.55, -0.1)]],
	&"shield": [[Vector2(-0.65, -0.65), Vector2(0.65, -0.65), Vector2(0.65, 0.1), Vector2(0, 0.85), Vector2(-0.65, 0.1), Vector2(-0.65, -0.65)], [Vector2(-0.65, -0.2), Vector2(0.65, -0.2)]],
	&"cross": [[Vector2(-0.24, -0.75), Vector2(0.24, -0.75), Vector2(0.24, -0.24), Vector2(0.75, -0.24), Vector2(0.75, 0.24), Vector2(0.24, 0.24), Vector2(0.24, 0.75),
		Vector2(-0.24, 0.75), Vector2(-0.24, 0.24), Vector2(-0.75, 0.24), Vector2(-0.75, -0.24), Vector2(-0.24, -0.24), Vector2(-0.24, -0.75)]],
	&"spanner": [[Vector2(-0.7, 0.7), Vector2(0.3, -0.3)], [Vector2(0.72, -0.62), Vector2(0.5, -0.3), Vector2(0.3, -0.3), Vector2(0.3, -0.5), Vector2(0.62, -0.72)]],
	&"round": [[Vector2(-0.28, 0.75), Vector2(-0.28, -0.2), Vector2(0, -0.8), Vector2(0.28, -0.2), Vector2(0.28, 0.75), Vector2(-0.28, 0.75)], [Vector2(-0.28, 0.4), Vector2(0.28, 0.4)]],
	&"hanger": [[Vector2(-0.12, -0.62), Vector2(0.05, -0.75), Vector2(0.18, -0.55), Vector2(0, -0.3), Vector2(0.85, 0.4), Vector2(-0.85, 0.4), Vector2(0, -0.3)]],
	&"ferry": [[Vector2(-0.85, 0.15), Vector2(0.85, 0.15), Vector2(0.55, 0.65), Vector2(-0.55, 0.65), Vector2(-0.85, 0.15)], [Vector2(-0.45, 0.15), Vector2(-0.45, -0.3), Vector2(0.4, -0.3), Vector2(0.4, 0.15)],
		[Vector2(0.1, -0.3), Vector2(0.1, -0.75)]],
	&"cable": [[Vector2(-0.85, -0.4), Vector2(0.85, -0.75)], [Vector2(0, -0.58), Vector2(0, -0.15)], [Vector2(-0.45, -0.15), Vector2(0.45, -0.15), Vector2(0.45, 0.65), Vector2(-0.45, 0.65), Vector2(-0.45, -0.15)]],
	&"steam": [[Vector2(-0.6, 0.75), Vector2(-0.3, -0.05), Vector2(0.3, -0.05), Vector2(0.6, 0.75), Vector2(-0.6, 0.75)], [Vector2(-0.2, -0.3), Vector2(-0.35, -0.55), Vector2(-0.1, -0.8)], [Vector2(0.2, -0.3), Vector2(0.05, -0.55), Vector2(0.3, -0.8)]],
	&"light": [[Vector2(-0.2, 0.8), Vector2(-0.12, -0.2), Vector2(0.12, -0.2), Vector2(0.2, 0.8), Vector2(-0.2, 0.8)], [Vector2(-0.3, -0.42), Vector2(-0.85, -0.65)], [Vector2(0.3, -0.42), Vector2(0.85, -0.65)], [Vector2(0, -0.45), Vector2(0, -0.85)]],
	&"bollard": [[Vector2(-0.6, 0.7), Vector2(0.6, 0.7)], [Vector2(-0.3, 0.7), Vector2(-0.3, -0.35), Vector2(-0.6, -0.35), Vector2(-0.6, -0.7), Vector2(0.6, -0.7), Vector2(0.6, -0.35), Vector2(0.3, -0.35), Vector2(0.3, 0.7)]],
	&"flag": [[Vector2(-0.45, 0.85), Vector2(-0.45, -0.75), Vector2(0.65, -0.35), Vector2(-0.45, 0.05)]],
	&"letter": [[Vector2(-0.8, -0.5), Vector2(0.8, -0.5), Vector2(0.8, 0.55), Vector2(-0.8, 0.55), Vector2(-0.8, -0.5), Vector2(0, 0.12), Vector2(0.8, -0.5)]],
	&"mast": [[Vector2(-0.42, 0.85), Vector2(0, -0.8), Vector2(0.42, 0.85)], [Vector2(-0.28, 0.3), Vector2(0.28, 0.3)], [Vector2(-0.16, -0.18), Vector2(0.16, -0.18)]],
	&"mast_lit": [[Vector2(-0.36, 0.85), Vector2(0, -0.35), Vector2(0.36, 0.85)], [Vector2(-0.23, 0.42), Vector2(0.23, 0.42)],
		[Vector2(-0.38, -0.1), Vector2(-0.52, -0.45), Vector2(-0.38, -0.8)], [Vector2(0.38, -0.1), Vector2(0.52, -0.45), Vector2(0.38, -0.8)]],
	&"glass": [[Vector2(-0.6, -0.7), Vector2(0.6, -0.7), Vector2(0, 0.05), Vector2(-0.6, -0.7)], [Vector2(0, 0.05), Vector2(0, 0.75)], [Vector2(-0.4, 0.75), Vector2(0.4, 0.75)]],
	&"bowl": [[Vector2(-0.8, -0.05), Vector2(0.8, -0.05), Vector2(0.45, 0.65), Vector2(-0.45, 0.65), Vector2(-0.8, -0.05)], [Vector2(-0.25, -0.3), Vector2(-0.35, -0.55), Vector2(-0.2, -0.8)],
		[Vector2(0.2, -0.3), Vector2(0.1, -0.55), Vector2(0.25, -0.8)]],
	&"stick": [[Vector2(-0.7, 0.35), Vector2(0.7, 0.35), Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(-0.7, 0.35)], [Vector2(0, 0.35), Vector2(0.2, -0.35)],
		[Vector2(0.2, -0.35), Vector2(0.0, -0.55), Vector2(0.15, -0.8), Vector2(0.4, -0.75), Vector2(0.45, -0.5), Vector2(0.2, -0.35)]],
	&"scissors": [[Vector2(-0.45, 0.45), Vector2(0.5, -0.75)], [Vector2(0.45, 0.45), Vector2(-0.5, -0.75)],
		[Vector2(-0.45, 0.45), Vector2(-0.75, 0.55), Vector2(-0.7, 0.8), Vector2(-0.4, 0.75), Vector2(-0.45, 0.45)], [Vector2(0.45, 0.45), Vector2(0.75, 0.55), Vector2(0.7, 0.8), Vector2(0.4, 0.75), Vector2(0.45, 0.45)]],
	&"ring": [[Vector2(0.55, 0.30), Vector2(0.48, 0.57), Vector2(0.28, 0.78), Vector2(0.00, 0.85), Vector2(-0.27, 0.78), Vector2(-0.48, 0.57), Vector2(-0.55, 0.30), Vector2(-0.48, 0.03), Vector2(-0.28, -0.18), Vector2(-0.00, -0.25), Vector2(0.28, -0.18), Vector2(0.48, 0.02), Vector2(0.55, 0.30)], [Vector2(-0.35, -0.55), Vector2(-0.15, -0.85), Vector2(0.15, -0.85), Vector2(0.35, -0.55), Vector2(0, -0.2), Vector2(-0.35, -0.55)]],
	&"clock": [[Vector2(0.80, 0.00), Vector2(0.69, 0.40), Vector2(0.40, 0.69), Vector2(0.00, 0.80), Vector2(-0.40, 0.69), Vector2(-0.69, 0.40), Vector2(-0.80, 0.00), Vector2(-0.69, -0.40), Vector2(-0.40, -0.69), Vector2(-0.00, -0.80), Vector2(0.40, -0.69), Vector2(0.69, -0.40), Vector2(0.80, -0.00)], [Vector2(0, -0.5), Vector2(0, 0), Vector2(0.35, 0.2)]],
	&"pad": [[Vector2(-0.75, -0.3), Vector2(0.75, -0.3)], [Vector2(0, -0.3), Vector2(0, 0.0)], [Vector2(-0.35, 0.0), Vector2(0.35, 0.0), Vector2(0.35, 0.35), Vector2(-0.35, 0.35), Vector2(-0.35, 0.0)], [Vector2(-0.6, 0.7), Vector2(0.6, 0.7)]],
	&"key": [[Vector2(0.1, -0.1), Vector2(-0.7, 0.7)], [Vector2(-0.7, 0.7), Vector2(-0.45, 0.85)], [Vector2(-0.45, 0.45), Vector2(-0.2, 0.62)],
		[Vector2(0.1, -0.1), Vector2(0.0, -0.45), Vector2(0.2, -0.75), Vector2(0.55, -0.78), Vector2(0.78, -0.5), Vector2(0.7, -0.15), Vector2(0.4, 0.0), Vector2(0.1, -0.1)]],
	&"drum": [[Vector2(-0.7, -0.8), Vector2(0.7, -0.8), Vector2(0.7, 0.8), Vector2(-0.7, 0.8), Vector2(-0.7, -0.8)], [Vector2(-0.7, -0.5), Vector2(0.7, -0.5)],
		[Vector2(0.45, 0.15), Vector2(0.32, 0.47), Vector2(0.0, 0.6), Vector2(-0.32, 0.47), Vector2(-0.45, 0.15), Vector2(-0.32, -0.17), Vector2(0.0, -0.3), Vector2(0.32, -0.17), Vector2(0.45, 0.15)]],
	&"car": [[Vector2(-0.85, 0.35), Vector2(-0.8, 0.0), Vector2(-0.45, -0.08), Vector2(-0.25, -0.42), Vector2(0.3, -0.42), Vector2(0.5, -0.08), Vector2(0.8, 0.02), Vector2(0.85, 0.35), Vector2(-0.85, 0.35)], [Vector2(-0.6, 0.35), Vector2(-0.45, 0.58), Vector2(-0.3, 0.35)], [Vector2(0.3, 0.35), Vector2(0.45, 0.58), Vector2(0.6, 0.35)]],
	&"cab": [[Vector2(-0.85, 0.35), Vector2(-0.8, 0.0), Vector2(-0.45, -0.08), Vector2(-0.25, -0.42), Vector2(0.3, -0.42), Vector2(0.5, -0.08), Vector2(0.8, 0.02), Vector2(0.85, 0.35), Vector2(-0.85, 0.35)], [Vector2(-0.6, 0.35), Vector2(-0.45, 0.58), Vector2(-0.3, 0.35)], [Vector2(0.3, 0.35), Vector2(0.45, 0.58), Vector2(0.6, 0.35)],
		[Vector2(-0.18, -0.42), Vector2(-0.18, -0.68), Vector2(0.22, -0.68), Vector2(0.22, -0.42)]],
	&"flame": [[Vector2(0.0, 0.8), Vector2(-0.45, 0.6), Vector2(-0.6, 0.2), Vector2(-0.35, -0.2), Vector2(-0.25, 0.1), Vector2(-0.1, -0.35), Vector2(0.1, -0.85), Vector2(0.25, -0.3), Vector2(0.55, 0.05), Vector2(0.55, 0.45), Vector2(0.35, 0.7), Vector2(0.0, 0.8)]],
	&"reel": [[Vector2(0.80, 0.00), Vector2(0.69, 0.40), Vector2(0.40, 0.69), Vector2(0.00, 0.80), Vector2(-0.40, 0.69), Vector2(-0.69, 0.40), Vector2(-0.80, 0.00), Vector2(-0.69, -0.40), Vector2(-0.40, -0.69), Vector2(-0.00, -0.80), Vector2(0.40, -0.69), Vector2(0.69, -0.40), Vector2(0.80, -0.00)], [Vector2(0.18, 0.00), Vector2(0.09, 0.16), Vector2(-0.09, 0.16), Vector2(-0.18, 0.00), Vector2(-0.09, -0.16), Vector2(0.09, -0.16), Vector2(0.18, -0.00)], [Vector2(0.16, -0.48), Vector2(0.08, -0.34), Vector2(-0.08, -0.34), Vector2(-0.16, -0.48), Vector2(-0.08, -0.62), Vector2(0.08, -0.62), Vector2(0.16, -0.48)], [Vector2(0.58, 0.24), Vector2(0.50, 0.38), Vector2(0.34, 0.38), Vector2(0.26, 0.24), Vector2(0.34, 0.10), Vector2(0.50, 0.10), Vector2(0.58, 0.24)], [Vector2(-0.26, 0.24), Vector2(-0.34, 0.38), Vector2(-0.50, 0.38), Vector2(-0.58, 0.24), Vector2(-0.50, 0.10), Vector2(-0.34, 0.10), Vector2(-0.26, 0.24)]],
	&"record": [[Vector2(0.80, 0.00), Vector2(0.69, 0.40), Vector2(0.40, 0.69), Vector2(0.00, 0.80), Vector2(-0.40, 0.69), Vector2(-0.69, 0.40), Vector2(-0.80, 0.00), Vector2(-0.69, -0.40), Vector2(-0.40, -0.69), Vector2(-0.00, -0.80), Vector2(0.40, -0.69), Vector2(0.69, -0.40), Vector2(0.80, -0.00)], [Vector2(0.30, 0.00), Vector2(0.21, 0.21), Vector2(0.00, 0.30), Vector2(-0.21, 0.21), Vector2(-0.30, 0.00), Vector2(-0.21, -0.21), Vector2(-0.00, -0.30), Vector2(0.21, -0.21), Vector2(0.30, -0.00)], [Vector2(0.75, -0.8), Vector2(0.35, -0.1)]],
	&"book": [[Vector2(0, -0.5), Vector2(-0.4, -0.65), Vector2(-0.85, -0.5), Vector2(-0.85, 0.55), Vector2(-0.4, 0.4), Vector2(0, 0.55), Vector2(0.4, 0.4), Vector2(0.85, 0.55), Vector2(0.85, -0.5), Vector2(0.4, -0.65), Vector2(0, -0.5), Vector2(0, 0.55)]],
	&"card": [[Vector2(-0.5, -0.75), Vector2(0.5, -0.75), Vector2(0.5, 0.75), Vector2(-0.5, 0.75), Vector2(-0.5, -0.75)], [Vector2(0, -0.35), Vector2(0.24, 0), Vector2(0, 0.35), Vector2(-0.24, 0), Vector2(0, -0.35)]],
	&"dot": [],
}


static func draw(on: CanvasItem, kind: StringName, at: Vector2, size: float, tint := UiStyle.INK) -> void:
	on.draw_circle(at, size * 1.55, Color(UiStyle.DEEP, 0.92), true, -1.0, true)
	on.draw_circle(at, size * 1.55, Color(tint, 0.85), false, 1.5, true)
	var lines: Array = LINES.get(kind, [])
	if lines.is_empty():
		on.draw_circle(at, size * 0.4, tint, true, -1.0, true)
	for line: Array in lines:
		var points := PackedVector2Array()
		for p: Vector2 in line:
			points.append(at + p * size)
		on.draw_polyline(points, tint, maxf(size * 0.17, 1.6), true)
