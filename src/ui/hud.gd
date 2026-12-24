class_name Hud
extends CanvasLayer
## Tidebreak's heads-up display, drawn like a harbour chart: a compass-ringed chart, a tide gauge for health,
## and a row of signal pennants for heat.

const INK := Color(0.93, 0.95, 0.9)
const SEA := Color(0.05, 0.15, 0.18, 0.86)
const LAND := Color(0.72, 0.78, 0.72, 0.9)
const TEAL := Color(0.3, 0.75, 0.71)
const RUST := Color(0.89, 0.42, 0.24)
const SHADE := Color(0.02, 0.05, 0.06, 0.55)

var graph: RoadGraph
var player: Player
var health: Health
var heat: Heat
var weapon: Weapon
var goal := ""
var goal_at := Vector3.INF
var money := 0

var _chart := Control.new()
var _gauges := Control.new()
var _subtitle := Label.new()
var _goal := Label.new()
var _subtitle_left := 0.0
var _shown_health := 1.0


func _ready() -> void:
	for panel: Control in [_chart, _gauges]:
		panel.set_anchors_preset(Control.PRESET_FULL_RECT)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(panel)
	_chart.draw.connect(_draw_chart)
	_gauges.draw.connect(_draw_gauges)
	for label: Label in [_subtitle, _goal]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", INK)
		label.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.06, 0.9))
		label.add_theme_constant_override("outline_size", 8)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(label)
	_subtitle.add_theme_font_size_override("font_size", 28)
	_goal.add_theme_font_size_override("font_size", 25)
	_subtitle.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_subtitle.offset_left = 480
	_subtitle.offset_right = -480
	_subtitle.offset_top = -150
	_subtitle.offset_bottom = -60
	_goal.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_goal.offset_left = 480
	_goal.offset_right = -480
	_goal.offset_top = 36
	Events.message.connect(say)
	Events.money_changed.connect(func(amount: int) -> void: money = amount)


func say(text: String, seconds := 4.0) -> void:
	_subtitle.text = text
	_subtitle_left = seconds


func _process(delta: float) -> void:
	_subtitle_left -= delta
	_subtitle.visible = _subtitle_left > 0.0
	_goal.text = goal
	if health:
		_shown_health = lerpf(_shown_health, health.current / health.maximum, 1.0 - exp(-9.0 * delta))
	_chart.queue_redraw()
	_gauges.queue_redraw()


func _draw_chart() -> void:
	if player == null:
		return
	var radius := 128.0
	var centre := Vector2(170, _chart.size.y - 178)
	var scale := 0.62 if player.car == null else 0.42  # pixels per metre
	var here := player.global_position
	var turn := player.rig.yaw
	_chart.draw_circle(centre, radius + 9.0, SHADE)
	_chart.draw_circle(centre, radius, SEA)
	if graph:
		for road in graph.roads:
			var width := maxf(road.lanes * road.lane_width * 2.0 * scale, 2.5)
			for i in range(1, road.points.size()):
				var a := _to_chart(road.points[i - 1], here, turn, scale)
				var b := _to_chart(road.points[i], here, turn, scale)
				var clipped := _clip(a, b, radius - 3.0)
				if clipped.size() == 2:
					_chart.draw_line(centre + clipped[0], centre + clipped[1], LAND, width, true)
	if heat and heat.level > 0:
		var at := _to_chart(heat.last_seen, here, turn, scale)
		var size := heat.search_radius() * scale
		for i in 40:  # dashed search boundary
			var angle := TAU * i / 40.0
			var p := at + Vector2.from_angle(angle) * size
			var q := at + Vector2.from_angle(angle + 0.09) * size
			if p.length() < radius - 3.0 and q.length() < radius - 3.0:
				_chart.draw_line(centre + p, centre + q, RUST, 3.0, true)
	if goal_at.is_finite():
		var mark := _to_chart(goal_at, here, turn, scale).limit_length(radius - 10.0)
		_diamond(_chart, centre + mark, 9.0, TEAL)
	_chart.draw_colored_polygon(PackedVector2Array([centre + Vector2(0, -11), centre + Vector2(7, 8), centre + Vector2(0, 4), centre + Vector2(-7, 8)]), INK)
	_chart.draw_arc(centre, radius, 0, TAU, 96, INK, 2.5, true)
	for i in 32:  # compass ring
		var way := Vector2.UP.rotated(TAU * i / 32.0 + turn)
		_chart.draw_line(centre + way * radius, centre + way * (radius + (9.0 if i % 8 == 0 else 5.0)), INK, 2.0, true)
	var north := centre + Vector2.UP.rotated(turn) * (radius + 20.0)
	_chart.draw_string(ThemeDB.fallback_font, north + Vector2(-6, 7), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)


## Chart position relative to the centre, with the view direction pointing up.
static func _to_chart(at: Vector3, here: Vector3, turn: float, scale: float) -> Vector2:
	return Vector2(at.x - here.x, at.z - here.z).rotated(turn) * scale


## The part of a segment inside a circle around the origin.
static func _clip(a: Vector2, b: Vector2, radius: float) -> PackedVector2Array:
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


func _draw_gauges() -> void:
	var font := ThemeDB.fallback_font
	var bottom := _gauges.size.y - 50.0
	# Tide gauge: the water level is health, the band beside it is armour.
	var gauge := Rect2(326, bottom - 256, 20, 256)
	_gauges.draw_rect(gauge.grow(4), SHADE)
	var level := gauge.size.y * clampf(_shown_health, 0.0, 1.0)
	_gauges.draw_rect(Rect2(gauge.position.x, gauge.end.y - level, gauge.size.x, level), RUST if _shown_health < 0.3 else TEAL)
	for i in 11:
		var y := gauge.end.y - gauge.size.y * i / 10.0
		_gauges.draw_line(Vector2(gauge.end.x, y), Vector2(gauge.end.x + (12 if i % 5 == 0 else 6), y), INK, 2.0)
	if health and health.armour > 0.0:
		var plate := gauge.size.y * clampf(health.armour / 100.0, 0.0, 1.0)
		_gauges.draw_rect(Rect2(gauge.position.x - 10, gauge.end.y - plate, 5, plate), INK)

	var right := _gauges.size.x - 48.0
	_text_right(font, Vector2(right, 66), "%s marks" % _grouped(money), 30, INK)
	if heat and heat.level > 0:
		# Pennants fade as the search cools.
		for i in 5:
			var x := right - 34.0 * (4 - i) - 28.0
			var flag := PackedVector2Array([Vector2(x, 88), Vector2(x + 28, 98), Vector2(x, 108)])
			var tint := RUST if i < heat.level else SHADE
			if i < heat.level:
				tint.a = lerpf(1.0, 0.35, heat.cooling())
			_gauges.draw_colored_polygon(flag, tint)
			_gauges.draw_line(Vector2(x, 84), Vector2(x, 124), INK, 2.0)
	if weapon and player and player.car == null:
		_text_right(font, Vector2(right, bottom - 34), weapon.title, 22, INK)
		if not weapon.is_melee():
			_text_right(font, Vector2(right, bottom), "%d / %d" % [weapon.loaded, weapon.reserve], 34, RUST if weapon.loaded == 0 else INK)
			var middle := _gauges.size * 0.5
			var gap := 5.0 + (weapon.spread + weapon.heat) * 420.0
			for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				_gauges.draw_line(middle + way * gap, middle + way * (gap + 8.0), INK, 2.0, true)
	if player and player.car:
		_text_right(font, Vector2(right, bottom), "%d" % roundi(absf(player.car.speed) * 3.6), 58, INK)
		_text_right(font, Vector2(right, bottom - 62), "km/h", 20, INK)


func _diamond(on: Control, at: Vector2, size: float, tint: Color) -> void:
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -size), at + Vector2(size, 0), at + Vector2(0, size), at + Vector2(-size, 0)]), tint)


func _text_right(font: Font, at: Vector2, text: String, size: int, tint: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_gauges.draw_string_outline(font, at - Vector2(width, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 7, Color(0.02, 0.05, 0.06, 0.85))
	_gauges.draw_string(font, at - Vector2(width, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint)


static func _grouped(amount: int) -> String:
	var digits := str(absi(amount))
	for i in range(digits.length() - 3, 0, -3):
		digits = digits.insert(i, " ")
	return ("-" if amount < 0 else "") + digits
