class_name TideScreen
extends Screen
## The table at the Basalt Room, seen from her chair. She pays as she goes: every hand is settled at once.

signal settled(by: int)  # marks won or lost with one hand
signal finished

const BACK := Color(0.16, 0.24, 0.27)
const FACE := Color(0.90, 0.86, 0.76)
const FELT := Color(0.09, 0.15, 0.15)

var table := SlackTide.new()
var purse := func() -> int: return 0
var tonight := func() -> int: return 0
var knows_habits := false

var _view := Control.new()
var _choice := 3
var _time := 0.0
var _spots: Array[Rect2] = []  # what can be pointed at, in the order of the choices


func _init() -> void:
	super()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.draw.connect(_draw_view)
	root.add_child(_view)
	root.move_child(_view, 0)


func play(stake: int) -> void:
	table.rng.randomize()
	hints = [[[&"move_left", &"move_right"] as Array, "Choose"], [&"ui_accept", "Do it"], [&"ui_cancel", "Get up"]]
	open()
	_deal(stake)


func _deal(stake: int) -> void:
	table.deal(stake)
	_choice = 3
	_time = 0.0
	AudioDirector.play_ui(&"card_deal")


## What she can do now, as [id, words].
func choices() -> Array:
	match table.step:
		SlackTide.Step.CHANGE:
			return [[0, "Change"], [1, "Change"], [2, "Change"], [-1, "Keep all three"]]
		SlackTide.Step.BET:
			var out: Array = [[&"leave", "Leave the hand"]]
			var can: bool = purse.call() >= table.stake * 2
			if not table.is_raised() or can:
				out.append([&"stay", "Stay, %d more" % table.to_stay() if table.is_raised() else "Stay"])
			if can:
				out.append([&"raise", "Raise to %d" % (table.stake * 2)])
			return out
	return [[&"up", "Get up"], [&"again", "Another hand"]] if may_go_on() else [[&"up", "Get up"]]


## Isaura closes the table for whoever has won enough, and nobody plays on credit.
func may_go_on() -> bool:
	return tonight.call() < SlackTide.MOST and purse.call() >= table.stake * 2


func choose(number: int) -> void:
	var all := choices()
	if number < 0 or number >= all.size():
		return
	var what: Variant = all[number][0]
	match table.step:
		SlackTide.Step.CHANGE:
			table.change(what)
			AudioDirector.play_ui(&"card_deal")
			_choice = 1
		SlackTide.Step.BET:
			table.bet(what)
			AudioDirector.play_ui(&"chips_down" if what != &"leave" else &"cloth")
			settled.emit(table.won - table.paid[0])
			_choice = 1 if may_go_on() else 0
		_:
			if what == &"again":
				_deal(table.stake)
			else:
				_get_up()
	_time = 0.0
	_view.queue_redraw()


func _get_up() -> void:
	if table.step != SlackTide.Step.SHOW:  # whoever gets up leaves the stake
		if table.step == SlackTide.Step.CHANGE:
			table.change(-1)
		table.bet(&"leave")
		settled.emit(-table.paid[0])
	finished.emit()
	leave()


func _unhandled_input(event: InputEvent) -> void:
	if not is_front():
		return
	if event is InputEventMouse:
		var at := _view.get_local_mouse_position()
		for i in _spots.size():
			if _spots[i].has_point(at):
				_choice = i
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _time > 0.25:
					get_viewport().set_input_as_handled()
					choose(i)
				return
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_get_up()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		if _time > 0.25:  # so that nobody bets by leaning on the button
			choose(_choice)
	else:
		var by := int(event.is_action_pressed("ui_right") or event.is_action_pressed("move_right")) - int(event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"))
		if by != 0:
			get_viewport().set_input_as_handled()
			_choice = posmod(_choice + by, choices().size())
			AudioDirector.play_ui(&"ui_move")


func _process(delta: float) -> void:
	if visible and not table.hands.is_empty():
		_time += delta
		_view.queue_redraw()


# ---- the table ----------------------------------------------------------------------------------------------------------

func _draw_view() -> void:
	if table.hands.is_empty():
		return
	var size := _view.size
	var middle := size * 0.5
	_view.draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.035, 0.045, 0.97))
	_oval(middle + Vector2(0, 8), Vector2(size.x * 0.46, size.y * 0.43), Color(0.17, 0.10, 0.06))
	_oval(middle, Vector2(size.x * 0.44, size.y * 0.40), FELT)
	_oval(middle, Vector2(size.x * 0.24, size.y * 0.21), Color(1, 1, 1, 0.025))
	_draw_tide(Vector2(middle.x, size.y * 0.41))
	for i in 3:
		_draw_other(i, Vector2(size.x * [0.2, 0.5, 0.8][i], size.y * [0.24, 0.12, 0.24][i]))
	_draw_hers(Vector2(middle.x, size.y * 0.66))
	UiStyle.write(_view, UiStyle.figures(), Vector2(70, size.y - 118), "%s marks" % UiStyle.grouped(purse.call()), 30, UiStyle.INK)
	var by: int = tonight.call()
	UiStyle.write(_view, UiStyle.body(), Vector2(70, size.y - 84), "Tonight %+d" % by if by != 0 else "The night is young", 22, UiStyle.TEAL if by > 0 else UiStyle.DIM)


func _oval(at: Vector2, half: Vector2, tint: Color) -> void:
	var points := PackedVector2Array()
	for i in 64:
		points.append(at + Vector2.from_angle(TAU * i / 64.0) * half)
	_view.draw_colored_polygon(points, tint)


func _draw_tide(at: Vector2) -> void:
	for i in 3:  # water, moving a little
		var line := PackedVector2Array()
		for k in 25:
			line.append(at + Vector2((k - 12) * 11.0, 48 + i * 11 + sin(k * 0.8 + i + Time.get_ticks_msec() * 0.0016) * 4.0))
		_view.draw_polyline(line, Color(UiStyle.TEAL, 0.65 - i * 0.18), 2.5, true)
	UiStyle.write(_view, UiStyle.body(), at + Vector2(0, -62), "The tide", 23, UiStyle.DIM, 0.5)
	UiStyle.write(_view, UiStyle.figures(), at + Vector2(0, 28), str(table.tide), 92, UiStyle.INK, 0.5)
	UiStyle.write(_view, UiStyle.body(), at + Vector2(0, 112), "%d in the middle" % table.pot(), 24, UiStyle.BUFF, 0.5)


func _card(at: Vector2, value: int, shown: bool, scale: float, marked := false) -> void:
	var half := Vector2(39, 56) * scale
	var area := Rect2(at - half, half * 2.0)
	_view.draw_rect(Rect2(area.position + Vector2(3, 5) * scale, area.size), Color(0, 0, 0, 0.35))
	_view.draw_rect(area, FACE if shown else BACK)
	if shown:
		UiStyle.write(_view, UiStyle.figures(), at + Vector2(0, 19 * scale), str(value), int(54 * scale), Color(0.13, 0.15, 0.17), 0.5)
		for i in value:  # as many strokes as it is worth, along the foot
			var x := area.position.x + area.size.x * (i + 1.0) / (value + 1.0)
			_view.draw_line(Vector2(x, area.end.y - 13 * scale), Vector2(x, area.end.y - 6 * scale), Color(0.62, 0.26, 0.16), 2.0)
	else:
		for i in 4:
			_view.draw_arc(area.position + Vector2(area.size.x * 0.5, area.size.y * (0.3 + i * 0.17)), 17 * scale, PI, TAU, 10, Color(1, 1, 1, 0.16), 2.0, true)
	if marked:
		_view.draw_rect(area.grow(5), UiStyle.RUST, false, 3.0)


func _draw_other(number: int, at: Vector2) -> void:
	var who := number + 1
	var other: Dictionary = SlackTide.OTHERS[number]
	var over := table.step == SlackTide.Step.SHOW
	var gone := table.left[who]
	UiStyle.write(_view, UiStyle.name_face(), at + Vector2(0, -46), other.name, 32, UiStyle.DIM if gone else UiStyle.INK, 0.5)
	for i in 3:
		_card(at + Vector2((i - 1) * 62, 14), table.hands[who][i], over and not gone, 0.68)
	var said: String = other.habit if knows_habits and table.step == SlackTide.Step.CHANGE else other.about
	var tint := UiStyle.DIM
	if table.step == SlackTide.Step.BET:
		said = "%s%s" % ["Raises, and " if table.raised[who] else "Stays, and ", other.tell if table.tells[number] else other.calm]
		tint = UiStyle.BUFF
	elif over:
		said = "Left the hand" if gone else ("%d, over" % table.sum(who) if table.gap(who) < 0 else "%d%s" % [table.sum(who), ", takes it" if table.winners.has(who) else ""])
		tint = UiStyle.RUST if table.winners.has(who) else UiStyle.DIM
	_paragraph(said, at + Vector2(0, 84), 330.0, 21, tint)


func _paragraph(text: String, at: Vector2, wide: float, size: int, tint: Color) -> void:
	_view.draw_multiline_string(UiStyle.body(), at - Vector2(wide * 0.5, 0), text, HORIZONTAL_ALIGNMENT_CENTER, wide, size, 3, tint)


func _draw_hers(at: Vector2) -> void:
	_spots.clear()
	var changing := table.step == SlackTide.Step.CHANGE
	for i in 3:
		var spot := at + Vector2((i - 1) * 104, -8.0 if changing and _choice == i else 0.0)
		_card(spot, table.hands[0][i], true, 1.12, changing and _choice == i)
		if changing:
			_spots.append(Rect2(spot - Vector2(46, 66), Vector2(92, 132)))
	var below := table.gap(0)
	var words := "%d, right on the tide" % table.sum(0) if below == 0 else ("%d, %d below" % [table.sum(0), below] if below > 0 else "%d, %d over" % [table.sum(0), -below])
	UiStyle.write(_view, UiStyle.strong(), at + Vector2(0, 106), words, 30, UiStyle.RUST if below < 0 else UiStyle.TEAL, 0.5)
	var row := at + Vector2(0, 168)
	if table.step == SlackTide.Step.SHOW:
		var by := table.won - table.paid[0]
		var told := "Yours, %d marks" % by if by > 0 else ("Your stake back" if by == 0 else ("It went out with the tide" if table.winners.is_empty() else "%d marks gone" % -by))
		if by > 0 and tonight.call() >= SlackTide.MOST:
			told += ". Isaura: That will do for tonight"
		UiStyle.write(_view, UiStyle.title(), row + Vector2(0, 4), told, 40, UiStyle.TEAL if by > 0 else UiStyle.BUFF, 0.5)
		row.y += 66
	var all := choices()
	var first := 3 if changing else 0
	for i in range(first, all.size()):
		var x := (i - first - (all.size() - first - 1) * 0.5) * 270.0
		var area := Rect2(row + Vector2(x - 124, -34), Vector2(248, 52))
		_spots.append(area)
		_view.draw_rect(area, Color(UiStyle.RUST, 0.9) if _choice == i else Color(1, 1, 1, 0.06))
		UiStyle.write(_view, UiStyle.strong(), area.get_center() + Vector2(0, 9), all[i][1], 25, UiStyle.INK, 0.5)
	if changing:
		UiStyle.write(_view, UiStyle.body(), row + Vector2(0, 58), "Change one card, or keep all three. Closest to the tide without going over takes it.", 21, UiStyle.DIM, 0.5)
