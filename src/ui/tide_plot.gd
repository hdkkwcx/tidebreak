class_name TidePlot
extends Control
## The day's tide as a curve, with the hour marked, and the four turns of the tide listed below it.

var hour := 8.0


func _init() -> void:
	custom_minimum_size = Vector2(620, 316)
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var plot := Rect2(0, 44, size.x, size.y - 126.0)
	UiStyle.write(self, UiStyle.name_face(), Vector2(0, 26), "Tide at Port Maren", 30, UiStyle.INK)
	UiStyle.write(self, UiStyle.figures(), Vector2(size.x, 26), UiStyle.clock(hour), 30, UiStyle.TEAL, 1.0)
	for i in 9:  # every three hours
		var x := plot.position.x + plot.size.x * i / 8.0
		draw_line(Vector2(x, plot.position.y), Vector2(x, plot.end.y), Color(UiStyle.INK, 0.1), 1.0)
		if i < 8:
			UiStyle.write(self, UiStyle.figures(), Vector2(x + 6, plot.end.y - 8), "%02d" % (i * 3), 19, UiStyle.DIM)
	var line := PackedVector2Array()
	for i in 97:
		line.append(_at(plot, i * 0.25))
	var under := line.duplicate()
	under.append(plot.end)
	under.append(Vector2(plot.position.x, plot.end.y))
	draw_colored_polygon(under, Color(UiStyle.TEAL, 0.14))
	draw_polyline(line, UiStyle.TEAL, 2.5, true)
	var now := _at(plot, hour)
	draw_line(Vector2(now.x, plot.position.y), Vector2(now.x, plot.end.y), Color(UiStyle.BUFF, 0.6), 1.5)
	UiStyle.diamond(self, now, 9.0, UiStyle.DEEP)
	UiStyle.diamond(self, now, 7.0, UiStyle.BUFF)
	var column := size.x / 3.0
	var facts := [["Now", Tide.describe(hour)], ["High water", UiStyle.clock(Tide.next(true, hour))], ["Low water", UiStyle.clock(Tide.next(false, hour))]]
	for i in 3:
		UiStyle.write(self, UiStyle.label(), Vector2(column * i, plot.end.y + 38), facts[i][0], 20, UiStyle.DIM)
		UiStyle.write(self, UiStyle.figures(), Vector2(column * i, plot.end.y + 70), facts[i][1], 28, UiStyle.INK)


func _at(plot: Rect2, at: float) -> Vector2:
	return Vector2(plot.position.x + plot.size.x * at / 24.0, plot.end.y - 22.0 - (plot.size.y - 44.0) * (Tide.height(at) - Tide.MEAN + Tide.RANGE) / (2.0 * Tide.RANGE))
