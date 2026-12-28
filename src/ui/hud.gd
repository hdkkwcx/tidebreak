class_name Hud
extends CanvasLayer
## Tidebreak's heads-up display, drawn like a harbour chart: a compass-ringed chart, a tide staff for health,
## a hoist of signal pennants for heat and a sliding rule for speed.

const CHART_RADIUS := 128.0
const MARGIN := 48.0
const NOTE_TIME := 5.5
const CARD_TIME := 5.0
const DISTRICT_TIME := 5.0
const RADIO_TIME := 6.0

## Text height of spoken lines, from the settings.
static var subtitle_size := 28

var graph: RoadGraph
var map: WorldMap
var places: Dictionary[StringName, Transform3D] = {}
var player: Player
var health: Health
var heat: Heat
var weapon: Weapon
var goal := ""
var goal_at := Vector3.INF
var money := 0
var hour := 8.0
## The course drawn on the chart. Set by the interface, which steers it to the waypoint or the objective.
var course: Course
var waypoint := Vector3.INF
var delivery: Car  # her own car, on its way or waiting for her
var launches: Array[Car] = []  # the same on the water
var finds: Array[Vector3] = []  # letter boxes close by
var masts: Array[Vector3] = []  # radio masts close by that are silent
var masts_lit: Array[Vector3] = []  # and those that work
var rivals: Array[Car] = []  # in a race
var patrols: Array[Car] = []  # patrol cars out now, shown on the minimap while she is wanted
## Buttons worth pressing now: [action, what it does]. The interface refills this every frame.
var prompts: Array[Array] = []
## A button to keep pressed: {text, share: 0 to 1}. Empty when there is nothing to hold.
var hold := {}
## The race in hand: {place, of, time, best, lap, laps, big}. Empty when there is none.
var race := {}
var stops: Array[Vector3] = []  # further places a job can go on at, besides goal_at
## The shift she is working: {title, left: seconds, earned, tray: names}, or anything else against the clock, with `right`
## and `under` for its words, and `share` for a line that runs down. Empty when there is none.
var shift := {}
## Shown above the objective, such as the mission's title.
var kicker := ""

var _chart := ChartView.new()
var _gauges := Control.new()
var _speech := RichTextLabel.new()
var _subtitle_left := 0.0
var _shown_health := 1.0
var _shown_money := 0.0
var _money_change := 0
var _money_left := 0.0
var _hurts: Array[Dictionary] = []  # way: world direction toward the blow, left: seconds
var _mark_left := 0.0
var _mark_kill := false
var _reload_left := 0.0
var _reload_time := 1.0
var _district := ""
var _district_left := 0.0
var _radio := PackedStringArray(["", ""])
var _radio_left := 0.0
var _card := {}
var _card_left := 0.0
var _notes: Array[Dictionary] = []
var _hooked := false
var _time := 0.0


func _ready() -> void:
	_chart.radius = CHART_RADIUS
	_chart.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_chart.offset_left = 170 - CHART_RADIUS
	_chart.offset_right = 170 + CHART_RADIUS
	_chart.offset_top = -190 - CHART_RADIUS
	_chart.offset_bottom = -190 + CHART_RADIUS
	_gauges.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gauges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gauges)
	add_child(_chart)
	_chart.marks.draw.connect(_draw_chart)
	_gauges.draw.connect(_draw_gauges)
	_speech.bbcode_enabled = true
	_speech.fit_content = true
	_speech.scroll_active = false
	_speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speech.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_speech.offset_left = 500
	_speech.offset_right = -500
	_speech.offset_bottom = -64
	_speech.offset_top = -64
	_speech.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_speech.add_theme_font_override("normal_font", UiStyle.body())
	_speech.add_theme_font_override("bold_font", UiStyle.strong())
	_speech.add_theme_color_override("default_color", UiStyle.INK)
	_speech.add_theme_color_override("font_shadow_color", Color(UiStyle.DEEP, 0.8))
	_speech.add_theme_constant_override("shadow_offset_y", 2)
	add_child(_speech)
	_shown_money = money
	Events.message.connect(say)
	Events.money_changed.connect(_on_money)
	Events.district_entered.connect(func(id: StringName) -> void:
		_district = Places.district(id)
		_district_left = DISTRICT_TIME)
	AudioDirector.station_changed.connect(func(_id: StringName, title: String, piece: String) -> void:
		_radio = PackedStringArray([title if title != "" else "Radio off", piece])
		_radio_left = RADIO_TIME if title != "" else 2.0)


## Shows a spoken line or a short notice. "Name: words" gives the name its own colour.
func say(text: String, seconds := 4.0) -> void:
	for id in Story.jobs:
		if text == Story.jobs[id].title:
			announce("Story", text)
			return
	var parts := split_line(text)
	if parts[0] == "Paid":
		return  # the money counter and the closing card say so already
	_speech.clear()
	_speech.append_text("[center][font_size=%d]%s%s[/font_size][/center]" % [subtitle_size,
		"" if parts[0] == "" else "[b][color=#%s]%s[/color][/b]   " % [UiStyle.TEAL.to_html(false), parts[0]], parts[1].replace("[", "[lb]")])
	_subtitle_left = seconds


## A large title across the upper middle: a mission starting or ending.
func announce(over: String, title: String, under := "") -> void:
	_card = {"over": over, "title": title, "under": under}
	_card_left = CARD_TIME


## A small notice at the right, for messages, saves and the like.
func note(over: String, text: String) -> void:
	_notes.append({"over": over, "text": text, "left": NOTE_TIME})
	if _notes.size() > 3:
		_notes.pop_front()


## ["Speaker", "words"], with an empty speaker for plain text.
static func split_line(text: String) -> PackedStringArray:
	var at := text.find(": ")
	if at > 0 and at <= 18 and text[0] == text[0].to_upper() and not text.substr(0, at).contains("."):
		return PackedStringArray([text.substr(0, at), text.substr(at + 2)])
	return PackedStringArray(["", text])


## Takes an objective apart: its words, the timer or progress that follows them, and any buttons it asks for.
static func split_goal(text: String) -> Dictionary:
	var out := {"text": text, "extra": "", "prompts": []}
	var gap := text.find("   ")
	if gap >= 0:
		out.extra = text.substr(gap).strip_edges()
		out.text = text.substr(0, gap)
	if out.text.begins_with("Interact to "):
		var rest: String = out.text.trim_prefix("Interact to ")
		var second := rest.find(", or open the phone to ")
		if second >= 0:
			out.prompts.append([&"phone", _capital(rest.substr(second + 23))])
			rest = rest.substr(0, second)
		out.prompts.push_front([&"interact", _capital(rest)])
		out.text = ""
	return out


static func _capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


func _on_money(amount: int) -> void:
	_money_change = (_money_change if _money_left > 0.0 else 0) + amount - money
	money = amount
	_money_left = 3.5


func _hook() -> void:
	_hooked = true
	_chart.show_city(graph, map)
	if map is Atlas:
		(map as Atlas).grown.connect(func() -> void: _chart.show_grown(graph, map))
	player.shot.connect(_on_shot)
	if health:
		health.hurt.connect(func(info: DamageInfo) -> void:
			var way := info.attacker.global_position - player.global_position if is_instance_valid(info.attacker) and info.attacker != player else -info.direction
			if Vector2(way.x, way.z).length() > 0.05:
				_hurts.append({"way": way, "left": 1.3})
			if _hurts.size() > 6:
				_hurts.pop_front())


func _on_shot(traces: Array[Dictionary]) -> void:
	for trace in traces:
		if trace.hit and is_instance_valid(trace.collider) and trace.collider.has_method("take_damage"):
			var struck: Variant = trace.collider.get("health")
			_mark_left = 0.32
			_mark_kill = struck is Health and struck.dead
			if _mark_kill:
				return


func _process(delta: float) -> void:
	_time += delta
	_subtitle_left -= delta
	_money_left -= delta
	_mark_left -= delta
	_district_left -= delta
	_radio_left -= delta
	_card_left -= delta
	_speech.visible = _subtitle_left > 0.0
	for list: Array[Dictionary] in [_hurts, _notes]:
		for i in range(list.size() - 1, -1, -1):
			list[i].left -= delta
			if list[i].left <= 0.0:
				list.remove_at(i)
	if player and not _hooked:
		_hook()
	if health:
		_shown_health = lerpf(_shown_health, health.current / health.maximum, 1.0 - exp(-9.0 * delta))
	_shown_money = money if absf(_shown_money - money) < 1.0 else lerpf(_shown_money, money, 1.0 - exp(-8.0 * delta))
	if weapon and weapon.is_reloading():
		if _reload_left <= 0.0:
			_reload_time = weapon.reload_time
			_reload_left = _reload_time
		_reload_left = maxf(_reload_left - delta, 0.001)
	else:
		_reload_left = 0.0
	if player:
		var wanted := 0.62 if player.car == null else lerpf(0.5, 0.3, clampf(absf(player.car.speed) / 35.0, 0.0, 1.0))
		_chart.zoom = lerpf(_chart.zoom, wanted, 1.0 - exp(-2.5 * delta))
		_chart.middle_at = Vector2(player.global_position.x, player.global_position.z)
		_chart.turn = player.rig.yaw
		_chart.course = course
		_chart.refresh()
	_gauges.queue_redraw()


# ---- chart -----------------------------------------------------------------------------------------------------------

func _draw_chart() -> void:
	if player == null:
		return
	var on := _chart.marks
	var centre := on.size * 0.5
	var radius := CHART_RADIUS
	if heat and heat.level > 0:
		var at := _chart.to_view(heat.last_seen) - centre
		var size := heat.search_radius() * _chart.zoom
		for i in 48:  # dashed search boundary
			var angle := TAU * i / 48.0
			var part := clip(at + Vector2.from_angle(angle) * size, at + Vector2.from_angle(angle + 0.075) * size, radius - 3.0)
			if part.size() == 2:
				on.draw_line(centre + part[0], centre + part[1], UiStyle.RUST, 2.5, true)
	for id in places:
		var spot := _chart.to_view(places[id].origin) - centre
		if spot.length() < radius - 12.0:
			ChartMarks.draw(on, Places.mark(id), centre + spot, 7.5)
	for at in finds:
		var spot := _chart.to_view(at) - centre
		if spot.length() < radius - 12.0:
			ChartMarks.draw(on, &"letter", centre + spot, 7.5, UiStyle.BUFF)
	for at in masts + masts_lit:
		var spot := _chart.to_view(at) - centre
		if spot.length() < radius - 12.0:
			var works := at in masts_lit
			ChartMarks.draw(on, &"mast_lit" if works else &"mast", centre + spot, 7.5, UiStyle.INK if works else UiStyle.BUFF)
	if heat and heat.level > 0:
		_dots(on, centre, &"police", UiStyle.RUST)
		for car: Car in patrols + launches:
			if is_instance_valid(car) and _is_noticed(car):
				var spot := _chart.to_view(car.global_position) - centre
				if spot.length() < radius - 10.0:
					_car_mark(on, centre + spot, car, UiStyle.RUST)
	_dots(on, centre, &"guards", UiStyle.RUST)
	for car in rivals:
		if is_instance_valid(car) and not car.wrecked:
			var spot := _chart.to_view(car.global_position) - centre
			if spot.length() < radius - 10.0:
				_car_mark(on, centre + spot, car, UiStyle.BUFF)
	for at in stops:
		_stop_mark(on, centre + (_chart.to_view(at) - centre).limit_length(radius - 9.0), 7.0)
	if is_instance_valid(delivery):
		_car_mark(on, centre + (_chart.to_view(delivery.global_position) - centre).limit_length(radius - 10.0), delivery, UiStyle.BUFF)
	if waypoint.is_finite():
		var spot := (_chart.to_view(waypoint) - centre).limit_length(radius - 8.0)
		UiStyle.diamond(on, centre + spot, 9.0, UiStyle.DEEP)
		UiStyle.diamond(on, centre + spot, 7.0, UiStyle.BUFF)
	if goal_at.is_finite():
		var spot := (_chart.to_view(goal_at) - centre).limit_length(radius - 8.0)
		UiStyle.diamond(on, centre + spot, 12.0, UiStyle.DEEP)
		UiStyle.diamond(on, centre + spot, 9.0, UiStyle.TEAL)
		UiStyle.diamond(on, centre + spot, 3.5, UiStyle.DEEP)
	draw_boat(on, centre, _heading() + _chart.turn, 12.0)


## A hollow diamond: a place that will do as well as the full one.
static func _stop_mark(on: CanvasItem, at: Vector2, size: float) -> void:
	UiStyle.diamond(on, at, size + 2.0, UiStyle.DEEP)
	UiStyle.diamond(on, at, size, UiStyle.TEAL)
	UiStyle.diamond(on, at, size - 3.0, UiStyle.DEEP)


## A short bar pointing the way the car faces.
func _car_mark(on: Control, at: Vector2, car: Car, tint: Color) -> void:
	var ahead := Vector2.from_angle(Vector2(-car.global_basis.z.x, -car.global_basis.z.z).angle() + _chart.turn)
	on.draw_line(at - ahead * 8.0, at + ahead * 8.0, UiStyle.DEEP, 10.0)
	on.draw_line(at - ahead * 6.5, at + ahead * 6.5, tint, 7.0)


func _dots(on: Control, centre: Vector2, group: StringName, tint: Color) -> void:
	for node: Node3D in get_tree().get_nodes_in_group(group):
		var spot := _chart.to_view(node.global_position) - centre
		if spot.length() < CHART_RADIUS - 8.0 and _is_noticed(node) and not (node.get("health") is Health and node.get("health").dead):
			on.draw_circle(centre + spot, 5.5, UiStyle.DEEP, true, -1.0, true)
			on.draw_circle(centre + spot, 4.0, tint, true, -1.0, true)


func _heading() -> float:
	var facing := player.car.global_transform if player.car else player.global_transform
	return Vector2(-facing.basis.z.x, -facing.basis.z.z).angle() + PI * 0.5


## Ines on the chart: a hull seen from above, bow forward.
static func draw_boat(on: CanvasItem, at: Vector2, angle: float, size: float) -> void:
	var hull := PackedVector2Array()
	for p: Vector2 in [Vector2(0, -1.15), Vector2(0.42, -0.45), Vector2(0.52, 0.2), Vector2(0.4, 0.85), Vector2(-0.4, 0.85), Vector2(-0.52, 0.2), Vector2(-0.42, -0.45)]:
		hull.append(at + p.rotated(angle) * size)
	on.draw_colored_polygon(hull, UiStyle.INK)
	hull.append(hull[0])
	on.draw_polyline(hull, UiStyle.DEEP, 2.0, true)


## The part of a segment inside a circle around the origin.
static func clip(a: Vector2, b: Vector2, radius: float) -> PackedVector2Array:
	var d := b - a
	var qa := d.length_squared()
	if qa < 0.0001:
		return PackedVector2Array()
	var qb := 2.0 * a.dot(d)
	var root := qb * qb - 4.0 * qa * (a.length_squared() - radius * radius)
	if root <= 0.0:
		return PackedVector2Array()
	var t0 := maxf((-qb - sqrt(root)) / (2.0 * qa), 0.0)
	var t1 := minf((-qb + sqrt(root)) / (2.0 * qa), 1.0)
	return PackedVector2Array([a + d * t0, a + d * t1]) if t0 < t1 else PackedVector2Array()


# ---- everything else -------------------------------------------------------------------------------------------------

func _draw_gauges() -> void:
	if player:
		_draw_ring()
		_draw_staff()
	_draw_objective()
	_draw_purse()
	if player and player.car:
		_draw_speed()
	elif weapon and not (player and player.nozzle):
		_draw_weapon()
	_draw_centre()
	_draw_race()
	_draw_shift()
	_draw_prompts()
	_draw_hold()
	_draw_passing()
	if _speech.visible:
		var line := Rect2(_speech.position, _speech.size).grow_individual(0, 10, 0, 10)
		UiStyle.plate(_gauges, line, UiStyle.SHADE, 260, 260)


func _draw_ring() -> void:
	var centre := _chart.position + _chart.size * 0.5
	var turn := _chart.turn
	_gauges.draw_circle(centre, CHART_RADIUS + 21.0, Color(UiStyle.DEEP, 0.86), true, -1.0, true)
	for i in 72:  # degree ring, a stroke every five degrees
		var way := Vector2.UP.rotated(TAU * i / 72.0 + turn)
		var long := 10.0 if i % 18 == 0 else (7.0 if i % 6 == 0 else 3.5)
		if i != 0:
			_gauges.draw_line(centre + way * (CHART_RADIUS + 4.0), centre + way * (CHART_RADIUS + 4.0 + long), Color(UiStyle.INK, 0.85 if i % 6 == 0 else 0.45), 1.5, true)
	_gauges.draw_arc(centre, CHART_RADIUS + 1.5, 0, TAU, 128, UiStyle.INK, 1.5, true)
	_gauges.draw_arc(centre, CHART_RADIUS + 20.5, 0, TAU, 128, Color(UiStyle.INK, 0.5), 1.5, true)
	var north := centre + Vector2.UP.rotated(turn) * (CHART_RADIUS + 12.0)
	_gauges.draw_circle(north, 13.0, UiStyle.DEEP, true, -1.0, true)
	UiStyle.write(_gauges, UiStyle.strong(), north + Vector2(0, 7), "N", 20, UiStyle.TEAL, 0.5)
	var foot := Vector2(centre.x, _gauges.size.y - 14.0)
	UiStyle.write(_gauges, UiStyle.figures(), foot, "%s    tide %s" % [UiStyle.clock(hour), Tide.describe(hour)], 21, UiStyle.INK, 0.5, true)


## A tide staff beside the chart: the water level is health, the strip on its left is armour.
func _draw_staff() -> void:
	var bottom := _chart.position.y + _chart.size.y + 12.0
	var staff := Rect2(334, bottom - 268, 24, 268)
	_gauges.draw_rect(staff.grow(5), Color(UiStyle.DEEP, 0.86))
	var full := clampf(_shown_health, 0.0, 1.0)
	var low := full < 0.3
	var tint := UiStyle.RUST if low else UiStyle.TEAL
	if low:
		tint = tint.lerp(UiStyle.INK, 0.25 + 0.25 * sin(_time * 7.0))
	var top := staff.end.y - staff.size.y * full
	if full > 0.005:
		var water := PackedVector2Array([Vector2(staff.position.x, staff.end.y)])
		for i in 9:
			var x := staff.size.x * i / 8.0
			water.append(Vector2(staff.position.x + x, minf(top + sin(_time * 2.2 + x * 0.32) * 2.2, staff.end.y - 0.5)))
		water.append(staff.end)
		_gauges.draw_colored_polygon(water, Color(tint, 0.95))
	# The blocks of a harbour tide board, light against dark, so the level reads at a glance.
	for i in 10:
		var y := staff.end.y - staff.size.y * (i + 1) / 10.0
		var under := y >= top - 1.0
		var block := Rect2(staff.position.x + (0.0 if i % 2 == 0 else 12.0), y + 2.0, 12.0, staff.size.y / 10.0 - 4.0)
		_gauges.draw_rect(block, Color(UiStyle.DEEP, 0.28) if under else Color(UiStyle.INK, 0.13))
	_gauges.draw_rect(staff.grow(1), Color(UiStyle.INK, 0.8), false, 1.5)
	if health and health.armour > 0.0:
		var plate := staff.size.y * clampf(health.armour / 100.0, 0.0, 1.0)
		_gauges.draw_rect(Rect2(staff.end.x + 8, staff.end.y - staff.size.y, 7, staff.size.y), Color(UiStyle.DEEP, 0.7))
		_gauges.draw_rect(Rect2(staff.end.x + 8, staff.end.y - plate, 7, plate), UiStyle.BUFF)


func _draw_objective() -> void:
	var parts := split_goal(goal)
	if parts.text == "":
		return
	var font := UiStyle.body()
	var lines := _wrap(font, parts.text, 27, 520.0)
	var height := (80.0 if parts.extra != "" or goal_at.is_finite() else 46.0) + lines.size() * 34.0
	UiStyle.plate(_gauges, Rect2(0, 36, 680, height), UiStyle.SHADE, 0, 340)
	_gauges.draw_rect(Rect2(MARGIN - 20, 50, 4, height - 28), UiStyle.TEAL)
	UiStyle.write(_gauges, UiStyle.label(), Vector2(MARGIN, 70), kicker if kicker != "" else "Objective", 20, UiStyle.TEAL)
	var y := 104.0
	for line in lines:
		UiStyle.write(_gauges, font, Vector2(MARGIN, y), line, 27, UiStyle.INK)
		y += 34.0
	var x := MARGIN
	if parts.extra != "":
		var percent: bool = parts.extra.ends_with("%")
		if percent:
			var bar := Rect2(MARGIN, y - 20.0, 220, 7)
			_gauges.draw_rect(bar, Color(UiStyle.INK, 0.2))
			_gauges.draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(parts.extra) / 100.0, 7)), UiStyle.TEAL)
			x += 240.0
		else:
			var short: bool = parts.extra.length() <= 4 and parts.extra.begins_with("0:") and int(parts.extra.substr(2)) <= 20
			x += UiStyle.write(_gauges, UiStyle.figures(), Vector2(MARGIN, y), parts.extra, 34, UiStyle.RUST if short else UiStyle.INK) + 22.0
	if goal_at.is_finite() and player:
		var away := Course._flat(goal_at, player.global_position)
		if away > 12.0:
			UiStyle.write(_gauges, UiStyle.figures(), Vector2(x, y - 2.0), UiStyle.distance(away), 23, UiStyle.DIM)


static func _wrap(font: Font, text: String, size: int, width: float) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in text.split(" ", false):
		var longer := word if line == "" else line + " " + word
		if line != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			out.append(line)
			line = word
		else:
			line = longer
	if line != "":
		out.append(line)
	return out


func _draw_purse() -> void:
	var right := _gauges.size.x - MARGIN
	UiStyle.plate(_gauges, Rect2(right - 330, 36, 330 + MARGIN, 50), UiStyle.SHADE, 200, 0)
	var x := right - UiStyle.write(_gauges, UiStyle.body(), Vector2(right, 72), "marks", 22, UiStyle.DIM, 1.0) - 9.0
	x -= UiStyle.write(_gauges, UiStyle.figures(), Vector2(x, 72), UiStyle.grouped(roundi(_shown_money)), 36, UiStyle.INK, 1.0)
	if _money_left > 0.0 and _money_change != 0:
		var tint := UiStyle.TEAL if _money_change > 0 else UiStyle.BUFF
		UiStyle.write(_gauges, UiStyle.figures(), Vector2(x - 22, 72), ("+" if _money_change > 0 else "") + UiStyle.grouped(_money_change), 27, Color(tint, minf(_money_left, 1.0)), 1.0, true)
	var y := 96.0
	if heat and heat.level > 0:
		_draw_hoist(right)
		y = 176.0
	for entry in _notes:
		var shown := minf(minf(entry.left, 0.4), (NOTE_TIME - entry.left) * 3.0) / 0.4
		var lines := _wrap(UiStyle.body(), entry.text, 22, 350.0)
		var tall := 44.0 + lines.size() * 28.0
		var slide := (1.0 - clampf(shown, 0.0, 1.0)) * 40.0
		var area := Rect2(right - 390 + slide, y, 390, tall)
		_gauges.draw_rect(area, Color(UiStyle.SHEET, 0.88 * clampf(shown, 0.0, 1.0)))
		_gauges.draw_rect(Rect2(area.position, Vector2(4, tall)), Color(UiStyle.TEAL, clampf(shown, 0.0, 1.0)))
		UiStyle.write(_gauges, UiStyle.label(), area.position + Vector2(20, 27), entry.over, 20, Color(UiStyle.TEAL, clampf(shown, 0.0, 1.0)))
		for i in lines.size():
			UiStyle.write(_gauges, UiStyle.body(), area.position + Vector2(20, 57 + i * 28), lines[i], 22, Color(UiStyle.INK, clampf(shown, 0.0, 1.0)))
		y += tall + 10.0


## Signal pennants on a halyard, one for each level. They droop and fade as the search cools.
func _draw_hoist(right: float) -> void:
	var cooling := heat.cooling()
	var left := right - 5 * 42.0
	UiStyle.plate(_gauges, Rect2(left - 120, 90, 5 * 42.0 + 120 + MARGIN, 76), UiStyle.SHADE, 120, 0)
	_gauges.draw_line(Vector2(left - 6, 102), Vector2(right + 2, 102), Color(UiStyle.INK, 0.8), 2.0, true)
	for i in 5:
		var x := left + 42.0 * i
		var flown := i < heat.level
		var wave := sin(_time * 5.0 + i * 1.3) * 2.5 * (1.0 - cooling) if flown else 0.0
		var flag := PackedVector2Array([Vector2(x, 103), Vector2(x + 32, 103), Vector2(x + 25 + wave * 0.4, 119), Vector2(x + 16 + wave, 136), Vector2(x + 7 + wave * 0.4, 119)])
		if flown:
			_gauges.draw_colored_polygon(flag, Color(UiStyle.RUST, lerpf(1.0, 0.4, cooling)))
			_gauges.draw_line(Vector2(x + 4, 111), Vector2(x + 28, 111), Color(UiStyle.INK, lerpf(0.95, 0.4, cooling)), 4.0)
		else:
			flag.append(flag[0])
			_gauges.draw_polyline(flag, Color(UiStyle.INK, 0.35), 1.5, true)
	var state := "Constables have seen you" if heat.unseen_for < 1.2 else "Constables are searching"
	UiStyle.write(_gauges, UiStyle.body(), Vector2(right, 160), state, 20, UiStyle.INK, 1.0, true)


func _draw_weapon() -> void:
	var right := _gauges.size.x - MARGIN
	var bottom := _gauges.size.y - 52.0
	if weapon.is_melee():
		if weapon.id != &"fists":
			UiStyle.write(_gauges, UiStyle.name_face(), Vector2(right, bottom), weapon.title, 30, UiStyle.INK, 1.0, true)
		return
	UiStyle.plate(_gauges, Rect2(right - 360, bottom - 92, 360 + MARGIN, 112), UiStyle.SHADE, 220, 0)
	UiStyle.write(_gauges, UiStyle.name_face(), Vector2(right, bottom - 60), weapon.title, 28, UiStyle.INK, 1.0)
	var x := right - UiStyle.write(_gauges, UiStyle.figures(), Vector2(right, bottom - 8), str(weapon.reserve), 28, UiStyle.DIM, 1.0) - 14.0
	var low := weapon.loaded <= weapon.magazine / 4
	UiStyle.write(_gauges, UiStyle.figures(), Vector2(x, bottom - 8), str(weapon.loaded), 50, UiStyle.RUST if low else UiStyle.INK, 1.0)
	# One stroke for each round in the magazine, like a tally on a cargo manifest.
	var pitch := minf(9.0, 250.0 / weapon.magazine)
	var filled := weapon.loaded if _reload_left <= 0.0 else int(weapon.magazine * (1.0 - _reload_left / _reload_time))
	for i in weapon.magazine:
		var at := right - i * pitch
		var on := i < filled
		_gauges.draw_line(Vector2(at, bottom + 4), Vector2(at, bottom + 15), (UiStyle.DIM if _reload_left > 0.0 else (UiStyle.RUST if low else UiStyle.INK)) if on else Color(UiStyle.INK, 0.22), minf(pitch * 0.45, 3.5))


## A sliding rule: the scale moves past a fixed pointer.
func _draw_speed() -> void:
	var car := player.car
	var right := _gauges.size.x - MARGIN
	var bottom := _gauges.size.y - 52.0
	var pace := absf(car.speed) * 3.6
	var middle := right - 150.0
	UiStyle.plate(_gauges, Rect2(right - 420, bottom - 122, 420 + MARGIN, 150), UiStyle.SHADE, 200, 0)
	var number := UiStyle.write(_gauges, UiStyle.figures(), Vector2(middle, bottom - 48), str(roundi(pace)), 66, UiStyle.INK, 0.5)
	UiStyle.write(_gauges, UiStyle.body(), Vector2(middle + number * 0.5 + 10, bottom - 48), "km/h", 21, UiStyle.DIM)
	UiStyle.write(_gauges, UiStyle.figures(), Vector2(middle - number * 0.5 - 18, bottom - 48), "R" if car.is_reversing() else "" if car is Boat or car is Aircraft else str(car.gear), 27, UiStyle.TEAL, 1.0)
	var pixels := 3.4
	for v in range(maxi(int((pace - 45.0) / 5.0) * 5, 0), int(pace + 45.0) + 1, 5):
		var x := middle + (v - pace) * pixels
		var fade := 1.0 - smoothstep(90.0, 150.0, absf(x - middle))
		var major := v % 20 == 0
		_gauges.draw_line(Vector2(x, bottom - 26), Vector2(x, bottom - (8 if major else 17)), Color(UiStyle.INK, (0.95 if major else 0.55) * fade), 2.0)
		if major:
			UiStyle.write(_gauges, UiStyle.figures(), Vector2(x, bottom + 13), str(v), 20, Color(UiStyle.INK, fade * 0.9), 0.5)
	_gauges.draw_colored_polygon(PackedVector2Array([Vector2(middle, bottom - 20), Vector2(middle - 8, bottom - 36), Vector2(middle + 8, bottom - 36)]), UiStyle.TEAL)
	if car is Aircraft:
		_draw_height(car, right, bottom)
	if car is Aeroplane:
		_draw_lever(car, right, bottom)
	if car is Aircraft and (car as Aircraft).arms:
		_draw_arms((car as Aircraft).arms, right, bottom)
	var hull := clampf(car.health / car.spec.health, 0.0, 1.0)
	if hull < 0.98:
		var bar := Rect2(right - 300, bottom + 24, 300, 5)
		_gauges.draw_rect(bar, Color(UiStyle.INK, 0.2))
		_gauges.draw_rect(Rect2(bar.position, Vector2(300 * hull, 5)), UiStyle.RUST if hull < 0.38 else UiStyle.DIM)


## What the pods hold, over the speed, and where the gun points.
func _draw_arms(arms: CraftArms, right: float, bottom: float) -> void:
	UiStyle.plate(_gauges, Rect2(right - 460, bottom - 168, 320, 44), UiStyle.SHADE, 60, 60)
	var words := arms.shut if arms.shut != "" else "%d rockets   %d rounds" % [arms.rockets, arms.rounds]
	UiStyle.write(_gauges, UiStyle.body(), Vector2(right - 300, bottom - 138), words, 23, UiStyle.RUST if arms.shut != "" or arms.rockets + arms.rounds == 0 else UiStyle.INK, 0.5)
	var camera := get_viewport().get_camera_3d()
	if not arms.aim_point.is_finite() or camera == null or camera.is_position_behind(arms.aim_point):
		return
	var at := camera.unproject_position(arms.aim_point) * (_gauges.size / get_viewport().get_visible_rect().size)
	var tint := Color(UiStyle.RUST, 0.8) if arms.shut != "" else UiStyle.INK
	for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		_gauges.draw_line(at + way * 12.0, at + way * 24.0, Color(UiStyle.DEEP, 0.7), 4.0, true)
		_gauges.draw_line(at + way * 12.0, at + way * 24.0, tint, 2.0, true)
	_gauges.draw_circle(at, 2.2, tint, true, -1.0, true)


## Where the engine's lever stands, over the speed, and a word when the wings are about to let go.
func _draw_lever(plane: Aeroplane, right: float, bottom: float) -> void:
	var bar := Rect2(right - 300, bottom - 112, 230, 5)
	_gauges.draw_rect(bar, Color(UiStyle.INK, 0.2))
	_gauges.draw_rect(Rect2(bar.position, Vector2(bar.size.x * plane.power, 5)), UiStyle.TEAL)
	var x := bar.position.x + bar.size.x * plane.power
	_gauges.draw_rect(Rect2(x - 2.5, bar.position.y - 7, 5, 19), UiStyle.INK)
	if plane.near_stall > 0.5 and (plane.stalled or fmod(Time.get_ticks_msec() * 0.004, 1.0) < 0.65):
		UiStyle.plate(_gauges, Rect2(right - 420, bottom - 164, 280, 40), UiStyle.SHADE, 60, 60)
		UiStyle.write(_gauges, UiStyle.body(), Vector2(right - 280, bottom - 136), "Stalled: let go" if plane.stalled else "Too slow", 24, UiStyle.RUST, 0.5)


## A plumb line beside the speed: the weight sinks towards the ground as she does, and turns red near it when she drops fast.
func _draw_height(craft: Aircraft, right: float, bottom: float) -> void:
	var high := 210.0
	var x := right - 6.0
	var top := bottom - 150.0 - high
	var shown := clampf(sqrt(craft.clearance / 400.0), 0.0, 1.0)
	var y := top + high * (1.0 - shown)
	var fast := craft.linear_velocity.y < -7.0 and craft.clearance < 45.0
	UiStyle.plate(_gauges, Rect2(right - 150, top - 24, 150 + MARGIN, high + 44), UiStyle.SHADE, 90, 0)
	for metres: int in [0, 10, 50, 100, 200, 400]:
		var at := top + high * (1.0 - sqrt(metres / 400.0))
		_gauges.draw_line(Vector2(x - 16, at), Vector2(x, at), Color(UiStyle.INK, 0.45), 2.0)
	_gauges.draw_line(Vector2(x, y), Vector2(x, top + high), Color(UiStyle.INK, 0.25), 2.0)
	_gauges.draw_line(Vector2(x, top), Vector2(x, y), UiStyle.DIM, 2.0)
	_gauges.draw_colored_polygon(PackedVector2Array([Vector2(x - 8, y - 9), Vector2(x + 8, y - 9), Vector2(x, y + 9)]), UiStyle.RUST if fast else UiStyle.TEAL)
	UiStyle.write(_gauges, UiStyle.figures(), Vector2(x - 26, clampf(y + 9.0, top + 14.0, top + high)), "%d m" % roundi(craft.clearance), 27, UiStyle.RUST if fast else UiStyle.INK, 1.0)


func _draw_centre() -> void:
	var middle := _gauges.size * 0.5
	if player and player.car == null and weapon and (player.nozzle or not weapon.is_melee()):
		if player.aiming:
			var gap := 14.0 if player.nozzle else 6.0 + (weapon.spread + weapon.heat) * 420.0
			for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				_gauges.draw_line(middle + way * gap, middle + way * (gap + 9.0), Color(UiStyle.DEEP, 0.7), 4.0, true)
				_gauges.draw_line(middle + way * gap, middle + way * (gap + 9.0), UiStyle.INK, 2.0, true)
		_gauges.draw_circle(middle, 2.8, Color(UiStyle.DEEP, 0.7), true, -1.0, true)
		_gauges.draw_circle(middle, 1.7, UiStyle.INK, true, -1.0, true)
	if _mark_left > 0.0:  # a diamond closes on whatever was hit
		var part := clampf(_mark_left / 0.32, 0.0, 1.0)
		var size := lerpf(19.0, 27.0, part) + (6.0 if _mark_kill else 0.0)
		var tint := Color(UiStyle.RUST if _mark_kill else UiStyle.INK, minf(part * 2.0, 1.0))
		for quarter in 4:
			var a := Vector2.UP.rotated(quarter * PI * 0.5) * size
			var b := Vector2.UP.rotated((quarter + 1) * PI * 0.5) * size
			_gauges.draw_line(a.lerp(b, 0.28) + middle, a.lerp(b, 0.72) + middle, Color(UiStyle.DEEP, tint.a * 0.7), 5.0, true)
			_gauges.draw_line(a.lerp(b, 0.28) + middle, a.lerp(b, 0.72) + middle, tint, 2.5, true)
	for hurt in _hurts:  # a crescent swells on the side the blow came from
		var way := Vector2(hurt.way.x, hurt.way.z).rotated(player.rig.yaw if player else 0.0).angle()
		var alpha := clampf(hurt.left / 0.7, 0.0, 1.0)
		var shape := PackedVector2Array()
		for i in 17:
			shape.append(middle + Vector2.from_angle(way + lerpf(-0.42, 0.42, i / 16.0)) * 214.0)
		for i in range(15, 0, -1):
			var t := i / 16.0
			shape.append(middle + Vector2.from_angle(way + lerpf(-0.42, 0.42, t)) * (214.0 - 26.0 * sin(t * PI)))
		_gauges.draw_colored_polygon(shape, Color(UiStyle.RUST, 0.85 * alpha))
	_draw_watchers(middle)
	var camera := get_viewport().get_camera_3d() if goal_at.is_finite() and player else null
	if camera:
		var over := goal_at + Vector3.UP * 2.1
		var away := over.distance_to(camera.global_position)
		var at := camera.unproject_position(over)
		if away < 140.0 and not camera.is_position_behind(over) and _gauges.get_rect().grow(20.0).has_point(at):
			var tint := Color(UiStyle.TEAL, 1.0 - smoothstep(110.0, 140.0, away))
			UiStyle.diamond(_gauges, at, 13.0, Color(UiStyle.DEEP, 0.75 * tint.a))
			UiStyle.diamond(_gauges, at, 10.0, tint)
			UiStyle.diamond(_gauges, at, 4.0, Color(UiStyle.DEEP, tint.a))


## An arc for each guard who is noticing her, on his side of the view: it fills as he makes up his mind.
func _draw_watchers(middle: Vector2) -> void:
	if player == null:
		return
	for man: Node in get_tree().get_nodes_in_group("guards"):
		var sentry := man as Sentry
		if sentry == null or sentry.watch == Sentry.Watch.ALARM or sentry.notice < 0.03:
			continue
		var way := sentry.global_position - player.global_position
		var angle := Vector2(way.x, way.z).rotated(player.rig.yaw).angle()
		var tint := UiStyle.BUFF.lerp(UiStyle.RUST, smoothstep(0.4, 0.9, sentry.notice))
		var strong := smoothstep(0.0, 0.2, sentry.notice)
		_gauges.draw_arc(middle, 168.0, angle - 0.3, angle + 0.3, 24, Color(UiStyle.DEEP, 0.55 * strong), 13.0, true)
		_gauges.draw_arc(middle, 168.0, angle - 0.27, angle + 0.27, 24, Color(UiStyle.INK, 0.25 * strong), 6.0, true)
		_gauges.draw_arc(middle, 168.0, angle - 0.27 * sentry.notice, angle + 0.27 * sentry.notice, 24, Color(tint, strong), 7.0, true)


## Sirens carry about a street and a half; further off she has to see them, so hiding stays a guess.
func _is_noticed(who: Node3D) -> bool:
	var from := player.global_position
	if who.global_position.distance_to(from) < 55.0:
		return true
	var camera := get_viewport().get_camera_3d()
	return camera != null and who.global_position.distance_to(from) < 160.0 and camera.is_position_in_frustum(who.global_position + Vector3.UP)


## Top middle: her place, the lap and the clock, with her best time under it. The count at the start fills the middle.
func _draw_race() -> void:
	if race.is_empty():
		return
	var middle := _gauges.size.x * 0.5
	UiStyle.plate(_gauges, Rect2(middle - 330, 36, 660, 96), UiStyle.SHADE, 200, 200)
	var wide := UiStyle.write(_gauges, UiStyle.figures(), Vector2(middle - 118, 104), race.place, 62, UiStyle.INK, 0.5)
	UiStyle.write(_gauges, UiStyle.body(), Vector2(middle - 118 + wide * 0.5 + 10, 104), "of %d" % race.of, 24, UiStyle.DIM)
	UiStyle.write(_gauges, UiStyle.figures(), Vector2(middle + 52, 88), Races.time_text(race.time), 42, UiStyle.TEAL)
	var under := "Lap %d of %d" % [race.lap, race.laps] if race.laps > 1 else ""
	if race.best > 0.0:
		under += ("   " if under != "" else "") + "Best %s" % Races.time_text(race.best)
	UiStyle.write(_gauges, UiStyle.body(), Vector2(middle + 54, 118), under, 21, UiStyle.DIM)
	if race.big != "":
		UiStyle.write(_gauges, UiStyle.title(), Vector2(middle, _gauges.size.y * 0.42), race.big, 190, UiStyle.INK, 0.5, true)


func _draw_shift() -> void:
	if shift.is_empty():
		return
	var middle := _gauges.size.x * 0.5
	UiStyle.plate(_gauges, Rect2(middle - 330, 36, 660, 112), UiStyle.SHADE, 200, 200)
	UiStyle.write(_gauges, UiStyle.label(), Vector2(middle, 64), shift.title, 20, UiStyle.TEAL, 0.5)
	var timed: bool = shift.get("left", -1.0) >= 0.0
	if timed:
		UiStyle.write(_gauges, UiStyle.figures(), Vector2(middle - 20, 106), "%d:%02d" % [int(shift.left) / 60, int(shift.left) % 60], 40, UiStyle.INK if shift.left > 20.0 else UiStyle.RUST, 1.0)
	UiStyle.write(_gauges, UiStyle.figures(), Vector2(middle + (20 if timed else 0), 106), shift.get("right", "%d marks" % shift.get("earned", 0)), 32, UiStyle.BUFF, 0.0 if timed else 0.5)
	if shift.has("gauge"):  # how a passenger feels, or what is left of a load
		var share := clampf(shift.gauge, 0.0, 1.0)
		var bar := Rect2(middle - 90, 126, 180, 9)
		UiStyle.write(_gauges, UiStyle.body(), Vector2(bar.position.x - 14, 137), shift.gauge_name, 22, UiStyle.INK, 1.0)
		_gauges.draw_rect(bar, Color(UiStyle.INK, 0.2))
		_gauges.draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), UiStyle.TEAL if share > 0.65 else UiStyle.BUFF if share > 0.4 else UiStyle.RUST)
		UiStyle.write(_gauges, UiStyle.body(), Vector2(bar.end.x + 14, 137), shift.gauge_words, 22, UiStyle.DIM)
		return
	if shift.has("share"):  # of water left, a line along the foot of the plate
		_gauges.draw_rect(Rect2(middle - 200, 143, 400, 5), Color(UiStyle.INK, 0.22))
		_gauges.draw_rect(Rect2(middle - 200, 143, 400 * clampf(shift.share, 0.0, 1.0), 5), UiStyle.TEAL if shift.share > 0.25 else UiStyle.RUST)
	if shift.has("under"):
		UiStyle.write(_gauges, UiStyle.body(), Vector2(middle, 136), shift.under, 22, UiStyle.INK, 0.5)
		return
	UiStyle.write(_gauges, UiStyle.body(), Vector2(middle, 136), "Tray: " + ", ".join(shift.tray) if not shift.tray.is_empty() else "Tray empty", 22, UiStyle.INK if not shift.tray.is_empty() else UiStyle.DIM, 0.5)


func _draw_prompts() -> void:
	var wanted: Array = (split_goal(goal).prompts + prompts).filter(func(entry: Array) -> bool: return not entry.is_empty())  # a thing may be used up within the frame
	if wanted.is_empty():
		return
	var widths: Array[float] = []
	var total := -44.0
	for entry: Array in wanted:
		var type: Vector2 = UiStyle.body().get_string_size(entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 25)
		var cap := maxf(UiStyle.strong().get_string_size(UiStyle.cap_text(entry[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 17.0, 34.0) if entry[0] != &"" else -12.0  # words alone
		widths.append(type.x + cap + 12.0)
		total += widths[-1] + 44.0
	var y := _gauges.size.y * 0.775
	var x := (_gauges.size.x - total) * 0.5
	UiStyle.plate(_gauges, Rect2(x - 130, y - 28, total + 260, 56), UiStyle.SHADE, 130, 130)
	for i in wanted.size():
		var used := UiStyle.key_cap(_gauges, wanted[i][0], Vector2(x, y)) if wanted[i][0] != &"" else -12.0
		UiStyle.write(_gauges, UiStyle.body(), Vector2(x + used + 12, y + 9), wanted[i][1], 25, UiStyle.INK, 0.0, true)
		x += widths[i] + 44.0


## A button to keep pressed, with a bar that fills while it is. It stands above the ordinary prompts.
func _draw_hold() -> void:
	if hold.is_empty():
		return
	var words: String = hold.text
	var lead := UiStyle.body().get_string_size("Hold", HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x + 12.0
	var cap := maxf(UiStyle.strong().get_string_size(UiStyle.cap_text(&"interact"), HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 19.0, 38.0) + 14.0
	var total := lead + cap + UiStyle.body().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
	var y := _gauges.size.y * 0.69
	var x := (_gauges.size.x - total) * 0.5
	UiStyle.plate(_gauges, Rect2(x - 130, y - 34, total + 260, 86), UiStyle.SHADE, 130, 130)
	UiStyle.write(_gauges, UiStyle.body(), Vector2(x, y + 9), "Hold", 27, UiStyle.INK, 0.0, true)
	UiStyle.key_cap(_gauges, &"interact", Vector2(x + lead, y), 38.0)
	UiStyle.write(_gauges, UiStyle.body(), Vector2(x + lead + cap, y + 9), words, 27, UiStyle.INK, 0.0, true)
	var bar := Rect2((_gauges.size.x - 320.0) * 0.5, y + 32.0, 320, 9)
	_gauges.draw_rect(bar, Color(UiStyle.INK, 0.25))
	_gauges.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(hold.share, 0.0, 1.0), bar.size.y)), UiStyle.TEAL)


## Things that come and go: the district's name, the radio, and mission titles.
func _draw_passing() -> void:
	if _district_left > 0.0 and _district != "":
		var alpha := _fade(_district_left, DISTRICT_TIME)
		var base := Vector2(38, _chart.position.y - 52.0)
		var drawn := 1.0 - pow(1.0 - clampf((DISTRICT_TIME - _district_left) * 1.6, 0.0, 1.0), 3.0)
		UiStyle.plate(_gauges, Rect2(0, base.y - 54, 520, 80), Color(UiStyle.SHADE, UiStyle.SHADE.a * alpha), 0, 300)
		var width := UiStyle.write(_gauges, UiStyle.name_face(), base, _district, 48, Color(UiStyle.INK, alpha), 0.0, true)
		_gauges.draw_line(base + Vector2(2, 15), base + Vector2(2 + maxf(width, 230.0) * drawn, 15), Color(UiStyle.TEAL, alpha), 2.0)
	if _radio_left > 0.0 and player and player.car:
		var alpha := _fade(_radio_left, RADIO_TIME)
		var right := _gauges.size.x - MARGIN
		var y := _gauges.size.y - 226.0
		UiStyle.plate(_gauges, Rect2(right - 420, y - 40, 420 + MARGIN, 82), Color(UiStyle.SHADE, UiStyle.SHADE.a * alpha), 220, 0)
		UiStyle.write(_gauges, UiStyle.name_face(), Vector2(right, y), _radio[0], 32, Color(UiStyle.INK, alpha), 1.0)
		UiStyle.write(_gauges, UiStyle.body(), Vector2(right, y + 29), _radio[1], 21, Color(UiStyle.DIM, alpha), 1.0)
	if _card_left > 0.0:
		var alpha := _fade(_card_left, CARD_TIME)
		var middle := _gauges.size.x * 0.5
		var y := _gauges.size.y * 0.27
		var width := UiStyle.title().get_string_size(_card.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 76).x
		var half := maxf(width * 0.5 + 40.0, 260.0)
		UiStyle.plate(_gauges, Rect2(middle - half - 240, y - 112, half * 2 + 480, 180 if _card.under != "" else 142), Color(UiStyle.SHADE, 0.72 * alpha), 260, 260)
		UiStyle.write(_gauges, UiStyle.label(), Vector2(middle, y - 74), _card.over, 22, Color(UiStyle.TEAL, alpha), 0.5)
		UiStyle.write(_gauges, UiStyle.title(), Vector2(middle, y), _card.title, 76, Color(UiStyle.INK, alpha), 0.5)
		if _card.under != "":
			UiStyle.write(_gauges, UiStyle.body(), Vector2(middle, y + 46), _card.under, 26, Color(UiStyle.BUFF, alpha), 0.5)


static func _fade(left: float, whole: float) -> float:
	return clampf(minf(left / 0.8, (whole - left) / 0.35), 0.0, 1.0)
