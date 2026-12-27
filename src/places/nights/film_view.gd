class_name FilmView
extends Screen
## A film from her seat: the sheet, the dark, and the heads of the row in front.

signal finished(to_the_end: bool, seconds: float)

const ACTIONS: Array[StringName] = [&"ui_cancel", &"interact"]

var film := &""
var time := 0.0

var _reel := FilmReel.new()
var _view := Control.new()
var _since := 0.0
var _sound: AudioStreamPlayer3D


func _init() -> void:
	super()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.clip_contents = true
	_view.draw.connect(_draw_view)
	root.add_child(_view)
	root.move_child(_view, 0)


func run(which: StringName, from: float, ear: Vector3) -> void:
	film = which
	time = from
	_since = 0.0
	hints = [[&"ui_cancel", "Leave quietly"]]
	open()
	_sound = AudioDirector.play_record(FilmReel.FILMS[film].music, self, 30.0)
	if _sound:
		_sound.global_position = ear
		_sound.finished.connect(func() -> void: _sound.play())  # the piano starts again; films are longer than records


func _process(delta: float) -> void:
	if not visible or film == &"":
		return
	time += delta
	_since += delta
	_view.queue_redraw()
	if time >= FilmReel.LONG:
		_stop(true)


func _unhandled_input(event: InputEvent) -> void:
	if film != &"" and is_front() and ACTIONS.any(func(action: StringName) -> bool: return event.is_action_pressed(action)):
		get_viewport().set_input_as_handled()
		_stop(false)


func _stop(to_the_end: bool) -> void:
	film = &""
	if is_instance_valid(_sound):
		_sound.queue_free()
	await leave()
	finished.emit(to_the_end, _since)


func _draw_view() -> void:
	if film == &"":
		return
	var whole := _view.size
	_view.draw_rect(Rect2(Vector2.ZERO, whole), Color(0.012, 0.010, 0.012))
	var high := minf(whole.y * 0.80, whole.x * 0.86 * 9.0 / 16.0)
	var sheet := Rect2(whole.x * 0.5 - high * 8.0 / 9.0, whole.y * 0.055, high * 16.0 / 9.0, high)
	for i in 5:  # light spilling on the curtain
		_view.draw_rect(sheet.grow(high * (0.075 - i * 0.015)), Color(0.35, 0.12, 0.10, 0.05))
	_reel.paint(_view, sheet, film, time)
	_view.draw_rect(sheet, Color(0.02, 0.02, 0.02), false, 5.0)
	# What a film draws beside its sheet, a wave or a street, is covered again.
	var dark := Color(0.018, 0.012, 0.014)
	_view.draw_rect(Rect2(0, 0, whole.x, sheet.position.y), dark)
	_view.draw_rect(Rect2(0, sheet.end.y, whole.x, whole.y), dark)
	_view.draw_rect(Rect2(0, 0, sheet.position.x, whole.y), dark)
	_view.draw_rect(Rect2(sheet.end.x, 0, whole.x, whole.y), dark)
	var unit := whole.y / 9.0
	for i in 7:
		var x := whole.x * 0.5 + (i - 3.0) * unit * 2.35 + unit * 0.5
		var there := (i * 5 + film_number()) % 3 != 0
		_view.draw_rect(Rect2(x - unit * 0.95, whole.y - unit * 0.62, unit * 1.9, unit), Color(0.05, 0.018, 0.022))
		if there:
			var head := Vector2(x + sin(_since * 0.4 + i * 2.0) * unit * 0.05, whole.y - unit * 0.95)
			_view.draw_circle(head, unit * 0.36, Color(0.008, 0.006, 0.008), true, -1.0, true)
			_view.draw_circle(head + Vector2(0, unit * 0.95), unit * 0.75, Color(0.008, 0.006, 0.008), true, -1.0, true)
			if i % 3 == 1:
				_view.draw_rect(Rect2(head.x - unit * 0.52, head.y - unit * 0.22, unit * 1.04, unit * 0.09), Color(0.008, 0.006, 0.008))


func film_number() -> int:
	return maxi(FilmReel.ORDER.find(film), 0)
