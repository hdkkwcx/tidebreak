class_name FineWork
extends Screen
## Something small that wants both hands: a lock, a safe's dial, the wires of an alarm, a clock to be set.
## The town goes on around her meanwhile, so a guard can walk up. She can let go at any time.

signal finished(done: bool)
signal noisy(how: String)  # "slip" or "snap", which others can hear

const LINES := {
	&"lock": ["Lift each pin until it catches, then let go.", "Let go when the pin turns pale."],
	&"dial": ["Turn slowly. The ticks grow heavier near the right number.", "Rest on it until it falls. Then the other way."],
	&"wires": ["Read the note. Cut one wire, only one."],
	&"clock": ["Set the hands."],
}

var kind := &""
var pins: PinLock
var dial: SafeDial
var box: AlarmBox
var hour := 0.0  # of the clock, 0 to 12
var target := 0.0
var picks := func() -> int: return 1  # what is left to work with, for a lock
var warning := func() -> String: return ""  # something she should know, such as eyes on her

var _title := ""
var _view := Control.new()
var _choice := 0
var _armed := false  # the button that opened this must be let go first
var _said := ""
var _said_left := 0.0
var _shake := 0.0
var _tick := 0.0
var _over := -1.0


func _init() -> void:
	super()
	stops_game = false
	hides_hud = false
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_view)
	root.add_child(_view)
	root.move_child(_view, 0)


func pick(title: String, lock: PinLock) -> void:
	pins = lock
	_begin(&"lock", title, [[&"ui_accept", "Hold to lift"], [&"ui_cancel", "Let go"]])


func turn(title: String, safe: SafeDial) -> void:
	dial = safe
	_begin(&"dial", title, [[[&"move_left", &"move_right"] as Array, "Turn"], [&"aim", "Slowly"], [&"ui_cancel", "Let go"]])


func cut(title: String, alarm: AlarmBox) -> void:
	box = alarm
	_choice = 0
	_begin(&"wires", title, [[[&"move_left", &"move_right"] as Array, "Choose"], [&"ui_accept", "Cut"], [&"ui_cancel", "Leave it"]])


func set_clock(title: String, shows: float, wanted: float) -> void:
	hour = shows
	target = wanted
	_begin(&"clock", title, [[[&"move_left", &"move_right"] as Array, "Turn the hands"], [&"ui_accept", "Let go"], [&"ui_cancel", "Leave it"]])


func _begin(what: StringName, title: String, with: Array[Array]) -> void:
	kind = what
	_title = title
	_armed = false
	_said_left = 0.0
	_shake = 0.0
	_over = -1.0
	hints = with.filter(func(hint: Array) -> bool: return not hint[0] is StringName or InputMap.has_action(hint[0]))
	open()


func stop(done := false) -> void:
	if not visible:
		return
	await leave()  # only then can something else be opened
	finished.emit(done)


func _unhandled_input(event: InputEvent) -> void:
	if not is_front() or _over >= 0.0:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		stop()
	elif kind == &"wires" and (event.is_action_pressed("ui_left") or event.is_action_pressed("move_left")):
		_choose(-1)
	elif kind == &"wires" and (event.is_action_pressed("ui_right") or event.is_action_pressed("move_right")):
		_choose(1)
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		if kind == &"wires" and _armed:
			set_meta(&"cut", Time.get_ticks_msec())
			_end(_choice == box.right, "Quiet" if _choice == box.right else "Not that one")
		elif kind == &"clock" and _armed:
			var off := absf(wrapf(hour - target, -6.0, 6.0))
			_end(off < 0.09, "Something gives behind the wall" if off < 0.09 else "It stays as it was")


func _choose(by: int) -> void:
	_choice = clampi(_choice + by, 0, box.wires.size() - 1)
	AudioDirector.play_ui(&"ui_move")


func _say(text: String) -> void:
	_said = text
	_said_left = 1.4


func _end(done: bool, text: String) -> void:
	_say(text)
	_over = 0.7
	set_meta(&"done", done)


func holding() -> bool:
	return Input.is_action_pressed("ui_accept") or Input.is_action_pressed("interact") or Input.is_action_pressed("fire")


func _process(delta: float) -> void:
	if not visible:
		return
	_said_left -= delta
	_shake = maxf(_shake - delta * 3.0, 0.0)
	if _over >= 0.0:
		_over -= delta
		if _over < 0.0:
			_over = 0.0
			stop(get_meta(&"done"))
			_over = -1.0
	elif is_front():
		if not _armed:
			_armed = not holding()
		else:
			advance(minf(delta, 0.05), holding(), Input.get_axis("move_left", "move_right") * (0.35 if Input.is_action_pressed("aim") or Input.is_action_pressed("crouch") else 1.0))
	_view.queue_redraw()


## One step of the work, with the button held or not and the stick turned so far. Tests call this too.
func advance(delta: float, held: bool, turned: float) -> void:
	match kind:
		&"lock": _lift(delta, held)
		&"dial": _turn(delta, turned)
		&"clock": hour = fposmod(hour + turned * absf(turned) * 1.4 * delta, 12.0)


func _lift(delta: float, held: bool) -> void:
	if held:
		_tick -= delta
		if _tick <= 0.0:
			_tick = lerpf(0.16, 0.045, pins.feel())
			AudioDirector.play_ui(&"pin_tick")
	match pins.step(delta, held):
		"set": AudioDirector.play_ui(&"pin_set")
		"open":
			AudioDirector.play_ui(&"pin_set")
			_end(true, "Open")
		"slip":
			AudioDirector.play_ui(&"dial_near")
			_shake = 0.6
			_armed = false
			_say("It drops")
			noisy.emit("slip")
		"snap":
			AudioDirector.play_ui(&"pick_snap")
			_shake = 1.0
			_armed = false
			noisy.emit("snap")
			_say("The pick breaks")
			if picks.call() <= 0:
				_end(false, "That was the last one")


func _turn(delta: float, turned: float) -> void:
	match dial.step(delta, turned):
		"tick": AudioDirector.play_ui(&"dial_tick")
		"near": AudioDirector.play_ui(&"dial_near")
		"heavy": AudioDirector.play_ui(&"dial_heavy")
		"lost":
			AudioDirector.play_ui(&"pick_snap")
			_shake = 0.7
			_say("The last number slips")
		"set":
			AudioDirector.play_ui(&"pin_set")
			_say("It falls into place")
		"open":
			AudioDirector.play_ui(&"pin_set")
			_end(true, "Open")


# ---- drawing ---------------------------------------------------------------------------------------------------------

func _draw_view() -> void:
	var size := _view.size
	var card := Rect2(size.x * 0.5 - 330, size.y * 0.5 - 40, 660, 380)
	card.position += Vector2(sin(_shake * 47.0), cos(_shake * 39.0)) * _shake * 6.0
	_view.draw_rect(card, Color(UiStyle.DEEP, 0.90))
	_view.draw_rect(Rect2(card.position, Vector2(card.size.x, 2)), UiStyle.TEAL)
	UiStyle.write(_view, UiStyle.label(), card.position + Vector2(30, 40), _title, 21, UiStyle.TEAL)
	var told: String = warning.call()
	if told != "":
		UiStyle.write(_view, UiStyle.strong(), card.position + Vector2(card.size.x - 30, 40), told, 22, UiStyle.RUST, 1.0)
	var middle := card.position + Vector2(card.size.x * 0.5, 190)
	match kind:
		&"lock": _draw_pins(middle)
		&"dial": _draw_dial(middle)
		&"wires": _draw_wires(middle)
		&"clock": _draw_clock(middle)
	var below := card.position + Vector2(card.size.x * 0.5, card.size.y - 26)
	if _said_left > 0.0:
		UiStyle.write(_view, UiStyle.strong(), below, _said, 27, UiStyle.INK, 0.5)
	else:
		var lines: Array = LINES[kind]
		UiStyle.write(_view, UiStyle.body(), below, lines[(0 if kind != &"dial" else mini(dial.at, 1)) if kind != &"lock" or pins.slips == 0 else 1], 22, UiStyle.DIM, 0.5)


func _draw_pins(middle: Vector2) -> void:
	var tall := 190.0
	var gap := 74.0
	var foot := middle.y + tall * 0.5
	var left := middle.x - gap * (pins.pins.size() - 1) * 0.5
	_view.draw_rect(Rect2(left - 52, foot - tall - 12, gap * (pins.pins.size() - 1) + 104, tall + 34), Color(0.30, 0.24, 0.13))
	for i in pins.pins.size():
		var x := left + i * gap
		_view.draw_rect(Rect2(x - 17, foot - tall, 34, tall), Color(0.05, 0.05, 0.05))
		var up := pins.pins[i] if i < pins.at else (pins.lift if i == pins.at else 0.0)
		var y := foot - 34 - up * (tall - 60)
		var good := i < pins.at
		var tint := UiStyle.TEAL if good else Color(0.72, 0.56, 0.26)
		if i == pins.at and pins.catches():
			tint = Color(1.0, 0.95, 0.78)
		var shiver := Vector2(sin(Time.get_ticks_msec() * 0.09) * 1.6 * pins.feel(), 0) if i == pins.at and pins.lift > 0.0 else Vector2.ZERO
		_view.draw_rect(Rect2(Vector2(x - 14, y) + shiver, Vector2(28, 34)), tint)
		_view.draw_line(Vector2(x, foot - tall), Vector2(x, y) + shiver, Color(0.5, 0.5, 0.48), 3.0)
	var at := left + mini(pins.at, pins.pins.size() - 1) * gap
	var tip := foot + 4 - (pins.lift * (tall - 60) if not pins.is_open() else 0.0)
	_view.draw_polyline(PackedVector2Array([Vector2(left - 130, foot + 14), Vector2(at - 26, foot + 14), Vector2(at, tip)]), Color(0.75, 0.77, 0.78), 5.0, true)
	UiStyle.write(_view, UiStyle.body(), Vector2(middle.x + 296, middle.y - 78), "Picks: %d" % picks.call(), 21, UiStyle.DIM, 1.0)


func _draw_dial(middle: Vector2) -> void:
	var r := 106.0
	_view.draw_circle(middle, r + 14, Color(0.14, 0.18, 0.18), true, -1.0, true)
	_view.draw_circle(middle, r, Color(0.08, 0.09, 0.09), true, -1.0, true)
	for i in SafeDial.MARKS:
		var a := TAU * (i - dial.turned) / SafeDial.MARKS - PI * 0.5
		var long := 18.0 if i % 10 == 0 else (12.0 if i % 5 == 0 else 7.0)
		var way := Vector2.from_angle(a)
		_view.draw_line(middle + way * (r - long), middle + way * r, UiStyle.INK, 2.0, true)
		if i % 10 == 0:
			UiStyle.write(_view, UiStyle.figures(), middle + way * (r - 34) + Vector2(0, 8), str(i), 20, UiStyle.INK, 0.5)
	_view.draw_circle(middle, 44, Color(0.70, 0.54, 0.26), true, -1.0, true)
	_view.draw_colored_polygon(PackedVector2Array([middle + Vector2(0, -r - 2), middle + Vector2(-9, -r - 20), middle + Vector2(9, -r - 20)]), UiStyle.RUST)
	for i in dial.numbers.size():
		_view.draw_circle(middle + Vector2(210 + i * 34, 0), 10.0, UiStyle.TEAL if i < dial.at else Color(UiStyle.INK, 0.25), true, -1.0, true)
	if not dial.is_open():
		UiStyle.write(_view, UiStyle.strong(), middle + Vector2(-244, 8), "Right" if dial.way() > 0.0 else "Left", 28, UiStyle.BUFF, 0.5)
		_view.draw_arc(middle, r + 26, -PI * 0.5, -PI * 0.5 + dial.rested / SafeDial.REST * TAU, 40, UiStyle.TEAL, 5.0, true)


func _draw_wires(middle: Vector2) -> void:
	var note := Rect2(middle.x - 296, middle.y - 118, 592, 66)
	_view.draw_rect(note, Color(0.86, 0.82, 0.72))
	_view.draw_multiline_string(UiStyle.body(), note.position + Vector2(18, 28), box.note, HORIZONTAL_ALIGNMENT_LEFT, 560, 22, -1, Color(0.15, 0.13, 0.12))
	for i in box.wires.size():
		var x := middle.x + (i - 2) * 112.0
		var tint: Color = AlarmBox.COLOURS[box.wires[i]][1]
		var here := i == _choice
		if here:
			_view.draw_rect(Rect2(x - 44, middle.y - 40, 88, 152), Color(UiStyle.TEAL, 0.25))
		_view.draw_line(Vector2(x, middle.y - 38), Vector2(x, middle.y + 76), Color(0, 0, 0, 0.6), 13.0)
		_view.draw_line(Vector2(x, middle.y - 38), Vector2(x, middle.y + 76), tint, 9.0)
		UiStyle.write(_view, UiStyle.strong(), Vector2(x, middle.y + 103), AlarmBox.COLOURS[box.wires[i]][0], 21, UiStyle.INK if here else UiStyle.DIM, 0.5)


func _draw_clock(middle: Vector2) -> void:
	var r := 110.0
	_view.draw_circle(middle, r + 9, Color(0.70, 0.54, 0.26), true, -1.0, true)
	_view.draw_circle(middle, r, Color(0.88, 0.84, 0.74), true, -1.0, true)
	for i in 60:
		var way := Vector2.from_angle(TAU * i / 60.0 - PI * 0.5)
		_view.draw_line(middle + way * (r - (15.0 if i % 5 == 0 else 6.0)), middle + way * (r - 3), Color(0.15, 0.12, 0.10), 3.0 if i % 5 == 0 else 1.5, true)
	for hand: Array in [[hour / 12.0, r * 0.55, 8.0], [fmod(hour, 1.0), r * 0.84, 4.0]]:
		_view.draw_line(middle, middle + Vector2.from_angle(float(hand[0]) * TAU - PI * 0.5) * float(hand[1]), Color(0.12, 0.10, 0.09), hand[2], true)
	UiStyle.write(_view, UiStyle.figures(), middle + Vector2(230, 12), Doors.clock(hour if hour >= 1.0 else hour + 12.0), 40, UiStyle.INK, 0.5)
