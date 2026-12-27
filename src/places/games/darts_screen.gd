class_name DartsScreen
extends Screen
## A game of darts, seen from the line: her hand wanders over the board, and the button lets go.

signal finished(rival: StringName, won: bool)

const HER_REACH := 1.25

var match_: Darts
var stake := 0

var _view := Control.new()
var _hand := Vector2(0, -0.2)
var _time := 0.0
var _sway := 0.1
var _wait := 0.0
var _said := ""
var _said_left := 0.0
var _ended := false


func _init() -> void:
	super()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.draw.connect(_draw_view)
	root.add_child(_view)
	root.move_child(_view, 0)


func play(rival: StringName, for_marks: int, sway: float) -> void:
	match_ = Darts.new()
	match_.rng.randomize()
	match_.rival = rival
	stake = for_marks
	_sway = sway
	_ended = false
	_wait = 0.4
	_said_left = 0.0
	_hand = Vector2(0, -0.2)
	hints = [[[&"move_forward", &"move_left", &"move_back", &"move_right"] as Array, "Aim"], [&"ui_accept", "Throw"], [&"ui_cancel", "Give up the stake"]]
	open()


## Where the dart would go if she let go now.
func aim() -> Vector2:
	return _hand + Darts.wander(_time, _sway)


func _unhandled_input(event: InputEvent) -> void:
	if not is_front():
		return
	if event is InputEventMouseMotion:
		_hand += (event as InputEventMouseMotion).relative * 0.0016
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_end(false)
		leave()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("fire") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		if match_.is_over():
			_end(match_.won())
			leave()
		elif match_.my_turn and _wait <= 0.0:
			_show(match_.throw_mine(aim()))


func _show(points: int) -> void:
	AudioDirector.play_ui(&"dart_hit" if points > 0 else &"ui_error")
	_said = {0: "Wall", 50: "The lamp!", 25: "Close by the lamp"}.get(points, str(points))
	_said_left = 1.2
	_wait = 0.55 if not match_.is_over() else 0.8
	if match_.is_over():
		set_hints([[&"ui_accept", "Settle up"]])


func _end(won: bool) -> void:
	if not _ended:
		_ended = true
		finished.emit(match_.rival, won and match_.is_over())


func _process(delta: float) -> void:
	if not visible or match_ == null:
		return
	_time += delta
	_wait -= delta
	_said_left -= delta
	if match_.my_turn:
		_hand += Input.get_vector("move_left", "move_right", "move_forward", "move_back") * delta * 0.7
		_hand = _hand.limit_length(HER_REACH)
	elif _wait <= 0.0 and not match_.is_over():
		_show(match_.throw_theirs())
		_wait = 0.9
	_view.queue_redraw()


func _draw_view() -> void:
	if match_ == null:
		return
	var size := _view.size
	_view.draw_rect(Rect2(Vector2.ZERO, size), Color(0.075, 0.05, 0.035, 0.96))
	for i in 9:
		_view.draw_rect(Rect2(i * size.x / 9.0, 0, size.x / 9.0 - 4.0, size.y), Color(0.24, 0.15, 0.09, 0.35 + 0.07 * (i * 5 % 3)))
	var middle := Vector2(size.x * 0.5, size.y * 0.48)
	var r := size.y * 0.36
	_view.draw_circle(middle, r * 1.24, Color(0.05, 0.045, 0.04), true, -1.0, true)
	for i in 12:
		var a := TAU * i / 12.0 - PI * 0.5
		var dark := i % 2 == 0
		_wedge(middle, r, a, 0.0, 1.0, Color(0.10, 0.17, 0.17) if dark else Color(0.86, 0.78, 0.60))
		for band: Vector2 in [Darts.TRIPLE, Darts.DOUBLE]:
			_wedge(middle, r, a, band.x, band.y, Color(0.72, 0.28, 0.16) if dark else Color(0.20, 0.48, 0.45))
		UiStyle.write(_view, UiStyle.strong(), middle + Vector2.from_angle(a) * r * 1.12 + Vector2(0, 11), str(Darts.VALUES[i]), 32, UiStyle.INK, 0.5)
	_view.draw_circle(middle, r * Darts.RING, Color(0.20, 0.48, 0.45), true, -1.0, true)
	_view.draw_circle(middle, r * Darts.LAMP, Color(1.0, 0.72, 0.30), true, -1.0, true)
	for i in match_.stuck.size():
		var at := middle + match_.stuck[i] * r
		var mine: bool = match_.my_turn == (match_.stuck.size() % 3 != 0) or match_.theirs.is_empty()
		var tint := UiStyle.RUST if mine else UiStyle.TEAL
		_view.draw_line(at, at + Vector2(16, 30), Color(0.75, 0.75, 0.72), 4.0, true)
		_view.draw_colored_polygon(PackedVector2Array([at + Vector2(14, 26), at + Vector2(32, 38), at + Vector2(27, 52), at + Vector2(12, 42)]), tint)
		_view.draw_circle(at, 3.5, UiStyle.INK, true, -1.0, true)
	if match_.my_turn and not match_.is_over():
		var at := middle + aim() * r
		_view.draw_circle(at, 17.0, UiStyle.INK, false, 2.5, true)
		_view.draw_circle(at, 3.0, UiStyle.RUST, true, -1.0, true)
	if _said_left > 0.0:
		UiStyle.write(_view, UiStyle.title(), middle + Vector2(0, r * 1.24 + 62), _said, 50, Color(UiStyle.INK, minf(_said_left * 2.0, 1.0)), 0.5)
	_tally(Vector2(90, 150), "Ines", match_.mine, match_.my_turn)
	_tally(Vector2(size.x - 390, 150), Darts.RIVALS[match_.rival].name, match_.theirs, not match_.my_turn)
	UiStyle.write(_view, UiStyle.body(), Vector2(90, 90), "%d marks each" % stake if stake > 0 else "For nothing", 25, UiStyle.BUFF)
	if match_.is_over():
		UiStyle.write(_view, UiStyle.title(), Vector2(size.x * 0.5, 74), "Yours" if match_.won() else "%s wins" % Darts.RIVALS[match_.rival].name, 58, UiStyle.TEAL if match_.won() else UiStyle.RUST, 0.5)


func _wedge(middle: Vector2, r: float, angle: float, inner: float, outer: float, tint: Color) -> void:
	var points := PackedVector2Array()
	for k in 5:
		points.append(middle + Vector2.from_angle(angle + (k / 4.0 - 0.5) * TAU / 12.0) * r * outer)
	if inner > 0.0:
		for k in 5:
			points.append(middle + Vector2.from_angle(angle + (0.5 - k / 4.0) * TAU / 12.0) * r * inner)
	else:
		points.append(middle)
	_view.draw_colored_polygon(points, tint)


func _tally(at: Vector2, name: String, thrown: Array[int], turn: bool) -> void:
	UiStyle.write(_view, UiStyle.name_face(), at, name, 46, UiStyle.INK if turn else UiStyle.DIM)
	UiStyle.write(_view, UiStyle.figures(), at + Vector2(0, 86), str(Darts.total(thrown)), 78, UiStyle.TEAL if turn else UiStyle.DIM)
	for i in Darts.ROUNDS:
		var three := thrown.slice(i * 3, i * 3 + 3)
		UiStyle.write(_view, UiStyle.figures(), at + Vector2(0, 142 + i * 40), "   ".join(three.map(func(p: int) -> String: return str(p))) if not three.is_empty() else "-", 30, Color(UiStyle.INK, 0.75))
