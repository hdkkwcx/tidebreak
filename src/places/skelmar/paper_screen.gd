class_name PaperScreen
extends Screen
## One old number of The Skelmar Reckoner held up to be read: masthead, headline, two columns, an engraving, and the small print.

const PAPER := Color(0.835, 0.775, 0.62)
const EDGE := Color(0.62, 0.50, 0.31)
const INK := Color(0.13, 0.11, 0.09)
const FAINT := Color(0.33, 0.28, 0.21)
const SIZE := Vector2(1500, 940)
const MARGIN := 58.0
const GUTTER := 42.0
const PLATE := 188.0
## Whoever pays for the empty space at the foot of a column: [large, small].
const NOTICES := [["The Round Cup", "Coffee. Also advice. The coffee is better."], ["Harrier & Lowe", "Your money is in a vault. So, some days, is Mr Lowe."], ["Greywater Laundry", "Turn out your pockets, or we shall read them."],
	["Smoke Lane Hams", "Hung since Tuesday."], ["Odd Pots", "Cups without saucers, half price. Saucers, please ask."], ["Moss & Bark, Honey", "The bees are not to blame."], ["Pepper Quay", "Sneezing is free."]]
const NOTICE := 118.0
const TOP := 150.0  # where the first rule under the masthead ends

var library: Library

var _shade := ColorRect.new()
var _sheet := Control.new()
var _back := Callable()
var _shown := &""
var _first: Control  # what stands in the first and in the third column
var _third: Control


func _init() -> void:
	super()
	layer = 21  # over the list
	hints = [[&"ui_accept", "Put it back"]]
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(UiStyle.DEEP, 0.72)
	root.add_child(_shade)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_sheet.offset_left = -SIZE.x * 0.5
	_sheet.offset_right = SIZE.x * 0.5
	_sheet.offset_top = -SIZE.y * 0.5 - 22
	_sheet.offset_bottom = SIZE.y * 0.5 - 22
	_sheet.draw.connect(_draw_sheet)
	root.add_child(_sheet)
	root.move_child(_hint_bar, -1)


## back: what to show when it has been read, such as the list it was taken from.
func show_paper(id: StringName, back := Callable()) -> void:
	_shown = id
	_back = back
	for child in _sheet.get_children():
		_sheet.remove_child(child)
		child.queue_free()
	var one: Dictionary = LibraryPapers.ALL[id]
	var wide := (SIZE.x - MARGIN * 2.0 - GUTTER * 2.0) / 3.0
	var two := wide * 2.0 + GUTTER
	var head := _text(one.head, 50, UiStyle.title(), Vector2(MARGIN, TOP + 12), two)
	var under := _text(one.under, 27, UiStyle.name_face(), Vector2(MARGIN, TOP + 74), two, FAINT)
	for line: Label in [head, under]:
		line.autowrap_mode = TextServer.AUTOWRAP_OFF
	_first = _text(one.text[0], 25, UiStyle.title(), Vector2(MARGIN, TOP + 126), wide)
	_text(one.text[1], 25, UiStyle.title(), Vector2(MARGIN + wide + GUTTER, TOP + 126 + PLATE + 18), wide)
	var column := VBoxContainer.new()
	_third = column
	column.position = Vector2(MARGIN + (wide + GUTTER) * 2.0, TOP + 16)
	column.custom_minimum_size.x = wide
	column.add_theme_constant_override("separation", 5)
	_sheet.add_child(column)
	for small: Array in one.small:
		column.add_child(_line(small[0], 28, UiStyle.name_face(), wide))
		column.add_child(_line(small[1], 24, UiStyle.title(), wide))
		column.add_child(_rule(wide))
	if one.has("ask"):
		column.add_child(_line("Where one might ask", 30, UiStyle.name_face(), wide))
		column.add_child(_line(one.ask, 26, UiStyle.title(), wide))
	else:
		column.add_child(_line("Next week", 28, UiStyle.name_face(), wide))
		column.add_child(_line("The rest of the news, if there is any.", 24, UiStyle.title(), wide))
	for part: Control in [_first, _third]:
		part.minimum_size_changed.connect(_sheet.queue_redraw)
	_sheet.queue_redraw()
	open()


func _line(text: String, size: int, font: Font, wide: float, tint := INK) -> Label:
	var line := SheetScreen.text_line(text, size, tint, font)
	line.custom_minimum_size.x = wide
	line.add_theme_constant_override("line_spacing", 2)
	return line


func _text(text: String, size: int, font: Font, at: Vector2, wide: float, tint := INK) -> Label:
	var line := _line(text, size, font, wide, tint)
	line.position = at
	line.size.x = wide
	_sheet.add_child(line)
	return line


func _rule(wide: float) -> Control:
	var rule := ColorRect.new()
	rule.color = Color(INK, 0.55)
	rule.custom_minimum_size = Vector2(wide, 1)
	var holder := MarginContainer.new()
	holder.add_theme_constant_override("margin_top", 8)
	holder.add_theme_constant_override("margin_bottom", 6)
	holder.add_child(rule)
	return holder


func _unhandled_input(event: InputEvent) -> void:
	if not is_front():
		return
	for action: StringName in [&"ui_accept", &"ui_cancel", &"interact"]:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			put_back()
			return


func put_back() -> void:
	if not _back.is_valid():
		leave()
		return
	AudioDirector.play_ui(&"cloth")
	close()
	_back.call()


# ---- the sheet -------------------------------------------------------------------------------------------------------

func _draw_sheet() -> void:
	var one: Dictionary = LibraryPapers.ALL[_shown]
	var on := _sheet
	on.draw_rect(Rect2(Vector2(14, 18), SIZE), Color(0, 0, 0, 0.35))
	on.draw_rect(Rect2(Vector2.ZERO, SIZE), PAPER)
	for i in 9:  # browned from the edges inward
		on.draw_rect(Rect2(Vector2.ONE * i * 3.0, SIZE - Vector2.ONE * i * 6.0), Color(EDGE, 0.20 - i * 0.021), false, 3.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(one.number)
	for i in 26:
		on.draw_circle(Vector2(rng.randf() * SIZE.x, rng.randf() * SIZE.y), rng.randf_range(1.5, 5.0), Color(EDGE, rng.randf_range(0.10, 0.28)))
	var middle := SIZE.x * 0.5
	UiStyle.write(on, UiStyle.title(), Vector2(middle, 82), LibraryPapers.TITLE, 76, INK, 0.5)
	UiStyle.write(on, UiStyle.name_face(), Vector2(middle, 110), LibraryPapers.MOTTO, 21, FAINT, 0.5)
	on.draw_line(Vector2(MARGIN, 120), Vector2(SIZE.x - MARGIN, 120), INK, 3.0)
	UiStyle.write(on, UiStyle.title(), Vector2(MARGIN, 143), "No. %s" % UiStyle.grouped(one.number), 21, INK)
	UiStyle.write(on, UiStyle.title(), Vector2(middle, 143), one.date, 21, INK, 0.5)
	UiStyle.write(on, UiStyle.title(), Vector2(SIZE.x - MARGIN, 143), "One mark, or free if read standing", 21, INK, 1.0)
	on.draw_line(Vector2(MARGIN, TOP), Vector2(SIZE.x - MARGIN, TOP), INK, 1.0)
	on.draw_line(Vector2(MARGIN, TOP + 3), Vector2(SIZE.x - MARGIN, TOP + 3), INK, 1.0)
	var wide := (SIZE.x - MARGIN * 2.0 - GUTTER * 2.0) / 3.0
	var x := MARGIN + wide + GUTTER * 0.5
	on.draw_line(Vector2(x, TOP + 130), Vector2(x, SIZE.y - 46), Color(INK, 0.5), 1.0)
	x += wide + GUTTER
	on.draw_line(Vector2(x, TOP + 16), Vector2(x, SIZE.y - 46), Color(INK, 0.5), 1.0)
	on.draw_set_transform(Vector2(MARGIN + wide + GUTTER, TOP + 130))
	Plate.draw(on, one.plate, Vector2(wide, PLATE))
	on.draw_set_transform(Vector2.ZERO)
	for foot: Array in [[_first, MARGIN, 0], [_third, MARGIN + (wide + GUTTER) * 2.0, 3]]:
		var part: Control = foot[0]
		if part.position.y + part.get_combined_minimum_size().y + 22.0 + NOTICE < SIZE.y - 46.0:
			_notice(Rect2(foot[1], SIZE.y - 46.0 - NOTICE, wide, NOTICE), NOTICES[(int(one.number) + foot[2]) % NOTICES.size()])
	on.draw_line(Vector2(0, SIZE.y * 0.5), Vector2(SIZE.x, SIZE.y * 0.5), Color(EDGE, 0.30), 2.0)  # folded once for sixty years
	on.draw_line(Vector2(0, SIZE.y * 0.5 + 2), Vector2(SIZE.x, SIZE.y * 0.5 + 2), Color(1, 0.98, 0.9, 0.28), 2.0)


func _notice(box: Rect2, words: Array) -> void:
	_sheet.draw_rect(box, INK, false, 3.0)
	_sheet.draw_rect(box.grow(-6.0), INK, false, 1.0)
	UiStyle.write(_sheet, UiStyle.title(), box.position + Vector2(box.size.x * 0.5, 56), words[0], 38, INK, 0.5)
	var size := 21
	while UiStyle.name_face().get_string_size(words[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > box.size.x - 28.0:
		size -= 1
	UiStyle.write(_sheet, UiStyle.name_face(), box.position + Vector2(box.size.x * 0.5, 90), words[1], size, INK, 0.5)


## Engravings, in lines only, as wood gives them.
class Plate:
	static func draw(on: CanvasItem, what: StringName, size: Vector2) -> void:
		on.draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.07))
		var y := 7.0
		var i := 0
		while y < size.y:  # the sky is hatched, closer toward the top
			on.draw_line(Vector2(2, y), Vector2(size.x - 2, y), Color(INK, 0.20), 1.0)
			i += 1
			y += 4.0 + i * 0.45
		var c := size * Vector2(0.5, 1.0)
		match what:
			&"chair": _chair(on, c)
			&"ship": _ship(on, size)
			&"cabinet": _cabinet(on, c)
			&"holes": _holes(on, size)
			&"washing": _washing(on, size)
			&"margins": _margins(on, size)
			&"stone": _stone(on, c)
			&"light": _light(on, size)
			&"tram": _tram(on, c)
			&"cat": _cat(on, c)
			&"clock": _clock(on, c)
			&"eel": _eel(on, size)
			&"door": _door(on, c)
			&"bridge": _bridge(on, size)
		on.draw_rect(Rect2(Vector2.ZERO, size), INK, false, 2.0)
		on.draw_rect(Rect2(Vector2.ONE * 4.0, size - Vector2.ONE * 8.0), Color(INK, 0.6), false, 1.0)


	static func _solid(on: CanvasItem, points: Array, tint := PAPER) -> void:
		var line := PackedVector2Array(points)
		on.draw_colored_polygon(line, tint)
		line.append(line[0])
		on.draw_polyline(line, INK, 2.0, true)


	static func _box(on: CanvasItem, x: float, y: float, w: float, h: float, tint := PAPER) -> void:
		_solid(on, [Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)], tint)


	static func _hatch(on: CanvasItem, x: float, y: float, w: float, h: float, step := 5.0) -> void:
		var at := step
		while at < w:
			on.draw_line(Vector2(x + at, y + 1), Vector2(x + at, y + h - 1), Color(INK, 0.6), 1.0)
			at += step


	static func _sea(on: CanvasItem, size: Vector2, level: float) -> void:
		on.draw_rect(Rect2(0, level, size.x, size.y - level), PAPER)
		var y := level
		var row := 0
		while y < size.y - 2.0:
			var wave := PackedVector2Array()
			for i in 41:
				wave.append(Vector2(size.x * i / 40.0, y + sin(i * 1.3 + row * 2.1) * (1.0 + row * 0.35)))
			on.draw_polyline(wave, Color(INK, 0.75), 1.2, true)
			y += 5.0 + row * 1.2
			row += 1


	static func _chair(on: CanvasItem, c: Vector2) -> void:
		_box(on, c.x - 60, c.y - 22, 120, 10)
		_box(on, c.x - 10, c.y - 62, 20, 40, INK)
		_box(on, c.x - 48, c.y - 84, 96, 22)
		_solid(on, [c + Vector2(34, -84), c + Vector2(52, -84), c + Vector2(68, -158), c + Vector2(50, -160)])
		_box(on, c.x + 46, c.y - 178, 30, 20)
		_box(on, c.x - 52, c.y - 108, 84, 8, INK)
		_box(on, c.x - 50, c.y - 100, 7, 18, INK)
		_solid(on, [c + Vector2(-48, -62), c + Vector2(-36, -62), c + Vector2(-66, -30), c + Vector2(-84, -30)])
		_hatch(on, c.x - 48, c.y - 84, 96, 22)


	static func _ship(on: CanvasItem, size: Vector2) -> void:
		var c := Vector2(size.x * 0.52, size.y - 62)
		_box(on, c.x - 74, c.y - 46, 140, 22)
		_box(on, c.x - 52, c.y - 64, 96, 18)
		_solid(on, [c + Vector2(-16, -64), c + Vector2(8, -64), c + Vector2(4, -118), c + Vector2(-18, -118)], INK)
		_solid(on, [c + Vector2(-124, -26), c + Vector2(136, -26), c + Vector2(112, 14), c + Vector2(-108, 14)])
		_hatch(on, c.x - 106, c.y - 4, 216, 17, 4.0)
		for i in 9:
			on.draw_circle(c + Vector2(-88 + i * 22, -14), 3.2, INK)
		for x: float in [-96.0, 92.0]:
			on.draw_line(c + Vector2(x, -26), c + Vector2(x, -104), INK, 2.0)
		on.draw_line(c + Vector2(-124, -26), Vector2(4, c.y - 6), INK, 1.5)  # the rope she is on the end of
		_sea(on, size, c.y + 12)


	static func _cabinet(on: CanvasItem, c: Vector2) -> void:
		_solid(on, [c + Vector2(-50, -8), c + Vector2(50, -8), c + Vector2(50, -170), c + Vector2(-50, -170)])
		_box(on, c.x - 50, c.y - 184, 100, 22, INK)
		_box(on, c.x - 36, c.y - 152, 72, 54, INK)
		for rock: Array in [[-24, 14], [6, 18], [24, 10]]:
			on.draw_circle(c + Vector2(rock[0], -110), rock[1] * 0.5, PAPER)
		on.draw_line(c + Vector2(-10, -128), c + Vector2(6, -128), PAPER, 3.0)
		on.draw_line(c + Vector2(-2, -128), c + Vector2(-2, -140), PAPER, 2.0)
		_solid(on, [c + Vector2(-58, -76), c + Vector2(58, -76), c + Vector2(50, -92), c + Vector2(-50, -92)])
		on.draw_line(c + Vector2(-18, -84), c + Vector2(-18, -100), INK, 3.0)
		on.draw_circle(c + Vector2(-18, -102), 5.0, INK)
		for x: float in [12.0, 26.0]:
			on.draw_circle(c + Vector2(x, -84), 4.0, INK)
		_hatch(on, c.x - 50, c.y - 76, 100, 66, 6.0)


	static func _holes(on: CanvasItem, size: Vector2) -> void:
		var step := Vector2((size.x - 40) / 14.0, (size.y - 28) / 6.0)
		for row in 6:
			for i in 14:
				var at := Vector2(20 + i * step.x, 14 + row * step.y)
				var shut := row == 2 and i == 9
				_box(on, at.x + 2, at.y + 2, step.x - 4, step.y - 4, INK if shut else PAPER)
				if shut:
					on.draw_circle(at + step * 0.5 + Vector2(0, -3), 3.5, PAPER)
					on.draw_line(at + step * 0.5, at + step * 0.5 + Vector2(0, 7), PAPER, 3.0)
				elif (row * 5 + i * 3) % 4 != 0:
					on.draw_line(at + Vector2(step.x * 0.5, 7), at + Vector2(step.x * 0.5, step.y * 0.55), INK, 1.5)
					on.draw_circle(at + Vector2(step.x * 0.5, step.y * 0.55 + 3), 3.0, INK, false, 1.5)


	static func _washing(on: CanvasItem, size: Vector2) -> void:
		for x: float in [34.0, size.x - 34.0]:
			on.draw_line(Vector2(x, size.y), Vector2(x, 28), INK, 5.0)
		var line := PackedVector2Array()
		for i in 31:
			var t := i / 30.0
			line.append(Vector2(lerpf(34, size.x - 34, t), 44 + sin(t * PI) * 22))
		on.draw_polyline(line, INK, 2.0, true)
		for i in 5:
			var t := 0.14 + i * 0.165
			var at := Vector2(lerpf(34, size.x - 34, t), 45 + sin(t * PI) * 22)
			if i % 2 == 0:
				_solid(on, [at, at + Vector2(46, 2), at + Vector2(50, 74), at + Vector2(4, 70)])
			else:
				_solid(on, [at, at + Vector2(40, 2), at + Vector2(56, 24), at + Vector2(42, 30), at + Vector2(42, 62), at + Vector2(0, 60), at + Vector2(-2, 28), at + Vector2(-16, 22)])
		var tub := Vector2(size.x * 0.5, size.y - 8)
		_solid(on, [tub + Vector2(-46, 0), tub + Vector2(46, 0), tub + Vector2(56, -34), tub + Vector2(-56, -34)])
		_hatch(on, tub.x - 44, tub.y - 33, 88, 32, 7.0)


	static func _margins(on: CanvasItem, size: Vector2) -> void:
		var c := size * 0.5
		_solid(on, [Vector2(c.x, 26), Vector2(c.x + 150, 16), Vector2(c.x + 156, size.y - 22), Vector2(c.x, size.y - 12)])
		_solid(on, [Vector2(c.x, 26), Vector2(c.x - 150, 16), Vector2(c.x - 156, size.y - 22), Vector2(c.x, size.y - 12)])
		for i in 11:
			var y := 40.0 + i * 12.0
			on.draw_line(Vector2(c.x - 88, y), Vector2(c.x - 14 - (i * 17 % 30), y + 2), Color(INK, 0.8), 1.5)
			on.draw_line(Vector2(c.x + 14, y + 2), Vector2(c.x + 92 - (i * 23 % 40), y), Color(INK, 0.8), 1.5)
		for at: Vector2 in [Vector2(c.x - 116, 78), Vector2(c.x + 122, 60), Vector2(c.x - 118, 150), Vector2(c.x + 120, 138)]:
			_solid(on, [at + Vector2(-20, 0), at + Vector2(20, 0), at + Vector2(13, 8), at + Vector2(-14, 8)], INK)
			on.draw_line(at, at + Vector2(0, -34), INK, 1.5)
			_solid(on, [at + Vector2(3, -4), at + Vector2(17, -5), at + Vector2(3, -32)])
			_solid(on, [at + Vector2(-3, -4), at + Vector2(-14, -4), at + Vector2(-3, -26)])


	static func _stone(on: CanvasItem, c: Vector2) -> void:
		var m := c + Vector2(0, -108)
		for i in 28:
			var a := TAU * i / 28.0
			on.draw_line(m + Vector2(cos(a) * 74, sin(a) * 66), m + Vector2(cos(a) * (92 + i % 2 * 12), sin(a) * (80 + i % 2 * 8)), INK, 1.5)
		var edge: Array = []
		var inner: Array = []
		for i in 8:
			var a := TAU * (i + 0.5) / 8.0
			edge.append(m + Vector2(cos(a) * 62, sin(a) * 52))
			inner.append(m + Vector2(cos(a) * 34, sin(a) * 27))
		_solid(on, edge)
		_solid(on, inner)
		for i in 8:
			on.draw_line(edge[i], inner[i], INK, 1.5)
			if i in [0, 1, 2]:
				for k in 5:
					on.draw_line((edge[i] as Vector2).lerp(inner[i], k / 5.0), (edge[i + 1] as Vector2).lerp(inner[i + 1], k / 5.0), Color(INK, 0.6), 1.0)
		_solid(on, [c + Vector2(-70, -10), c + Vector2(70, -10), c + Vector2(52, -34), c + Vector2(-52, -34)], INK)


	static func _light(on: CanvasItem, size: Vector2) -> void:
		var c := Vector2(size.x * 0.40, size.y - 34)
		for side: float in [-1.0, 1.0]:
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(side * 10, -128), Vector2(size.x * 0.5 + side * size.x * 0.48, 16 if side > 0.0 else 34), Vector2(size.x * 0.5 + side * size.x * 0.48, 74 if side > 0.0 else 82)]), Color(PAPER, 0.9))
		_solid(on, [Vector2(0, size.y), Vector2(0, size.y - 26), c + Vector2(-70, 4), c + Vector2(40, 0), c + Vector2(96, 40)], INK)
		_solid(on, [c + Vector2(-22, 2), c + Vector2(22, 2), c + Vector2(14, -112), c + Vector2(-14, -112)])
		_hatch(on, c.x + 2, c.y - 110, 16, 110, 3.0)
		_box(on, c.x - 20, c.y - 118, 40, 6, INK)
		_box(on, c.x - 11, c.y - 138, 22, 20)
		_solid(on, [c + Vector2(-15, -138), c + Vector2(15, -138), c + Vector2(0, -154)], INK)
		_sea(on, size, size.y - 14)


	static func _tram(on: CanvasItem, c: Vector2) -> void:
		on.draw_line(Vector2(6, 26), Vector2(c.x * 2.0 - 6, 20), INK, 1.5)
		on.draw_line(c + Vector2(-6, -134), c + Vector2(26, -172), INK, 2.5)
		_box(on, c.x - 120, c.y - 122, 240, 88)
		_box(on, c.x - 128, c.y - 134, 256, 12, INK)
		for i in 6:
			_box(on, c.x - 106 + i * 36, c.y - 112, 28, 34, INK if i % 3 == 1 else PAPER)
		_hatch(on, c.x - 120, c.y - 62, 240, 28, 6.0)
		for x: float in [-70.0, 70.0]:
			on.draw_circle(c + Vector2(x, -24), 16, INK)
			on.draw_circle(c + Vector2(x, -24), 6, PAPER)
		on.draw_line(Vector2(6, c.y - 7), Vector2(c.x * 2.0 - 6, c.y - 7), INK, 3.0)


	static func _cat(on: CanvasItem, c: Vector2) -> void:
		for i in 5:
			_box(on, c.x - 96 + (i % 2) * 8, c.y - 22 - i * 13, 184 - i * 6, 13, INK if i == 2 else PAPER)
		var b := c + Vector2(0, -74)
		on.draw_circle(b + Vector2(0, -28), 32, INK)
		_solid(on, [b + Vector2(-36, 0), b + Vector2(36, 0), b + Vector2(26, -40), b + Vector2(-24, -40)], INK)
		on.draw_circle(b + Vector2(-14, -66), 20, INK)
		_solid(on, [b + Vector2(-33, -70), b + Vector2(-18, -82), b + Vector2(-32, -98)], INK)
		_solid(on, [b + Vector2(-10, -84), b + Vector2(4, -72), b + Vector2(3, -98)], INK)
		for x: float in [-22.0, -8.0]:
			on.draw_line(b + Vector2(x - 4, -67), b + Vector2(x + 4, -66), PAPER, 2.0)
		var tail := PackedVector2Array()
		for i in 17:
			var t := i / 16.0
			tail.append(b + Vector2(32 + sin(t * PI) * 34, -6 - t * 62))
		on.draw_polyline(tail, INK, 9.0, true)


	static func _clock(on: CanvasItem, c: Vector2) -> void:
		var m := c + Vector2(0, -98)
		on.draw_circle(m, 82, INK)
		on.draw_circle(m, 76, PAPER)
		for i in 12:
			var way := Vector2.from_angle(TAU * i / 12.0)
			on.draw_line(m + way * 60, m + way * 72, INK, 4.0 if i % 3 == 0 else 2.0)
		on.draw_line(m, m + Vector2.from_angle(-2.5) * 40, INK, 6.0, true)
		on.draw_line(m, m + Vector2.from_angle(-1.2) * 58, INK, 4.0, true)
		on.draw_circle(m, 6, INK)
		on.draw_arc(m, 48, -0.9, 0.7, 16, INK, 2.0, true)  # the wrong way round
		var tip := m + Vector2.from_angle(-0.9) * 48
		_solid(on, [tip + Vector2(-10, -4), tip + Vector2(6, -6), tip + Vector2(3, 9)], INK)


	static func _eel(on: CanvasItem, size: Vector2) -> void:
		_box(on, 14, size.y - 58, size.x - 28, 14)
		_hatch(on, 14, size.y - 58, size.x - 28, 14, 9.0)
		for x: float in [44.0, size.x - 58.0]:
			_box(on, x, size.y - 44, 14, 40)
		for one in 2:
			var body := PackedVector2Array()
			for i in 41:
				var t := i / 40.0
				body.append(Vector2(lerpf(44, size.x - 60, t if one == 0 else 1.0 - t), size.y - 80 - one * 26 + sin(t * 11.0 + one * 1.4) * 16))
			on.draw_polyline(body, INK, 17.0, true)
			on.draw_polyline(body, PAPER, 5.0, true)
			on.draw_circle(body[0], 11, INK)
			on.draw_circle(body[0] + Vector2(0, -3), 3, PAPER)


	static func _door(on: CanvasItem, c: Vector2) -> void:
		_box(on, c.x - 96, c.y - 20, 192, 14)
		for x: float in [-88.0, 66.0]:
			_box(on, c.x + x, c.y - 140, 22, 120)
			_hatch(on, c.x + x, c.y - 140, 22, 120, 5.0)
		_box(on, c.x - 104, c.y - 168, 208, 28)
		UiStyle.write(on, UiStyle.title(), c + Vector2(0, -147), "HARRIER & LOWE", 20, INK, 0.5)
		_box(on, c.x - 50, c.y - 128, 100, 108, INK)
		for x: float in [-42.0, 6.0]:
			for y: float in [-120.0, -72.0]:
				on.draw_rect(Rect2(c.x + x, c.y + y, 36, 42), PAPER, false, 1.5)
		on.draw_circle(c + Vector2(-5, -70), 3.5, PAPER)
		on.draw_circle(c + Vector2(5, -70), 3.5, PAPER)


	static func _bridge(on: CanvasItem, size: Vector2) -> void:
		var deck := size.y - 74.0
		for x: float in [size.x * 0.27, size.x * 0.73]:
			_box(on, x - 7, deck - 80, 14, 128, INK)
		for i in 48:  # not there yet, so in dashes
			if i % 2 == 0:
				var a := i / 48.0
				var b := (i + 1) / 48.0
				on.draw_line(Vector2(size.x * a, deck), Vector2(size.x * b, deck), INK, 4.0)
				var sag := func(t: float) -> float: return deck - 78.0 + 66.0 * (1.0 - pow(2.0 * fposmod((t - 0.27) / 0.46, 1.0) - 1.0, 2.0))
				on.draw_line(Vector2(size.x * a, sag.call(a)), Vector2(size.x * b, sag.call(b)), INK, 1.8, true)
		_sea(on, size, size.y - 42)
