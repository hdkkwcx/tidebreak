class_name ArcadeScreen
extends Screen
## Standing at one of the two great machines: the game on its tube, the best scores beside it.

signal finished(id: StringName, score: int)

static var games :=  {&"skerry": Skerry, &"deadweight": Deadweight}
const HOW := {
	&"skerry": ["Bring the ferry through the rocks.", "Pale rocks lie deep at high water and cannot hurt you. Watch the gauge.", "Lamps are worth 25."],
	&"deadweight": ["Set the crates down so that the barge stays level.", "Big ones weigh more. Not more than five on top of each other.", "Three in the water, or too great a list, and it is over."],
}
const DARK := Color(0.015, 0.04, 0.05)
const GLASS := Color(0.55, 1.0, 0.92)

var id: StringName
var game: RefCounted
var best := 0
var may_go_again := func() -> bool: return true  # pays for another game

var _view := Control.new()
var _started := false
var _press := false
var _shake := 0.0
var _flash := ""
var _flash_left := 0.0
var _told := false


func _init() -> void:
	super()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.draw.connect(_draw_view)
	root.add_child(_view)
	root.move_child(_view, 0)


func play(which: StringName, best_so_far: int) -> void:
	id = which
	best = best_so_far
	_fresh()
	open()


func _fresh() -> void:
	game = games[id].new()
	_started = false
	_told = false
	_press = false
	_flash_left = 0.0
	hints = [[&"ui_accept", "Start"], [&"ui_cancel", "Leave"]]
	_hint_bar.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not is_front():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_tell()
		leave()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("interact") or event.is_action_pressed("fire"):
		get_viewport().set_input_as_handled()
		if not _started:
			_started = true
			AudioDirector.play_ui(&"arcade_start")
			set_hints([[[&"move_left", &"move_right"] as Array, "Steer"], [&"ui_cancel", "Give up"]] if id == &"skerry" else [[&"ui_accept", "Let go"], [&"ui_cancel", "Give up"]])
		elif game.over:
			if may_go_again.call():
				_fresh()
			else:
				AudioDirector.play_ui(&"ui_error")
		else:
			_press = true


func _tell() -> void:
	if _started and not _told:
		_told = true
		finished.emit(id, game.score)


func _process(delta: float) -> void:
	if not visible or game == null:
		return
	_shake = maxf(_shake - delta * 2.0, 0.0)
	_flash_left -= delta
	if _started and not game.over and is_front():
		var happened: String = game.step(minf(delta, 0.05), Input.get_axis("move_left", "move_right"), _press)
		_press = false
		match happened:
			"lamp", "set": AudioDirector.play_ui(&"arcade_good")
			"drop": AudioDirector.play_ui(&"ui_move")
			"knock", "splash":
				AudioDirector.play_ui(&"arcade_bad")
				_shake = 1.0
			"full":
				AudioDirector.play_ui(&"arcade_start")
				_flash = "Barge away"
				_flash_left = 1.6
			"sunk", "over":
				AudioDirector.play_ui(&"arcade_over")
				_shake = 1.0
				set_hints([[&"ui_accept", "Another go"], [&"ui_cancel", "Leave"]])
				_tell()
				best = maxi(best, game.score)
	_view.queue_redraw()


func _draw_view() -> void:
	if game == null:
		return
	_view.draw_rect(Rect2(Vector2.ZERO, _view.size), Color(0.02, 0.012, 0.03, 0.94))
	var tall := _view.size.y - 190.0
	var tube := Rect2(Vector2(_view.size.x * 0.5 - tall * 100.0 / 140.0 * 0.5, 60), Vector2(tall * 100.0 / 140.0, tall))
	tube.position += Vector2(sin(_shake * 40.0), cos(_shake * 33.0)) * _shake * 7.0
	_view.draw_rect(tube.grow(26), Color(0.09, 0.06, 0.11))
	_view.draw_rect(tube.grow(10), Color(0.0, 0.0, 0.0))
	_view.draw_rect(tube, DARK)
	if id == &"skerry":
		_draw_skerry(tube)
	else:
		_draw_deadweight(tube)
	for i in int(tube.size.y / 4.0):  # the lines of the tube
		_view.draw_rect(Rect2(tube.position.x, tube.position.y + i * 4.0, tube.size.x, 1.2), Color(0, 0, 0, 0.22))
	var left := tube.position.x - 380.0
	UiStyle.write(_view, UiStyle.title(), Vector2(left, 130), game.TITLE, 48 if id == &"skerry" else 38, GLASS)
	for i in HOW[id].size():
		_view.draw_multiline_string(UiStyle.body(), Vector2(left, 190 + i * 84), HOW[id][i], HORIZONTAL_ALIGNMENT_LEFT, 310, 23, -1, UiStyle.DIM)
	var right := tube.end.x + 60.0
	for row: Array in [[130, "Score", game.score], [240, "Your best", maxi(best, game.score)], [350, "Pim", game.TO_BEAT]]:
		UiStyle.write(_view, UiStyle.label(), Vector2(right, row[0]), row[1], 21, UiStyle.TEAL)
		UiStyle.write(_view, UiStyle.figures(), Vector2(right, row[0] + 48), UiStyle.grouped(row[2]), 46, UiStyle.INK)
	var middle := tube.get_center()
	if not _started:
		UiStyle.write(_view, UiStyle.title(), middle, game.TITLE, 74 if id == &"skerry" else 52, GLASS, 0.5)
		UiStyle.write(_view, UiStyle.strong(), middle + Vector2(0, 56), "Press to start", 26, Color(1.0, 0.75, 0.35, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)), 0.5)
	elif game.over:
		UiStyle.write(_view, UiStyle.title(), middle, "%s" % UiStyle.grouped(game.score), 90, GLASS, 0.5)
		UiStyle.write(_view, UiStyle.strong(), middle + Vector2(0, 50), "%d tickets" % game.tickets(game.score), 28, Color(1.0, 0.75, 0.35), 0.5)
	elif _flash_left > 0.0:
		UiStyle.write(_view, UiStyle.title(), middle, _flash, 60, Color(GLASS, minf(_flash_left, 1.0)), 0.5)


func _draw_skerry(tube: Rect2) -> void:
	var s := tube.size.x / Skerry.WIDE
	var at := func(p: Vector2) -> Vector2: return tube.position + p * s
	var sea := Color(0.03, 0.16, 0.21).lerp(Color(0.05, 0.24, 0.25), 0.5 + 0.5 * (game as Skerry).water())
	_view.draw_rect(tube, sea)
	var one := game as Skerry
	for i in 12:  # swell
		var y := fposmod(i * 12.0 + one.time * one.pace(), 144.0) - 2.0
		if y < Skerry.HIGH and y > 0.0:
			_view.draw_line(at.call(Vector2(4 + i * 37 % 60, y)), at.call(Vector2(16 + i * 37 % 60, y)), Color(GLASS, 0.14), 2.0)
	for rock in one.rocks:
		if rock.at.y < -2.0 or rock.at.y > Skerry.HIGH - 1.0:
			continue
		var ring := PackedVector2Array()
		for k in 7:
			var a: float = TAU * k / 7.0 + rock.r
			ring.append((at.call(rock.at + Vector2.from_angle(a) * rock.r * (0.82 + 0.18 * float((k * 3) % 4) / 3.0)) as Vector2).clamp(tube.position, tube.end))
		var deep: bool = rock.low and not one.low_rocks_show()
		_view.draw_colored_polygon(ring, Color(0.45, 0.62, 0.60, 0.22) if deep else (Color(0.62, 0.60, 0.42) if rock.low else Color(0.42, 0.47, 0.46)))
		if not deep:
			ring.append(ring[0])
			_view.draw_polyline(ring, Color(0.9, 1.0, 0.95, 0.75), 2.0)
	for lamp in one.lamps:
		if lamp.y > 0.0 and lamp.y < Skerry.HIGH:
			_view.draw_circle(at.call(lamp), s * 3.2, Color(1.0, 0.7, 0.25, 0.25))
			_view.draw_circle(at.call(lamp), s * 1.5, Color(1.0, 0.8, 0.4))
	if one.safe <= 0.0 or fmod(one.safe, 0.24) > 0.12:
		var hull := PackedVector2Array()
		for p: Vector2 in [Vector2(0, -7), Vector2(3.2, -3), Vector2(3.2, 5), Vector2(2, 6.5), Vector2(-2, 6.5), Vector2(-3.2, 5), Vector2(-3.2, -3)]:
			hull.append(at.call(Vector2(one.x, Skerry.FERRY_Y) + p))
		_view.draw_colored_polygon(hull, Color(0.93, 0.42, 0.25))
		_view.draw_rect(Rect2(at.call(Vector2(one.x - 1.9, Skerry.FERRY_Y - 1.5)), Vector2(3.8, 5.0) * s), Color(0.95, 0.92, 0.82))
	# The gauge: how high the water stands, and which way it is going.
	var gauge := Rect2(at.call(Vector2(93, 8)), Vector2(3.0, 40.0) * s)
	_view.draw_rect(gauge, Color(0, 0, 0, 0.5))
	var high := gauge.size.y * (0.5 + 0.5 * one.water())
	_view.draw_rect(Rect2(gauge.position + Vector2(0, gauge.size.y - high), Vector2(gauge.size.x, high)), GLASS if not one.low_rocks_show() else Color(1.0, 0.45, 0.3))
	_view.draw_line(gauge.position + Vector2(-6, gauge.size.y * 0.5), gauge.position + Vector2(gauge.size.x + 6, gauge.size.y * 0.5), UiStyle.INK, 2.0)
	for i in one.hulls:
		_view.draw_rect(Rect2(at.call(Vector2(5 + i * 6, 5)), Vector2(4, 2.4) * s), Color(0.93, 0.42, 0.25))


func _draw_deadweight(tube: Rect2) -> void:
	var one := game as Deadweight
	var s := tube.size.x / 106.0
	var middle := tube.position + Vector2(tube.size.x * 0.5, tube.size.y * 0.80)
	_view.draw_rect(tube, Color(0.09, 0.05, 0.07))
	for i in 5:
		_view.draw_rect(Rect2(tube.position.x, tube.position.y + tube.size.y * 0.5 * i / 5.0, tube.size.x, tube.size.y * 0.11), Color(0.5, 0.18, 0.10, 0.05 * (i + 1)))
	var rail := tube.position.y + 16.0 * s
	_view.draw_line(Vector2(tube.position.x, rail), Vector2(tube.end.x, rail), Color(0.75, 0.6, 0.35), 4.0)
	var hook := Vector2(middle.x + one.crane * s, rail)
	_view.draw_rect(Rect2(hook - Vector2(3, 1.5) * s, Vector2(6, 3) * s), Color(0.9, 0.7, 0.35))
	_view.draw_line(hook, hook + Vector2(0, 12.0 * s), UiStyle.INK, 2.0)
	if one.falling.is_empty() and not one.over:
		_crate(hook + Vector2(0, 12.0 * s), 0.0, Deadweight.half_of(one.weight), one.weight, s)
		var share := clampf(one.patience / 6.0, 0.0, 1.0)
		_view.draw_rect(Rect2(hook + Vector2(-5 * s, -5 * s), Vector2(10 * s * share, 1.2 * s)), GLASS if share > 0.35 else Color(1.0, 0.45, 0.3))
	elif not one.falling.is_empty():
		var t: float = 1.0 - one.falling.left / Deadweight.FALL
		var from := rail + 12.0 * s
		var to := middle.y - (one.layer_at(one.falling.x, one.falling.half) + 1) * Deadweight.TALL * s
		_crate(Vector2(middle.x + one.falling.x * s, lerpf(from, to, t * t)), 0.0, one.falling.half, one.falling.weight, s)
	var turn := one.tilt * deg_to_rad(16.0)
	_view.draw_set_transform(middle, turn)
	for crate in one.crates:
		_crate(Vector2(crate.x * s, -(crate.layer + 1) * Deadweight.TALL * s), 0.0, crate.half, crate.weight, s)
	_view.draw_colored_polygon(PackedVector2Array([Vector2(-48, 0) * s, Vector2(48, 0) * s, Vector2(42, 9) * s, Vector2(-42, 9) * s]), Color(0.45, 0.52, 0.52))
	_view.draw_line(Vector2(-48, 0) * s, Vector2(48, 0) * s, UiStyle.INK, 3.0)
	_view.draw_set_transform(Vector2.ZERO)
	var water := PackedVector2Array([Vector2(tube.position.x, tube.end.y)])
	for i in 25:
		water.append(Vector2(tube.position.x + tube.size.x * i / 24.0, middle.y + (5.5 + sin(one.time * 2.0 + i * 0.7) * 0.8) * s))
	water.append(tube.end)
	_view.draw_colored_polygon(water, Color(0.04, 0.22, 0.26, 0.86))
	# The level, and what has gone overboard.
	var level := Vector2(middle.x, tube.position.y + 6.0 * s)
	_view.draw_line(level - Vector2(18 * s, 0), level + Vector2(18 * s, 0), Color(UiStyle.INK, 0.5), 3.0)
	_view.draw_circle(level + Vector2(one.tilt * 18.0 * s, 0), 2.0 * s, GLASS if absf(one.tilt) < 0.6 else Color(1.0, 0.45, 0.3))
	UiStyle.write(_view, UiStyle.figures(), tube.position + Vector2(12, 34), "%d of %d" % [one.crates.size(), Deadweight.FULL], 24, UiStyle.INK)
	for i in 3:
		_view.draw_circle(Vector2(tube.end.x - 18 - i * 22, tube.position.y + 26), 7.0, Color(1.0, 0.45, 0.3) if i < one.strikes else Color(1, 1, 1, 0.2))


func _crate(top: Vector2, _turn: float, half: float, heavy: int, s: float) -> void:
	var box := Rect2(top + Vector2(-half, 0) * s, Vector2(half * 2.0, Deadweight.TALL) * s).grow(-1.0)
	var tint: Color = [Color.WHITE, Color(0.95, 0.78, 0.45), Color(0.36, 0.72, 0.66), Color(0.90, 0.38, 0.26)][heavy]
	_view.draw_rect(box, tint.darkened(0.25))
	_view.draw_rect(box, tint, false, 2.5)
	for i in heavy:
		_view.draw_circle(box.get_center() + Vector2((i - (heavy - 1) * 0.5) * 3.2 * s, 0), 0.8 * s, tint.lightened(0.5))
