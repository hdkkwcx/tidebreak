class_name ShopRow
extends Button
## One line of a price list: name, a note under it, and the price or state at the right.

var entry := {}
var swatch := Color.TRANSPARENT
var second := Color.TRANSPARENT  # across the lower corner of the swatch, for paint in two colours
var affordable := true


func _init() -> void:
	custom_minimum_size.y = 74


func _draw() -> void:
	var left := 20.0
	if swatch != Color.TRANSPARENT:
		draw_rect(Rect2(20, size.y * 0.5 - 14, 28, 28), Color(swatch, 1.0).lightened(0.12))
		if second != Color.TRANSPARENT:
			var corner := Vector2(48, size.y * 0.5 + 14)
			draw_colored_polygon([corner, corner - Vector2(20, 0), corner - Vector2(0, 20)], Color(second, 1.0).lightened(0.12))
		draw_rect(Rect2(20, size.y * 0.5 - 14, 28, 28), Color(UiStyle.INK, 0.6), false, 1.5)
		left = 66.0
	var dim: bool = entry.state == &"none" or (entry.state == &"buy" and not affordable)
	var tint := Color(UiStyle.INK, 0.5) if dim else UiStyle.INK
	var single: bool = entry.detail == ""
	UiStyle.write(self, UiStyle.strong(), Vector2(left, size.y * 0.5 + (9 if single else -4)), entry.title, 25, tint)
	if not single:
		UiStyle.write(self, UiStyle.body(), Vector2(left, size.y * 0.5 + 23), entry.detail, 20, Color(UiStyle.DIM, 0.6 if dim else 1.0))
	var right := Vector2(size.x - 20, size.y * 0.5 + (9 if single else -4))
	if entry.state == &"buy":
		UiStyle.write(self, UiStyle.figures(), right, UiStyle.grouped(entry.price), 28, UiStyle.BUFF if affordable else Color(UiStyle.RUST, 0.85), 1.0)
	else:
		UiStyle.write(self, UiStyle.body(), right, entry.why, 22, UiStyle.TEAL if entry.state != &"none" else UiStyle.DIM, 1.0)
