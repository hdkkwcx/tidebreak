class_name PianoScreen
extends Screen
## The piano at the Pilot's Rest. Ten keys to play as she likes, and a song Halina's mother used to play, to be learnt
## a line at a time: listen, then play it back.

signal learnt
signal played(notes: int)

const KEYS := 10  # D to F, an octave and a third
const NAMES := ["D", "E", "F", "G", "A", "B", "C", "D", "E", "F"]
const SONG := [[0, 2, 4, 3], [2, 4, 7, 6, 4], [5, 4, 2, 3, 1, 0], [0, 2, 4, 7, 9, 8, 7, 4]]
const KEY_ROW := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]
const BEAT := 0.46

var line := -1  # of the song being learnt, or -1 while she plays as she likes
var knows := false

var _view := Control.new()
var _lit := PackedFloat32Array()
var _hand := 4
var _showing: Array = []
var _wait := 0.0
var _heard: Array[int] = []
var _notes := 0
var _words := ""


func _init() -> void:
	super()
	hides_hud = true
	_lit.resize(KEYS)
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.gui_input.connect(_on_click)
	_view.draw.connect(_draw_view)
	root.add_child(_view)
	root.move_child(_view, 0)


func play(known: bool) -> void:
	knows = known
	line = -1
	_notes = 0
	_showing = []
	_words = "Nobody minds. Play something." if known else "Halina: My mother had a song. I can hum it, if you can find it."
	hints = [[[&"ui_left", &"ui_right"] as Array, "Along the keys"], [&"ui_accept", "Play"], [&"interact", "Hum it"], [&"ui_cancel", "Get up"]]
	open()


func _unhandled_input(event: InputEvent) -> void:
	if not is_front():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		played.emit(_notes)
		leave()
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode in KEY_ROW:
		get_viewport().set_input_as_handled()
		strike(KEY_ROW.find((event as InputEventKey).physical_keycode))
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		_hand = maxi(_hand - 1, 0)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
		_hand = mini(_hand + 1, KEYS - 1)
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("jump"):
		get_viewport().set_input_as_handled()
		strike(_hand)
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		hum(maxi(line, 0))


func _on_click(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		for i in KEYS:
			if _key(i).has_point((event as InputEventMouseButton).position):
				strike(i)


## Halina hums a line, and the keys light up as it goes.
func hum(which: int) -> void:
	line = which
	_heard.clear()
	_showing = SONG[which].duplicate()
	_wait = 0.5
	_words = "Halina: Listen. Line %d of %d." % [which + 1, SONG.size()]


func strike(key: int) -> void:
	if not _showing.is_empty():
		return
	_sound(key)
	_notes += 1
	if line < 0:
		return
	_heard.append(key)
	var wanted: Array = SONG[line]
	if key != wanted[_heard.size() - 1]:
		_words = "Halina: Nearly. Once more, from the start of the line."
		_showing = wanted.duplicate()
		_wait = 1.1
		_heard.clear()
	elif _heard.size() == wanted.size():
		if line + 1 < SONG.size():
			hum(line + 1)
			_wait = 1.2
		else:
			line = -1
			_words = "Halina: That is it. That is all of it. Play it again some evening, when I am not looking."
			if not knows:
				knows = true
				learnt.emit()


func _sound(key: int) -> void:
	AudioDirector.play_ui(StringName("piano_%d" % (key + 1)))
	_lit[key] = 1.0


func _process(delta: float) -> void:
	if not visible:
		return
	for i in KEYS:
		_lit[i] = maxf(_lit[i] - delta * 2.4, 0.0)
	if not _showing.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			_sound(_showing.pop_front())
			_wait = BEAT
			if _showing.is_empty():
				_words = "Now you."
	_view.queue_redraw()


func _key(i: int) -> Rect2:
	var wide := minf(_view.size.x * 0.076, 130.0)
	return Rect2(_view.size.x * 0.5 + (i - KEYS * 0.5) * wide, _view.size.y * 0.40, wide - 5.0, _view.size.y * 0.40)


func _draw_view() -> void:
	_view.draw_rect(Rect2(Vector2.ZERO, _view.size), Color(0.045, 0.026, 0.018, 0.93))
	var whole := _key(0).merge(_key(KEYS - 1))
	_view.draw_rect(whole.grow(26), Color(0.16, 0.09, 0.06))
	_view.draw_rect(Rect2(whole.position - Vector2(26, 26), Vector2(whole.size.x + 52, 22)), Color(0.40, 0.12, 0.09))
	for i in KEYS:
		var key := _key(i)
		_view.draw_rect(key, Color(0.90, 0.87, 0.78).lerp(Color(1.0, 0.72, 0.34), _lit[i]))
		_view.draw_rect(Rect2(key.position + Vector2(0, key.size.y - 10), Vector2(key.size.x, 10)), Color(0, 0, 0, 0.16))
		UiStyle.write(_view, UiStyle.strong(), key.position + Vector2(key.size.x * 0.5, key.size.y - 54), NAMES[i], 30, Color(0.25, 0.20, 0.15), 0.5)
		if not UiStyle.pad:
			UiStyle.write(_view, UiStyle.figures(), key.position + Vector2(key.size.x * 0.5, key.size.y - 24), str((i + 1) % 10), 22, Color(0.25, 0.20, 0.15, 0.6), 0.5)
		if i == _hand:
			_view.draw_rect(key.grow(-3), UiStyle.TEAL, false, 4.0)
	for i in KEYS - 1:
		if NAMES[i] not in ["E", "B"]:
			var key := _key(i)
			_view.draw_rect(Rect2(key.end.x - key.size.x * 0.27, key.position.y, key.size.x * 0.56, key.size.y * 0.56), Color(0.05, 0.045, 0.04))
	UiStyle.write(_view, UiStyle.title(), Vector2(_view.size.x * 0.5, _view.size.y * 0.18), "The piano", 62, UiStyle.INK, 0.5)
	UiStyle.write(_view, UiStyle.body(), Vector2(_view.size.x * 0.5, _view.size.y * 0.27), _words, 27, UiStyle.INK, 0.5)
	if line >= 0:
		for i in SONG[line].size():
			var at := Vector2(_view.size.x * 0.5 + (i - SONG[line].size() * 0.5 + 0.5) * 30.0, _view.size.y * 0.32)
			_view.draw_circle(at, 7.0, UiStyle.TEAL if i < _heard.size() else Color(UiStyle.INK, 0.25), true, -1.0, true)
