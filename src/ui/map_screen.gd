class_name MapScreen
extends Screen
## The chart of Port Maren in full. Move it under the reticle, and Select sets a waypoint there.

const PAN := 900.0  # pixels a second
const NEAREST := 3.2
const SNAP := 26.0  # pixels within which the reticle takes hold of a mark
const FRAME := 46.0
const WATERS := {"Varga Basin": Vector2(40, 560), "Northshore Sound": Vector2(-240, -960), "Outer Roads": Vector2(120, 960)}

var game: Game

var _chart := ChartView.new()
var _over := Control.new()
var _aim := Vector2.ZERO  # world x and z under the reticle
var _zoom := 0.8
var _dragging := false
var _pointer := Vector2(-1, -1)  # the mouse, while it is what the player points with
var _pulse := 0.0
var _tram_courses: Dictionary[int, PackedVector2Array] = {}
var _bus_course := PackedVector2Array()


func _init() -> void:
	super()
	var sea := ColorRect.new()
	sea.color = UiStyle.DEEP
	sea.set_anchors_preset(Control.PRESET_FULL_RECT)
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sea)
	for layer: Control in [_chart, _over]:
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(layer)
	root.move_child(_hint_bar, -1)
	root.focus_mode = Control.FOCUS_ALL
	root.gui_input.connect(_on_gui_input)
	_chart.marks.draw.connect(_draw_marks)
	_over.draw.connect(_draw_over)
	hints = [[[&"map_wider", &"map_closer"], "Zoom"], [&"map_next", "Next place"], [&"ui_accept", "Waypoint"], [&"ui_cancel", "Close"]]


func open() -> void:
	_chart.show_city(game.graph, game.map)
	_chart.course = game.interface.course
	_aim = Vector2(game.player.global_position.x, game.player.global_position.z)
	_zoom = 0.95
	_pointer = Vector2(-1, -1)
	super()
	root.grab_focus()
	_place_chart()


func _place_chart() -> void:
	_chart.middle_at = _aim
	_chart.zoom = _zoom
	_chart.refresh()
	_over.queue_redraw()


## The least zoom shows the whole island.
func _furthest() -> float:
	var all := _bounds()
	return minf((root.size.y - FRAME * 2.0) / (all.size.y + 42.0), root.size.x / (all.size.x + 42.0))


## Of the ground as the chart has it: nothing but deep water where an island is not on it yet.
func _height(x: float, z: float) -> float:
	var atlas := game.map as Atlas
	if atlas and atlas.uncharted and atlas.uncharted.map.covers(x, z):
		return -34.0
	return game.map.height(x, z)


## Everything there is to see: the squares of all islands together.
func _bounds() -> Rect2:
	var all := Rect2(-1024, -1024, 2048, 2048)
	if game.map is Atlas:
		for region in (game.map as Atlas).charted():
			all = all.merge(Rect2(region.map.low, Vector2.ONE * region.map.extent()))
	return all


func _process(delta: float) -> void:
	if not visible:
		return
	_pulse += delta
	var move := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") + Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if move != Vector2.ZERO:
		_pointer = Vector2(-1, -1)
		_aim += move.limit_length(1.0) * PAN * delta / _zoom
	var closer := Input.get_axis("map_wider", "map_closer")
	if closer != 0.0:
		_zoom_by(exp(closer * 1.8 * delta), root.size * 0.5)
	var all := _bounds().grow(-24.0)
	_aim = _aim.clamp(all.position, all.end)
	_place_chart()


func _zoom_by(times: float, about: Vector2) -> void:
	var under := _chart.to_world(about)
	_zoom = clampf(_zoom * times, _furthest(), NEAREST)
	_chart.middle_at = _aim
	_chart.zoom = _zoom
	_aim += under - _chart.to_world(about)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_pointer = event.position
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_zoom_by(1.15, event.position)
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom_by(1.0 / 1.15, event.position)
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_dragging = false
				elif not _dragging:
					toggle_waypoint()
			MOUSE_BUTTON_RIGHT:
				if event.pressed:
					game.interface.clear_waypoint()
	elif event is InputEventMouseMotion:
		_pointer = event.position
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT and (_dragging or event.relative.length() > 2.0):
			_dragging = true
			_aim -= event.relative / _zoom


func _input(event: InputEvent) -> void:
	if not is_front():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("map"):
		get_viewport().set_input_as_handled()
		leave()
	elif event.is_action_pressed("map_next"):
		get_viewport().set_input_as_handled()
		next_place()
	elif event.is_action_pressed("ui_accept") and not event is InputEventMouse:
		get_viewport().set_input_as_handled()
		_pointer = Vector2(-1, -1)
		toggle_waypoint()


## Where the player points: the mouse if it moved last, otherwise the middle of the screen.
func _reticle() -> Vector2:
	return _pointer if _pointer.x >= 0.0 else root.size * 0.5


## Everything that can be picked: [id or empty, world position, title].
func targets() -> Array[Array]:
	var out: Array[Array] = []
	if game.hud.goal_at.is_finite():
		out.append([&"", game.hud.goal_at, _goal_title()])
	for at in game.hud.stops:
		out.append([&"", at, _goal_title()])
	for id in game.places:
		out.append([id, game.places[id].origin, Places.title(id)])
	for mast in game.masts.found():
		out.append([StringName("mast_%d" % mast[0]), mast[1], Masts.title(mast[0])])
	return out


func _goal_title() -> String:
	var story := game.director.offered()
	if game.director.mission:
		return game.director.mission.title
	return "Story: %s" % Story.jobs[story].title if story != &"" else "Job"


func _held() -> Array:
	var best := []
	var nearest := SNAP
	for target in targets():
		var away := _chart.to_view(target[1]).distance_to(_reticle())
		if away < nearest:
			nearest = away
			best = target
	return best


## Sets the waypoint at the reticle, or takes it away if it is already there.
func toggle_waypoint() -> void:
	var held := _held()
	var flat := _chart.to_world(_reticle())
	var at: Vector3 = held[1] if not held.is_empty() else Vector3(flat.x, 0.0, flat.y)
	var ui := game.interface
	if ui.waypoint.is_finite() and _chart.to_view(ui.waypoint).distance_to(_chart.to_view(at)) < SNAP:
		ui.clear_waypoint()
		AudioDirector.play_ui(&"ui_back")
	elif game.map and held.is_empty() and _height(at.x, at.z) < 0.0:
		AudioDirector.play_ui(&"ui_error")
	else:
		if game.map and held.is_empty():
			at.y = _height(at.x, at.z)
		ui.set_waypoint(at)


## Steps the reticle to the next mark, from west to east.
func next_place() -> void:
	var list := targets()
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[1].x < b[1].x)
	var chosen: Array = list[0]
	for target in list:
		if target[1].x > _aim.x + 0.5:
			chosen = target
			break
	_aim = Vector2(chosen[1].x, chosen[1].z)
	_pointer = Vector2(-1, -1)
	AudioDirector.play_ui(&"ui_move")


# ---- drawing ---------------------------------------------------------------------------------------------------------

func _draw_marks() -> void:
	var on := _chart.marks
	if game == null:
		return
	if game.map:
		_draw_trams(on)
		_draw_buses(on)
		_draw_soundings(on)
		_draw_waters(on)
	var size := clampf(13.0 * sqrt(_zoom), 9.0, 17.0)
	var held := _held()
	for id in game.places:
		var at := _chart.to_view(game.places[id].origin)
		if Rect2(Vector2.ZERO, on.size).grow(40).has_point(at):
			var on_it: bool = not held.is_empty() and held[0] == id
			ChartMarks.draw(on, Places.mark(id), at, size * (1.2 if on_it else 1.0), UiStyle.TEAL if on_it else UiStyle.INK)
	for mast in game.masts.found():
		var at := _chart.to_view(mast[1])
		if Rect2(Vector2.ZERO, on.size).grow(40).has_point(at):
			var on_it: bool = not held.is_empty() and held[0] == StringName("mast_%d" % mast[0])
			var works := game.masts.is_lit(mast[0])
			ChartMarks.draw(on, &"mast_lit" if works else &"mast", at, size * (1.2 if on_it else 1.0), UiStyle.TEAL if on_it else (UiStyle.INK if works else UiStyle.BUFF))
			if on_it:
				_lettered(on, UiStyle.body(), at + Vector2(size * 1.55 + 30.0, 8), Masts.title(mast[0]), 22, UiStyle.TEAL)
	_draw_titles(on, size, held)
	if game.interface.waypoint.is_finite():
		var at := _chart.to_view(game.interface.waypoint)
		UiStyle.diamond(on, at, 15.0, UiStyle.DEEP)
		UiStyle.diamond(on, at, 12.0, UiStyle.BUFF)
	for stop in game.hud.stops:
		Hud._stop_mark(on, _chart.to_view(stop), 9.0)
	if game.hud.goal_at.is_finite():
		var at := _chart.to_view(game.hud.goal_at)
		UiStyle.diamond(on, at, 18.0 + 3.0 * sin(_pulse * 3.0), Color(UiStyle.TEAL, 0.35))
		UiStyle.diamond(on, at, 14.0, UiStyle.DEEP)
		UiStyle.diamond(on, at, 11.0, UiStyle.TEAL)
		UiStyle.diamond(on, at, 4.0, UiStyle.DEEP)
	if game.heat.level > 0:
		var reach := game.heat.search_radius() * _zoom
		for i in 60:
			on.draw_arc(_chart.to_view(game.heat.last_seen), reach, TAU * i / 60.0, TAU * (i + 0.6) / 60.0, 3, UiStyle.RUST, 2.5, true)
	var player := game.player
	var facing := player.car.global_transform if player.car else player.global_transform
	Hud.draw_boat(on, _chart.to_view(player.global_position), Vector2(-facing.basis.z.x, -facing.basis.z.z).angle() + PI * 0.5, 15.0)


## The tram lines of the second island, or null.
func _tram_lines() -> TramLines:
	if game.map is Atlas:
		for region in (game.map as Atlas).charted():
			if region.map is SkelmarMap:
				return (region.map as SkelmarMap).trams
	return null


func _draw_trams(on: Control) -> void:
	var trams := _tram_lines()
	if trams == null or _zoom < 0.3:
		return
	if _tram_courses.is_empty():
		for number: int in trams.lines:
			var course := PackedVector2Array()
			var points := trams.lines[number].track.points
			for i in range(0, points.size(), 4):
				course.append(Vector2(points[i].x, points[i].z))
			course.append(course[0])
			_tram_courses[number] = course
	var zero := _chart.to_view(Vector3.ZERO)
	on.draw_set_transform(zero, 0.0, Vector2.ONE * _zoom)
	for number in _tram_courses:
		on.draw_polyline(_tram_courses[number], UiStyle.DEEP, 5.0 / _zoom)
	for number in _tram_courses:
		on.draw_polyline(_tram_courses[number], TramLines.COLOURS[number], 2.6 / _zoom)
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_stops(on, trams.stops.map(func(stop: TramLines.Stop) -> Array: return [stop.at.origin, stop.name]))


## Port Maren's bus ring.
func _draw_buses(on: Control) -> void:
	if game.buses == null or _zoom < 0.3:
		return
	var line := game.buses.line
	if _bus_course.is_empty():
		var points := line.track.points
		for i in range(0, points.size(), 4):
			_bus_course.append(Vector2(points[i].x, points[i].z))
		_bus_course.append(_bus_course[0])
	on.draw_set_transform(_chart.to_view(Vector3.ZERO), 0.0, Vector2.ONE * _zoom)
	on.draw_polyline(_bus_course, UiStyle.DEEP, 5.0 / _zoom)
	on.draw_polyline(_bus_course, BusLine.COLOUR, 2.6 / _zoom)
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_stops(on, line.stops.map(func(stop: BusLine.Stop) -> Array: return [stop.at.origin, stop.name]))


## A ring for every stop, with its name when one looks closely. `stops`: [place, name].
func _draw_stops(on: Control, stops: Array) -> void:
	if _zoom < 0.7:
		return
	var view := Rect2(Vector2.ZERO, on.size)
	var written: Dictionary[String, bool] = {}
	for stop: Array in stops:
		var at := _chart.to_view(stop[0])
		if not view.has_point(at):
			continue
		on.draw_circle(at, 5.5, UiStyle.DEEP, true, -1.0, true)
		on.draw_circle(at, 3.6, UiStyle.INK, true, -1.0, true)
		if _zoom > 1.3 and not written.has(stop[1]):
			written[stop[1]] = true  # platforms across the street from each other share a name
			_lettered(on, UiStyle.body(), at + Vector2(10, 6), stop[1], 17, Color(UiStyle.INK, 0.85))


## Names beside the marks, moved to another side where they would run into each other.
func _draw_titles(on: Control, size: float, held: Array) -> void:
	var taken: Array[Rect2] = []
	for id in game.places:
		taken.append(Rect2(_chart.to_view(game.places[id].origin), Vector2.ZERO).grow(size * 1.6))
	for id in game.places:
		var on_it: bool = not held.is_empty() and held[0] == id
		var at := _chart.to_view(game.places[id].origin)
		if (_zoom < 0.75 and not on_it) or not Rect2(Vector2.ZERO, on.size).has_point(at):
			continue
		var wide := UiStyle.body().get_string_size(Places.title(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var off := size * 1.55 + (30.0 if on_it else 8.0)
		for start: Vector2 in [Vector2(off, 8), Vector2(-off - wide, 8), Vector2(-wide * 0.5, off + 18), Vector2(-wide * 0.5, -off)]:
			var box := Rect2(at + start - Vector2(0, 20), Vector2(wide, 27))
			if on_it or not taken.any(func(other: Rect2) -> bool: return other.intersects(box)):
				taken.append(box)
				_lettered(on, UiStyle.body(), at + start, Places.title(id), 22, UiStyle.TEAL if on_it else UiStyle.INK)
				break


func _lettered(on: CanvasItem, font: Font, at: Vector2, text: String, size: int, tint: Color, align := 0.0) -> void:
	var start := at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * align, 0)
	on.draw_string_outline(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 7, Color(UiStyle.DEEP, 0.8 * tint.a))
	on.draw_string(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint)


## Depths in metres printed over the water, closer together the further one zooms in.
func _draw_soundings(on: Control) -> void:
	var step := 100.0
	while step * _zoom > 150.0:
		step *= 0.5
	while step * _zoom < 75.0:
		step *= 2.0
	var low := _chart.to_world(Vector2.ZERO)
	var high := _chart.to_world(on.size)
	for row in range(floori(low.y / step), ceili(high.y / step) + 1):
		for column in range(floori(low.x / step), ceili(high.x / step) + 1):
			var at := Vector2(column + (0.5 if posmod(row, 2) == 1 else 0.0), row) * step
			if absf(at.x) > 1010.0 or absf(at.y) > 1010.0:
				continue
			var depth := -_height(at.x, at.y)
			if depth > 0.8:
				UiStyle.write(on, UiStyle.figures(), _chart.to_view(Vector3(at.x, 0, at.y)), str(roundi(depth)) if depth >= 10.0 else "%.1f" % depth, 18, Color(0.62, 0.82, 0.8, 0.42), 0.5)


func _draw_waters(on: Control) -> void:
	var size := int(clampf(34.0 * sqrt(_zoom), 26.0, 54.0))
	for id in Places.LETTERING:
		var lies_on := 0 if Places.LETTERING[id].x < 1500.0 else 1 if id != &"sollen" else 2
		if lies_on > 0 and not (game.map is Atlas and (game.map as Atlas).charted().size() > lies_on):
			continue
		var at: Vector2 = Places.LETTERING[id]
		_lettered(on, UiStyle.name_face(), _chart.to_view(Vector3(at.x, 0, at.y)), Places.district(id), size + 6, Color(UiStyle.INK, 0.92), 0.5)
	for name: String in WATERS:
		var at: Vector2 = WATERS[name]
		UiStyle.write(on, UiStyle.name_face(), _chart.to_view(Vector3(at.x, 0, at.y)), name, size, Color(0.55, 0.8, 0.78, 0.75), 0.5)


func _draw_over() -> void:
	if game == null:
		return
	_draw_border()
	_draw_heading()
	_draw_legend()
	var at := _reticle()
	var held := _held()
	var grip := 15.0 if held.is_empty() else 27.0
	for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		_over.draw_line(at + way * grip, at + way * (grip + 15.0), UiStyle.DEEP, 5.0, true)
		_over.draw_line(at + way * grip, at + way * (grip + 15.0), UiStyle.BUFF, 2.5, true)


## The chart's frame, with a scale of alternating strokes, a stroke for each hundred metres.
func _draw_border() -> void:
	var area := Rect2(Vector2.ZERO, _over.size)
	for strip: Rect2 in [Rect2(0, 0, area.size.x, FRAME), Rect2(0, area.size.y - 64, area.size.x, 64), Rect2(0, 0, FRAME, area.size.y), Rect2(area.size.x - FRAME, 0, FRAME, area.size.y)]:
		_over.draw_rect(strip, UiStyle.DEEP)
	var inner := Rect2(FRAME, FRAME, area.size.x - FRAME * 2.0, area.size.y - FRAME - 64.0)
	_over.draw_rect(inner, UiStyle.INK, false, 1.5)
	_over.draw_rect(inner.grow(9), UiStyle.INK, false, 1.5)
	var low := _chart.to_world(inner.position)
	var high := _chart.to_world(inner.end)
	for hundred in range(floori(low.x / 100.0), ceili(high.x / 100.0)):
		var from := clampf(_chart.to_view(Vector3(hundred * 100.0, 0, 0)).x, inner.position.x, inner.end.x)
		var to := clampf(_chart.to_view(Vector3(hundred * 100.0 + 100.0, 0, 0)).x, inner.position.x, inner.end.x)
		if posmod(hundred, 2) == 0:
			_over.draw_rect(Rect2(from, inner.position.y - 7, to - from, 5), UiStyle.INK)
			_over.draw_rect(Rect2(from, inner.end.y + 2, to - from, 5), UiStyle.INK)
	for hundred in range(floori(low.y / 100.0), ceili(high.y / 100.0)):
		var from := clampf(_chart.to_view(Vector3(0, 0, hundred * 100.0)).y, inner.position.y, inner.end.y)
		var to := clampf(_chart.to_view(Vector3(0, 0, hundred * 100.0 + 100.0)).y, inner.position.y, inner.end.y)
		if posmod(hundred, 2) == 0:
			_over.draw_rect(Rect2(inner.position.x - 7, from, 5, to - from), UiStyle.INK)
			_over.draw_rect(Rect2(inner.end.x + 2, from, 5, to - from), UiStyle.INK)


## Upper left: the chart's title, and what lies under the reticle.
func _draw_heading() -> void:
	var box := Rect2(FRAME + 22, FRAME + 22, 500, 214)
	_over.draw_rect(box, Color(UiStyle.SHEET, 0.9))
	_over.draw_rect(box, UiStyle.RULE, false, 1.0)
	var x := box.position.x + 24.0
	UiStyle.write(_over, UiStyle.title(), Vector2(x, box.position.y + 52), "Port Maren & Skelmar" if game.map and game.map.regions.size() > 1 else "Port Maren", 42, UiStyle.INK)
	UiStyle.write(_over, UiStyle.name_face(), Vector2(x, box.position.y + 82), "and its approaches; depths in metres", 21, UiStyle.DIM)
	_over.draw_line(Vector2(x, box.position.y + 100), Vector2(box.end.x - 24, box.position.y + 100), UiStyle.RULE, 1.0)
	var under := _chart.to_world(_reticle())
	var here := Vector3(under.x, 0, under.y)
	var held := _held()
	var name := "Open water"
	var detail := ""
	if game.map:
		var height := _height(under.x, under.y)
		detail = "%.1f m deep" % -height if height < 0.0 else "%d m above the sea" % roundi(height)
		if height >= 0.0:
			name = Places.district(game.map.district_at(here))
	if not held.is_empty():
		name = held[2]
	UiStyle.write(_over, UiStyle.strong(), Vector2(x, box.position.y + 136), name, 28, UiStyle.INK)
	UiStyle.write(_over, UiStyle.body(), Vector2(x, box.position.y + 164), detail, 22, UiStyle.DIM)
	var course := game.interface.course
	var way := "Waypoint" if game.interface.waypoint.is_finite() else "Objective"
	var road := "%s by road: %s" % [way, UiStyle.distance(course.left())] if course.is_set() else "%s in a straight line" % UiStyle.distance(Course._flat(here, game.player.global_position))
	if course.is_set() or here.distance_to(game.player.global_position) > 20.0:
		UiStyle.write(_over, UiStyle.body(), Vector2(x, box.position.y + 194), road, 22, course.tint if course.is_set() else UiStyle.DIM)


## The kinds of marks in view: [mark, words, tint].
func _kinds() -> Array[Array]:
	var kinds: Array[Array] = []
	var view := Rect2(Vector2.ZERO, _over.size).grow_individual(-FRAME, -FRAME, -FRAME, -64.0)
	for id in game.places:
		# One row for all that are marked with a plain dot: their names stand beside them.
		var row := [Places.mark(id), "Other place" if Places.mark(id) == &"dot" else Places.TITLES[id][2], UiStyle.INK]
		if not kinds.has(row) and view.has_point(_chart.to_view(game.places[id].origin)):
			kinds.append(row)
	for mast in game.masts.found():
		var row := [&"mast_lit", "Radio mast", UiStyle.INK] if game.masts.is_lit(mast[0]) else [&"mast", "Silent mast", UiStyle.BUFF]
		if not kinds.has(row) and view.has_point(_chart.to_view(mast[1])):
			kinds.append(row)
	return kinds


## Only what is in view, in as many columns as it takes to stay on the screen.
func _draw_legend() -> void:
	const ROW := 34.0
	const WIDE := 246.0
	var kinds := _kinds()
	var trams := _tram_lines()
	var above := 176.0 + (ROW if trams else 0.0) + (ROW if game.buses else 0.0)  # what comes before the marks
	var room := _over.size.y - FRAME - 64.0 - 44.0 - above - 46.0
	var columns := maxi(ceili(kinds.size() * ROW / room), 1)
	if kinds.size() > 12:
		columns = maxi(columns, 2)
	var rows := ceili(kinds.size() / float(columns))
	var box := Rect2(0, FRAME + 22, columns * WIDE + 22.0, above + rows * ROW + 46.0)
	box.position.x = _over.size.x - FRAME - 22 - box.size.x
	_over.draw_rect(box, Color(UiStyle.SHEET, 0.9))
	_over.draw_rect(box, UiStyle.RULE, false, 1.0)
	var x := box.position.x + 38.0
	var y := box.position.y + 34.0
	UiStyle.write(_over, UiStyle.label(), Vector2(box.position.x + 22, y + 4), "Key to the chart", 20, UiStyle.TEAL)
	y += 36.0
	Hud.draw_boat(_over, Vector2(x, y), 0.0, 11.0)
	UiStyle.write(_over, UiStyle.body(), Vector2(x + 28, y + 8), "Ines", 22, UiStyle.INK)
	y += ROW
	UiStyle.diamond(_over, Vector2(x, y), 9.0, UiStyle.TEAL)
	UiStyle.write(_over, UiStyle.body(), Vector2(x + 28, y + 8), "Job or objective", 22, UiStyle.INK)
	y += ROW
	UiStyle.diamond(_over, Vector2(x, y), 9.0, UiStyle.BUFF)
	UiStyle.write(_over, UiStyle.body(), Vector2(x + 28, y + 8), "Waypoint", 22, UiStyle.INK)
	y += 38.0
	if trams:
		var part := 0
		for number: int in trams.lines:
			_over.draw_line(Vector2(x - 12, y - 4 + part * 8), Vector2(x + 12, y - 4 + part * 8), TramLines.COLOURS[number], 3.0)
			part += 1
		UiStyle.write(_over, UiStyle.body(), Vector2(x + 28, y + 8), "Trams 1 and 2", 22, UiStyle.INK)
		y += ROW
	if game.buses:
		_over.draw_line(Vector2(x - 12, y), Vector2(x + 12, y), BusLine.COLOUR, 3.0)
		UiStyle.write(_over, UiStyle.body(), Vector2(x + 28, y + 8), "Bus %d, %s" % [BusLine.NUMBER, BusLine.NAME], 22, UiStyle.INK)
		y += ROW
	for i in kinds.size():
		var at := Vector2(x + i / rows * WIDE, y + i % rows * ROW)
		ChartMarks.draw(_over, kinds[i][0], at, 8.5, kinds[i][2])
		UiStyle.write(_over, UiStyle.body(), at + Vector2(28, 8), kinds[i][1], 22, UiStyle.INK)
	y += rows * ROW
	y += 12.0
	# Scale bar: whichever round length fits.
	var metres := 1000.0
	for option: float in [500.0, 200.0, 100.0, 50.0]:
		if metres * _zoom > 210.0:
			metres = option
	var long := metres * _zoom
	var left := box.position.x + 22.0
	for i in 4:
		_over.draw_rect(Rect2(left + long * i / 4.0, y + 8, long / 4.0, 6), UiStyle.INK if i % 2 == 0 else UiStyle.DEEP)
	_over.draw_rect(Rect2(left, y + 8, long, 6), UiStyle.INK, false, 1.0)
	UiStyle.write(_over, UiStyle.figures(), Vector2(left, y + 2), "%d m" % metres, 20, UiStyle.DIM)
