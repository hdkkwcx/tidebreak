class_name FilingScreen
extends Screen
## The table in the archive: a pile, three drawers, a lamp and a clock.

signal finished

var filing: Filing

var _view := Control.new()
var _said := ""
var _said_left := 0.0
var _good := true
var _over := -1.0


func _init() -> void:
	super()
	hints = [[[&"move_left", &"move_back", &"move_right"] as Array, "Left, middle, right"], [&"ui_cancel", "Stop here"]]
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_view)
	root.add_child(_view)
	root.move_child(_view, 0)


func begin(papers: Filing) -> void:
	filing = papers
	_over = -1.0
	_said_left = 0.0
	open()


func _unhandled_input(event: InputEvent) -> void:
	if not is_front() or _over >= 0.0:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_end("Enough for today")
	else:
		for choice: Array in [["move_left", "ui_left", 0], ["move_back", "ui_down", 1], ["move_right", "ui_right", 2]]:
			if event.is_action_pressed(choice[0]) or event.is_action_pressed(choice[1]):
				get_viewport().set_input_as_handled()
				put(choice[2])
				return


func put(drawer: int) -> void:
	if filing.is_over() or _over >= 0.0:
		return
	var belongs := filing.drawer_of(filing.papers[filing.at])
	_good = filing.put(drawer)
	AudioDirector.play_ui(&"cloth" if _good else &"ui_error")
	_said = "In its place" if _good else "That one belonged: %s" % Filing.DRAWERS[belongs].to_lower()
	_said_left = 1.2


func _end(text: String) -> void:
	_said = text
	_good = true
	_said_left = 2.0
	_over = 1.1
	AudioDirector.play_ui(&"ui_notify")


func _process(delta: float) -> void:
	if not visible or filing == null:
		return
	_said_left -= delta
	if _over >= 0.0:
		_over -= delta
		if _over < 0.0:
			_finish()
	elif is_front():
		filing.step(minf(delta, 0.1))
		if filing.is_over():
			_end("The lamp is wanted elsewhere" if filing.at < filing.papers.size() else "The pile is gone")
	_view.queue_redraw()


func _finish() -> void:
	await leave()
	finished.emit()


func _draw_view() -> void:
	if filing == null:
		return
	var size := _view.size
	_view.draw_rect(Rect2(Vector2.ZERO, size), Color(UiStyle.DEEP, 0.72))
	var card := Rect2(size.x * 0.5 - 480, size.y * 0.5 - 330, 960, 640)
	_view.draw_rect(card, Color(0.19, 0.13, 0.09))
	_view.draw_rect(Rect2(card.position, Vector2(card.size.x, 2)), UiStyle.TEAL)
	var corner := card.position + Vector2(36, 48)
	UiStyle.write(_view, UiStyle.label(), corner, "Archive of the Law Courts", 21, UiStyle.TEAL)
	var rules := filing.rule()
	UiStyle.write(_view, UiStyle.strong(), corner + Vector2(0, 40), rules[0], 27, UiStyle.INK)
	var stamp: Color = Filing.COLOURS[filing.odd][1]
	_view.draw_circle(corner + Vector2(11, 69), 10.0, stamp.lightened(0.15), true, -1.0, true)
	UiStyle.write(_view, UiStyle.strong(), corner + Vector2(32, 78), rules[1], 27, UiStyle.BUFF)
	UiStyle.write(_view, UiStyle.figures(), Vector2(card.end.x - 36, corner.y + 4), "%d s" % ceili(filing.left), 34, UiStyle.RUST if filing.left < 10.0 else UiStyle.INK, 1.0)
	# The pile, and the paper on top of it.
	var middle := Vector2(size.x * 0.5, card.position.y + 300)
	for i in mini(filing.papers.size() - filing.at, 5):
		var off := Vector2(5 - i * 3, 14 - i * 4)
		_view.draw_rect(Rect2(middle + off - Vector2(230, 105), Vector2(460, 210)), Color(0.86, 0.82, 0.72).darkened(0.22 - i * 0.03))
	if filing.at < filing.papers.size():
		var paper: Dictionary = filing.papers[filing.at]
		var sheet := Rect2(middle - Vector2(232, 108), Vector2(464, 212))
		var ink := Color(0.15, 0.13, 0.12)
		_view.draw_rect(sheet, Color(0.89, 0.85, 0.75))
		for k in 3:
			_view.draw_line(sheet.position + Vector2(30, 132 + k * 22), sheet.position + Vector2(300 - k * 34, 132 + k * 22), Color(ink, 0.22), 3.0)
		UiStyle.write(_view, UiStyle.body(), sheet.position + Vector2(30, 46), paper.title, 25, ink)
		UiStyle.write(_view, UiStyle.figures(), sheet.position + Vector2(30, 104), str(paper.year), 48, ink)
		var mark := sheet.position + Vector2(382, 148)
		var colour: Color = Filing.COLOURS[paper.stamp][1]
		_view.draw_arc(mark, 42, 0, TAU, 40, Color(colour, 0.85), 5.0, true)
		_view.draw_arc(mark, 33, 0, TAU, 40, Color(colour, 0.6), 2.0, true)
		UiStyle.write(_view, UiStyle.label(), mark + Vector2(0, 7), str(Filing.COLOURS[paper.stamp][0]).to_upper(), 17, Color(colour, 0.95), 0.5)
	# The drawers.
	var years := ["before %d" % filing.first, "%d to %d" % [filing.first, filing.second - 1], "from %d" % filing.second]
	for i in 3:
		var drawer := Rect2(card.position.x + 36 + i * 302, card.end.y - 186, 284, 96)
		_view.draw_rect(drawer, Color(0.33, 0.22, 0.13))
		_view.draw_rect(drawer.grow(-8), Color(0.26, 0.17, 0.10), false, 2.0)
		_view.draw_rect(Rect2(drawer.position + Vector2(112, 70), Vector2(60, 8)), Color(0.70, 0.54, 0.26))
		UiStyle.key_cap(_view, [&"move_left", &"move_back", &"move_right"][i], drawer.position + Vector2(18, 38), 32.0)
		UiStyle.write(_view, UiStyle.strong(), drawer.position + Vector2(66, 47), years[i], 25, UiStyle.INK)
	var below := Vector2(size.x * 0.5, card.end.y - 32)
	if _said_left > 0.0:
		UiStyle.write(_view, UiStyle.strong(), below, _said, 27, UiStyle.TEAL if _good else UiStyle.RUST, 0.5)
	else:
		UiStyle.write(_view, UiStyle.body(), below, "%d of %d filed. %d marks off the fine so far." % [filing.at, filing.papers.size(), filing.worked_off()], 23, UiStyle.DIM, 0.5)
