class_name FilmReel
extends RefCounted
## The four films of Lamplight Cinema, drawn as they run: silhouettes, painted skies and title cards, on a sheet of 16 by 9
## units with y downwards. A film is a row of shots: [seconds, what is drawn, words on a card or empty].
## Each has a hint in it that is true in Port Maren.

const LONG := 118.0  # seconds
const ORDER: Array[StringName] = [&"keeper", &"clock", &"door", &"island"]
const FILMS := {
	&"keeper": {"title": "The Keeper's Arithmetic", "detail": "A lamp, a lonely house, and a sum that comes out.", "music": &"rain_on_slate", "tint": Color(1.0, 0.86, 0.66)},
	&"clock": {"title": "Twenty Past Four", "detail": "A farce about a clock. Nobody in it is ever on time.", "music": &"ferry_at_noon", "tint": Color(0.94, 0.94, 0.82)},
	&"door": {"title": "The Door with No Name", "detail": "Hats, rain, and three cards. Not for children, says the poster. It is.", "music": &"half_past_two", "tint": Color(0.72, 0.84, 1.0)},
	&"island": {"title": "East of Everything", "detail": "Two people and a boat go where the chart stops.", "music": &"sodium_lamps", "tint": Color(0.78, 1.0, 0.90)},
}

var film: StringName
var _on: CanvasItem
var _t := 0.0  # seconds into the shot
var _tint := Color.WHITE
var _scale := 1.0
var _origin := Vector2.ZERO


static func title(id: StringName) -> String:
	return FILMS[id].title


func shots() -> Array:
	match film:
		&"keeper": return [
			[6.0, _title, ""], [14.0, _light_at_night, ""], [6.0, _card, "Every night she lit the lamp.\nEvery morning she wrote it down."],
			[14.0, _writing, ""], [6.0, _card, "Wind. Oil. Ships, four.\nAnd now and then a sum that was no sum."], [14.0, _sums, ""],
			[6.0, _card, "'Who will look for it?'\n'Whoever reads the plate by my door.'"], [13.0, _plate, ""],
			[6.0, _card, "First the year. Then the book of that year.\nThen the floor."], [15.0, _below, ""], [12.0, _light_at_dawn, ""], [6.0, _end, ""]]
		&"clock": return [
			[6.0, _title, ""], [12.0, _harbour_office, ""], [6.0, _card, "In a town where every clock was wrong\none man owned a clock that did not go at all."],
			[13.0, _clock_shop, ""], [6.0, _card, "'It is right twice a day!'\n'Which is more than you are.'"], [13.0, _chase, ""],
			[6.0, _card, "He had a painting of the harbour.\nIn the painting it was low water."], [14.0, _painting, ""],
			[6.0, _card, "'Set it as the painter saw it, and lean on the wood.'"], [15.0, _cabinet_turns, ""], [15.0, _dance, ""], [6.0, _end, ""]]
		&"door": return [
			[6.0, _title, ""], [14.0, _rainy_street, ""], [6.0, _card, "After nine, a door opened\nthat was not there before nine."],
			[12.0, _slot, ""], [6.0, _card, "'Who speaks for you?'\nNobody spoke for him."], [13.0, _bar_talk, ""],
			[6.0, _card, "One asks at the bar, as a friend.\nOr one asks the man with the clocks."], [15.0, _three_cards, ""],
			[6.0, _card, "'When she turns her ring, stay in.'"], [14.0, _tide_in, ""], [14.0, _rainy_street, ""], [6.0, _end, ""]]
	return [
		[6.0, _title, ""], [13.0, _chart, ""], [6.0, _card, "'What is there, east of the eastern island?'\n'The edge of the paper.'"],
		[15.0, _under_sail, ""], [6.0, _card, "They took bread, a lamp,\nand a chart with a hole in it."], [14.0, _storm, ""],
		[6.0, _card, "On the third morning the sea was flat.\nSo was the land."], [14.0, _flat_land, ""],
		[6.0, _card, "It was on no chart. It is on no chart now.\nOne has to have seen it."], [14.0, _great_birds, ""], [12.0, _under_sail, ""], [6.0, _end, ""]]


## Paints the film as it stands after so many seconds, into an area.
func paint(on: CanvasItem, area: Rect2, id: StringName, time: float) -> void:
	film = id
	_on = on
	_tint = FILMS[id].tint
	_scale = minf(area.size.x / 16.0, area.size.y / 9.0)
	var weave := Vector2(sin(time * 7.3), cos(time * 9.1)) * 0.012 * _scale
	_origin = area.position + weave
	on.draw_set_transform_matrix(_on_sheet())
	var left := time
	for shot: Array in shots():
		if left < shot[0]:
			_t = left
			_flat(0.05)
			if shot[2] != "":
				(shot[1] as Callable).call(shot[2])
			else:
				(shot[1] as Callable).call()
			var dark := 1.0 - minf(minf(left, shot[0] - left) / 0.7, 1.0)
			if dark > 0.0:
				on.draw_rect(Rect2(0, 0, 16, 9), Color(0, 0, 0, dark))
			break
		left -= shot[0]
	# What the projector adds: dust, a hair, and light that is never quite even.
	var speck := RandomNumberGenerator.new()
	speck.seed = int(time * 11.0)
	for i in 5:
		on.draw_circle(Vector2(speck.randf() * 16.0, speck.randf() * 9.0), speck.randf_range(0.01, 0.035), _c(speck.randf(), 0.5))
	if speck.randf() < 0.12:
		var x := speck.randf() * 16.0
		on.draw_line(Vector2(x, 0), Vector2(x + 0.05, 9), _c(0.9, 0.18), 0.02)
	on.draw_rect(Rect2(0, 0, 16, 9), Color(0, 0, 0, speck.randf() * 0.06))
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---- brushes --------------------------------------------------------------------------------------------------------------

## A shade from 0, black, to 1, in the colour this film was toned with.
func _c(light: float, alpha := 1.0) -> Color:
	return Color(_tint.r * light, _tint.g * light, _tint.b * light, alpha)


func _flat(light: float) -> void:
	_on.draw_rect(Rect2(0, 0, 16, 9), _c(light))


func _sky(high: float, low: float, until := 9.0) -> void:
	_on.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(16, 0), Vector2(16, until), Vector2(0, until)]), PackedColorArray([_c(high), _c(high), _c(low), _c(low)]))


func _shape(points: Array, light: float, at := Vector2.ZERO, size := 1.0, alpha := 1.0) -> void:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(at + p * size)
	_on.draw_colored_polygon(out, _c(light, alpha))


func _stroke(points: Array, light: float, wide: float, at := Vector2.ZERO, size := 1.0) -> void:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(at + p * size)
	_on.draw_polyline(out, _c(light), wide, true)


func _box(x: float, y: float, wide: float, high: float, light: float, alpha := 1.0) -> void:
	_on.draw_rect(Rect2(x, y, wide, high), _c(light, alpha))


func _dot(at: Vector2, r: float, light: float, alpha := 1.0) -> void:
	_on.draw_circle(at, r, _c(light, alpha), true, -1.0, true)


## Lettering is set in real pixels, or it would be drawn a unit high and then blown up.
func _say(text: String, at: Vector2, size: float, light: float, font: Font = null) -> void:
	var face := font if font else UiStyle.title()
	var by := 100.0
	var wide := face.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, int(size * by))
	_on.draw_set_transform_matrix(_on_sheet() * Transform2D(0.0, Vector2.ONE / by, 0.0, at - Vector2(wide.x * 0.5, 0) / by))
	_on.draw_multiline_string(face, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_CENTER, wide.x, int(size * by), -1, _c(light))
	_on.draw_set_transform_matrix(_on_sheet())


func _on_sheet() -> Transform2D:
	return Transform2D(0.0, Vector2.ONE * _scale, 0.0, _origin)


func _stars(count: int, until: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = count
	for i in count:
		_dot(Vector2(r.randf() * 16.0, r.randf() * until), 0.02 + 0.02 * r.randf(), 0.6 + 0.4 * sin(_t * 2.0 + i))


func _sea(y: float, light: float, rough := 0.06) -> void:
	for band in 4:
		var points: Array = []
		var top := y + band * (9.0 - y) * 0.24
		for i in 33:
			points.append(Vector2(i * 0.5, top + sin(i * 0.9 + _t * (1.1 + band * 0.3) + band * 2.0) * rough * (1.0 + band)))
		points.append_array([Vector2(16, 11), Vector2(0, 11)])
		_shape(points, light * (1.0 - band * 0.2))


func _hill(x: float, y: float, wide: float, high: float, light: float) -> void:
	var points: Array = []
	for i in 17:
		var u := i / 16.0
		points.append(Vector2(x + u * wide, y - sin(u * PI) ** 1.4 * high - 0.12 * sin(u * 17.0) * sin(u * PI)))
	points.append(Vector2(x + wide, 9.1))
	points.append(Vector2(x, 9.1))
	_shape(points, light)


## A lighthouse. The beam goes round once in six seconds.
func _tower(at: Vector2, size: float, lit: bool) -> void:
	if lit:
		var way := sin(_t * TAU / 6.0)
		var lamp := at + Vector2(0, -4.05) * size
		for side: float in [-1.0, 1.0]:
			var long := maxf(11.0 * absf(way) * (1.0 if side * way > 0.0 else 0.25), 0.1)
			_shape([Vector2(0, -0.05), Vector2(side * long, -1.0 - long * 0.05), Vector2(side * long, 0.7)], 1.0, lamp, 1.0, 0.16)
		_dot(lamp, 0.5 * size, 1.0, 0.2)
	_shape([Vector2(-0.55, 0), Vector2(-0.34, -3.7), Vector2(0.34, -3.7), Vector2(0.55, 0)], 0.62, at, size)
	_shape([Vector2(-0.49, -1.0), Vector2(-0.45, -1.8), Vector2(0.45, -1.8), Vector2(0.49, -1.0)], 0.22, at, size)
	_shape([Vector2(-0.39, -2.8), Vector2(-0.36, -3.4), Vector2(0.36, -3.4), Vector2(0.39, -2.8)], 0.22, at, size)
	_shape([Vector2(-0.48, -3.7), Vector2(-0.48, -3.8), Vector2(0.48, -3.8), Vector2(0.48, -3.7)], 0.1, at, size)
	_shape([Vector2(-0.26, -3.8), Vector2(-0.26, -4.3), Vector2(0.26, -4.3), Vector2(0.26, -3.8)], 0.95 if lit else 0.35, at, size)
	_shape([Vector2(-0.36, -4.3), Vector2(0, -4.7), Vector2(0.36, -4.3)], 0.1, at, size)


## Somebody in a long coat. Lean moves the head, stride the feet; arm is where the hand is, from the shoulder.
func _person(at: Vector2, size: float, arm := Vector2(0.25, 0.7), hat := true, light := 0.03, stride := 0.0, lean := 0.0) -> void:
	var step := sin(stride) * 0.22
	_stroke([Vector2(0, -0.85), Vector2(step, -0.4), Vector2(step * 1.3, 0)], light, 0.15 * size, at, size)
	_stroke([Vector2(0, -0.85), Vector2(-step, -0.4), Vector2(-step * 1.3, 0)], light, 0.15 * size, at, size)
	_shape([Vector2(-0.17 + lean, -1.75), Vector2(0.17 + lean, -1.75), Vector2(0.32, -0.55), Vector2(-0.32, -0.55)], light, at, size)
	_stroke([Vector2(lean, -1.62), Vector2(lean + arm.x * 0.55, -1.62 + arm.y * 0.45), Vector2(lean + arm.x, -1.62 + arm.y)], light, 0.12 * size, at, size)
	_dot(at + Vector2(lean * 1.4, -2.0) * size, 0.19 * size, light)
	if hat:
		_shape([Vector2(-0.34, -2.08), Vector2(0.34, -2.08), Vector2(0.34, -2.14), Vector2(-0.34, -2.14)], light, at + Vector2(lean * 1.4, 0) * size, size)
		_shape([Vector2(-0.19, -2.12), Vector2(-0.16, -2.38), Vector2(0.16, -2.38), Vector2(0.19, -2.12)], light, at + Vector2(lean * 1.4, 0) * size, size)


func _clock(at: Vector2, r: float, hour: float, face := 0.85) -> void:
	_dot(at, r * 1.1, 0.12)
	_dot(at, r, face)
	for i in 12:
		var way := Vector2.from_angle(TAU * i / 12.0)
		_on.draw_line(at + way * r * 0.84, at + way * r * 0.94, _c(0.1), r * 0.05, true)
	for hand: Array in [[hour / 12.0, 0.5, 0.09], [fmod(hour, 1.0), 0.8, 0.05]]:
		_on.draw_line(at, at + Vector2.from_angle(TAU * float(hand[0]) - PI * 0.5) * r * float(hand[1]), _c(0.05), r * float(hand[2]), true)


func _street(y: float, light: float, seed_: int, lit := true) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var x := -0.5
	while x < 16.0:
		var wide := r.randf_range(1.2, 2.2)
		var high := r.randf_range(2.2, 4.2)
		_box(x, y - high, wide, high, light * r.randf_range(0.7, 1.2))
		if r.randf() < 0.6:
			_shape([Vector2(x - 0.08, y - high), Vector2(x + wide * 0.5, y - high - 0.6), Vector2(x + wide + 0.08, y - high)], light * 0.6)
		for i in int(high / 0.9):
			for k in int(wide / 0.55):
				_box(x + 0.2 + k * 0.52, y - high + 0.35 + i * 0.85, 0.22, 0.38, 0.9 if lit and r.randf() < 0.35 else light * 0.35)
		x += wide + 0.03


func _rain(amount: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in amount:
		var x := r.randf() * 17.0
		var y := fposmod(r.randf() * 9.0 + _t * r.randf_range(9.0, 13.0), 9.6) - 0.4
		_on.draw_line(Vector2(x, y), Vector2(x - 0.12, y + 0.45), _c(0.8, 0.35), 0.018)


# ---- cards ----------------------------------------------------------------------------------------------------------------

func _border() -> void:
	_flat(0.035)
	_on.draw_rect(Rect2(0.7, 0.6, 14.6, 7.8), _c(0.55), false, 0.04)
	_on.draw_rect(Rect2(0.82, 0.72, 14.36, 7.56), _c(0.35), false, 0.02)
	for corner: Vector2 in [Vector2(0.7, 0.6), Vector2(15.3, 0.6), Vector2(0.7, 8.4), Vector2(15.3, 8.4)]:
		_dot(corner, 0.16, 0.55)


func _title() -> void:
	_border()
	_say("LAMPLIGHT PICTURES", Vector2(8, 2.4), 0.36, 0.6, UiStyle.strong())
	_say(FILMS[film].title, Vector2(8, 4.7), 1.05, 0.95)
	_say("made on the island, with what there was", Vector2(8, 6.3), 0.42, 0.6)


func _card(words: String) -> void:
	_border()
	_say(words, Vector2(8, 4.6 - 0.35 * words.count("\n")), 0.62, 0.92)


func _end() -> void:
	_border()
	_say("The End", Vector2(8, 4.9), 1.3, 0.95, UiStyle.name_face())


# ---- The Keeper's Arithmetic ------------------------------------------------------------------------------------------------

func _light_at_night() -> void:
	_sky(0.06, 0.24, 6.4)
	_stars(70, 5.0)
	_sea(6.2, 0.16)
	_hill(9.0, 7.0, 8.5, 1.6, 0.05)
	_tower(Vector2(12.6, 5.7), 1.0, true)
	var x := 1.0 + _t * 0.28
	_shape([Vector2(-1.0, -0.3), Vector2(1.2, -0.3), Vector2(0.9, 0.15), Vector2(-0.8, 0.15)], 0.02, Vector2(x, 6.4 + sin(_t) * 0.05), 1.0)
	_box(x - 0.4, 5.75, 0.7, 0.35, 0.05)
	_dot(Vector2(x + 0.6, 5.9), 0.05, 1.0)


func _writing() -> void:
	_flat(0.10)
	_box(1.4, 1.0, 3.4, 4.0, 0.03)
	_stars(20, 4.0)
	_box(2.98, 1.0, 0.12, 4.0, 0.14)
	_dot(Vector2(11.6, 3.2), 3.4, 0.8, 0.10)
	_dot(Vector2(11.6, 3.2), 1.6, 0.9, 0.16)
	_box(4.0, 6.0, 10.0, 0.25, 0.32)
	_box(4.4, 6.25, 0.3, 2.75, 0.2)
	_box(13.2, 6.25, 0.3, 2.75, 0.2)
	_shape([Vector2(-0.3, 0), Vector2(0.3, 0), Vector2(0.18, -1.6), Vector2(-0.18, -1.6)], 0.4, Vector2(11.6, 6.0))
	_dot(Vector2(11.6, 3.9), 0.42, 1.0)
	_shape([Vector2(7.4, 5.9), Vector2(9.0, 5.75), Vector2(10.6, 5.9), Vector2(10.6, 6.0), Vector2(7.4, 6.0)], 0.85)
	var hand := Vector2(8.1 + fmod(_t * 0.6, 1.9), 5.75 + sin(_t * 9.0) * 0.04)
	_person(Vector2(6.8, 8.6), 1.9, (hand - Vector2(6.95, 5.5)) / 1.9, false, 0.03, 0.0, 0.08)
	_on.draw_line(hand, hand + Vector2(0.28, -0.7), _c(0.6), 0.05, true)


func _sums() -> void:
	_flat(0.72)
	for i in 9:
		_on.draw_line(Vector2(0, 1.0 + i * 0.95), Vector2(16, 1.0 + i * 0.95), _c(0.55), 0.02)
	_on.draw_line(Vector2(3.0, 0), Vector2(3.0, 9), _c(0.45), 0.03)
	var lines := ["Wind south, four.  Oil, two measures.", "Ships, four.  One without a lamp.", "Lamp turns right,", "   then left,", "      then right, and there it rests.", "Told nobody."]
	var shown := int(_t * 14.0)
	for i in lines.size():
		var text: String = lines[i].left(maxi(shown, 0))
		shown -= lines[i].length()
		if text != "":
			_say_left(text, Vector2(3.4, 1.85 + i * 0.95), 0.62)


func _say_left(text: String, at: Vector2, size: float) -> void:
	_on.draw_set_transform_matrix(_on_sheet() * Transform2D(0.0, Vector2.ONE * 0.01, 0.0, at))
	_on.draw_string(UiStyle.name_face(), Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * 100.0), _c(0.08))
	_on.draw_set_transform_matrix(_on_sheet())


func _plate() -> void:
	_flat(0.16)
	for i in 9:
		_box(0, i * 1.0, 16, 0.96, 0.17 + 0.02 * (i * 3 % 4))
	_box(9.4, 1.0, 4.4, 8.0, 0.07)
	_box(9.7, 1.3, 3.8, 7.7, 0.24)
	_dot(Vector2(13.0, 5.4), 0.16, 0.7)
	_box(3.0, 2.8, 5.0, 2.7, 0.62)
	_on.draw_rect(Rect2(3.15, 2.95, 4.7, 2.4), _c(0.3), false, 0.04)
	_say("M. Quayle\nkept the light\nfrom", Vector2(5.5, 3.55), 0.44, 0.08, UiStyle.title())
	_box(4.6, 4.76, 1.8, 0.42, 0.4 + 0.3 * absf(sin(_t * 1.6)))
	_dot(Vector2(5.5 + sin(_t * 0.5) * 1.2, 4.1), 2.3, 1.0, 0.08)


func _below() -> void:
	_flat(0.05)
	_box(0, 4.0, 16, 0.35, 0.22)
	_box(6.6, 4.0, 2.2, 0.35, 0.03)
	_shape([Vector2(6.6, 4.0), Vector2(6.6 - 1.2, 2.3), Vector2(6.75 - 1.2, 2.25), Vector2(6.8, 4.0)], 0.3)
	for i in 8:
		_box(7.2, 4.5 + i * 0.52, 1.0, 0.08, 0.3)
	for x: float in [7.15, 8.17]:
		_box(x, 4.2, 0.08, 4.4, 0.3)
	var down := minf(_t * 0.42, 3.3)
	_dot(Vector2(8.2, 6.2 + down * 0.4), 3.0, 0.9, 0.09)
	_person(Vector2(7.7, 5.2 + down), 1.05, Vector2(0.55, 0.15), false, 0.02, _t * 4.0)
	_dot(Vector2(8.35, 3.75 + down), 0.16, 1.0)
	_box(11.4, 7.6, 2.2, 1.0, 0.24)
	_box(11.4, 7.5, 2.2, 0.14, 0.4)
	_box(0, 8.6, 16, 0.4, 0.12)


func _light_at_dawn() -> void:
	_sky(0.42, 0.95, 6.4)
	_dot(Vector2(4.0, 6.6 - _t * 0.14), 0.9, 1.0)
	_sea(6.2, 0.5, 0.04)
	_hill(9.0, 7.0, 8.5, 1.6, 0.10)
	_tower(Vector2(12.6, 5.7), 1.0, false)
	_person(Vector2(10.9, 5.95), 0.42, Vector2(0.4, -0.7 + 0.2 * sin(_t * 5.0)), false, 0.04)


# ---- Twenty Past Four ----------------------------------------------------------------------------------------------------------

func _harbour_office() -> void:
	_sky(0.62, 0.9, 7.5)
	_street(7.4, 0.42, 14, false)
	_box(6.2, 1.8, 3.6, 5.8, 0.30)
	_shape([Vector2(5.9, 1.8), Vector2(8.0, 0.4), Vector2(10.1, 1.8)], 0.16)
	_clock(Vector2(8, 3.2), 1.0, fmod(_t * 3.1, 12.0))
	_box(7.4, 5.6, 1.2, 2.0, 0.08)
	_box(0, 7.4, 16, 1.6, 0.36)
	for i in 5:
		var x := fposmod(_t * (2.2 + i * 0.5) * (1.0 if i % 2 else -1.0) + i * 3.7, 18.0) - 1.0
		_person(Vector2(x, 8.0 + i * 0.16), 0.75, Vector2(0.3 if i % 2 else -0.3, 0.5), i % 3 != 0, 0.05, _t * 10.0 + i)


func _clock_shop() -> void:
	_flat(0.24)
	for i in 11:
		_clock(Vector2(1.4 + (i % 6) * 2.6 + (i / 6) * 1.2, 1.6 + (i / 6) * 2.2), 0.62, fmod(i * 2.7 + _t * (0.2 + i % 3), 12.0))
	_box(0, 7.9, 16, 1.1, 0.14)
	_box(6.9, 3.6 + 1.0, 1.9, 3.4, 0.07)
	_shape([Vector2(6.7, 4.6), Vector2(7.85, 3.7), Vector2(9.0, 4.6)], 0.07)
	_clock(Vector2(7.85, 5.5), 0.62, 0.0)
	var knock := absf(sin(_t * 5.0))
	_person(Vector2(10.2, 8.1), 1.35, Vector2(-0.75 + knock * 0.2, 0.0), true, 0.03, 0.0, -0.05)
	_person(Vector2(4.4, 8.1), 1.25, Vector2(0.4, -0.5 + knock * 0.4), true, 0.03, 0.0, 0.05)


func _chase() -> void:
	_sky(0.7, 0.92, 7.5)
	_on.draw_set_transform_matrix(_on_sheet() * Transform2D(0.0, Vector2.ONE, 0.0, Vector2(-fmod(_t * 3.0, 4.0), 0)))
	_street(7.4, 0.36, 22, false)
	_on.draw_set_transform_matrix(_on_sheet())
	_box(12.5, 3.2, 3.5, 4.2, 0.36)
	_box(0, 7.4, 16, 1.6, 0.4)
	var x := 9.2 + sin(_t * 0.9) * 1.6
	var hop := absf(sin(_t * 6.0)) * 0.25
	_person(Vector2(x, 8.3 - hop), 1.1, Vector2(0.55, -0.1), true, 0.03, _t * 13.0, 0.12)
	_box(x + 0.3, 5.6 - hop, 0.8, 1.5, 0.08)
	_clock(Vector2(x + 0.7, 6.05 - hop), 0.3, 0.0)
	for i in 3:
		_person(Vector2(x - 2.6 - i * 1.3, 8.3 - absf(sin(_t * 6.0 + i)) * 0.25), 1.05, Vector2(0.6, -0.3 + 0.3 * sin(_t * 9.0 + i)), i != 1, 0.05, _t * 13.0 + i * 1.3, 0.14)


func _painting() -> void:
	_flat(0.26)
	var near := minf(_t / 9.0, 1.0)
	var low := Vector2(4.6, 1.9).lerp(Vector2(1.0, 0.5), near)
	var size := Vector2(6.8, 4.6).lerp(Vector2(14.0, 8.0), near)
	_box(low.x - 0.25, low.y - 0.25, size.x + 0.5, size.y + 0.5, 0.55)
	_box(low.x, low.y, size.x, size.y, 0.75)
	_box(low.x, low.y + size.y * 0.62, size.x, size.y * 0.38, 0.45)
	_box(low.x, low.y + size.y * 0.80, size.x, size.y * 0.20, 0.62)
	_box(low.x + size.x * 0.6, low.y + size.y * 0.2, size.x * 0.24, size.y * 0.46, 0.3)
	_shape([Vector2(0.58, 0.2), Vector2(0.72, 0.06), Vector2(0.86, 0.2)].map(func(p: Vector2) -> Vector2: return low + p * size), 0.2)
	_clock(low + Vector2(0.72, 0.36) * size, size.y * 0.115, 4.0 + 20.0 / 60.0, 0.95)
	_shape([Vector2(0.12, 0.72), Vector2(0.40, 0.72), Vector2(0.36, 0.80), Vector2(0.17, 0.80)].map(func(p: Vector2) -> Vector2: return low + p * size), 0.08)
	_box(low.x + size.x * 0.25, low.y + size.y * 0.4, size.x * 0.012, size.y * 0.33, 0.08)


func _cabinet_turns() -> void:
	_flat(0.2)
	_box(0, 7.9, 16, 1.1, 0.12)
	_clock(Vector2(3.4, 3.4), 1.3, lerpf(0.0, 4.0 + 20.0 / 60.0, smoothstep(1.0, 6.0, _t)))
	var open := smoothstep(7.0, 11.0, _t)
	_box(8.6, 1.5, 4.2, 6.4, 0.95 * open)
	_box(8.6, 1.5, 4.2 * (1.0 - open * 0.82), 6.4, 0.07)
	for i in 3:
		_box(8.8, 2.5 + i * 1.6, 3.8 * (1.0 - open * 0.82), 0.08, 0.3)
	_person(Vector2(6.6 + open * 0.8, 8.1), 1.4, Vector2(-0.6 + open * 1.2, -0.2), true, 0.03, 0.0, 0.03 + open * 0.05)


func _dance() -> void:
	_sky(0.55, 0.85, 7.6)
	_street(7.4, 0.32, 14)
	_box(0, 7.4, 16, 1.6, 0.38)
	_clock(Vector2(8, 2.6), 1.2, 4.0 + 20.0 / 60.0)
	for i in 7:
		var a := _t * 1.1 + TAU * i / 7.0
		var hop := absf(sin(_t * 5.0 + i)) * 0.2
		_person(Vector2(8.0 + cos(a) * 5.2, 8.0 + sin(a) * 0.5 - hop), 0.95 + sin(a) * 0.12, Vector2(cos(_t * 5.0 + i) * 0.6, -0.55), i % 2 == 0, 0.04, _t * 9.0 + i)


# ---- The Door with No Name ---------------------------------------------------------------------------------------------------

func _rainy_street() -> void:
	_sky(0.05, 0.16, 7.4)
	_street(7.2, 0.10, 31)
	_box(0, 7.2, 16, 1.8, 0.10)
	_shape([Vector2(3.0, 1.9), Vector2(1.0, 7.9), Vector2(5.2, 7.9)], 1.0, Vector2.ZERO, 1.0, 0.13)
	_box(2.95, 1.7, 0.1, 6.0, 0.03)
	_box(2.7, 1.55, 0.6, 0.2, 0.95)
	_box(10.6, 3.9, 1.7, 3.4, 0.02)
	_on.draw_rect(Rect2(10.5, 3.8, 1.9, 3.5), _c(0.24), false, 0.08)
	var x := minf(-0.5 + _t * 1.0, 9.6)
	_person(Vector2(x, 7.9), 1.15, Vector2(0.3, 0.6), true, 0.01, _t * 6.0 if x < 9.6 else 0.0)
	for i in 6:
		_on.draw_line(Vector2(1.5 + i * 2.3, 8.2 + (i % 3) * 0.2), Vector2(2.9 + i * 2.3, 8.2 + (i % 3) * 0.2), _c(0.5, 0.4), 0.03)
	_rain(110)


func _slot() -> void:
	_flat(0.03)
	for i in 5:
		_box(2.0 + i * 2.4, 0, 2.3, 9, 0.12)
	var open := smoothstep(2.0, 2.6, _t) - smoothstep(9.5, 9.9, _t)
	_box(4.6, 3.4, 6.8, 1.7, 0.2)
	_box(4.9, 4.25 - 0.55 * open, 6.2, 1.1 * open, 0.95)
	if open > 0.5:
		var look := sin(_t * 1.3) * 0.18
		for x: float in [6.6, 9.4]:
			_shape([Vector2(-0.8, 0), Vector2(0, -0.38), Vector2(0.8, 0), Vector2(0, 0.3)], 0.55, Vector2(x, 4.25))
			_dot(Vector2(x + look, 4.22), 0.27, 0.03)
			_stroke([Vector2(-0.9, -0.42), Vector2(0, -0.62), Vector2(0.9, -0.36)], 0.05, 0.12, Vector2(x, 4.25))
	for at: Vector2 in [Vector2(3.0, 1.2), Vector2(13.0, 1.2), Vector2(3.0, 7.8), Vector2(13.0, 7.8)]:
		_dot(at, 0.18, 0.4)


func _bar_talk() -> void:
	_flat(0.08)
	_dot(Vector2(8, 1.8), 4.6, 0.9, 0.09)
	_dot(Vector2(8, 1.8), 0.4, 1.0)
	for i in 14:
		_box(2.2 + i * 0.85, 3.0 - 0.1 * (i % 3), 0.3, 0.9 + 0.1 * (i % 3), 0.3 + 0.1 * (i % 4))
	_box(1.8, 3.9, 12.4, 0.12, 0.3)
	_person(Vector2(9.8, 8.1), 1.6, Vector2(-0.6 - 0.1 * sin(_t * 2.0), 0.35), false, 0.02, 0.0, -0.10)
	_box(0, 6.4, 16, 2.6, 0.17)
	_box(0, 6.25, 16, 0.2, 0.4)
	_person(Vector2(6.0, 8.7), 1.6, Vector2(0.55, 0.15), true, 0.02, 0.0, 0.10 + 0.02 * sin(_t * 1.4))
	_box(7.3, 5.75, 0.35, 0.5, 0.75)


func _three_cards() -> void:
	_flat(0.03)
	_dot(Vector2(8, 5.6), 6.2, 0.12)
	_dot(Vector2(8, 5.6), 5.9, 0.24)
	_dot(Vector2(8, 3.4), 4.0, 1.0, 0.07)
	for i in 3:
		var up := smoothstep(1.5 + i * 1.6, 2.3 + i * 1.6, _t)
		var wide := 1.7 * maxf(absf(cos(up * PI)), 0.05)
		var x := 4.7 + i * 3.3
		_box(x - wide * 0.5, 3.3, wide, 2.5, 0.92 if up > 0.5 else 0.42)
		if up > 0.75:
			_say(["4", "10", "7"][i], Vector2(x, 5.0), 1.2, 0.06, UiStyle.figures())
	_say("21", Vector2(8, 2.6), 0.9, 0.85, UiStyle.figures())
	for side: float in [-1.0, 1.0]:
		_shape([Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.7, 2.4), Vector2(-0.7, 2.4)], 0.02, Vector2(8 + side * 2.2, 7.0))
	_stroke([Vector2(0, 0), Vector2(0.25, -0.12)], 0.95, 0.09, Vector2(10.1, 7.2 + 0.05 * sin(_t * 8.0)))


func _tide_in() -> void:
	_sky(0.05, 0.12, 9.0)
	_dot(Vector2(12.2, 2.0), 0.9, 0.95)
	_dot(Vector2(11.8, 1.8), 0.8, 0.07)
	var up := smoothstep(0.0, 12.0, _t) * 2.6
	_box(5.2, 4.6, 5.6, 0.2, 0.4)
	for x: float in [5.6, 10.2]:
		_box(x, 4.8, 0.2, 4.2, 0.3)
	for i in 3:
		_box(6.3 + i * 1.25, 4.3 - 0.03 * i, 0.8, 0.3, 0.8)
	_person(Vector2(3.6, 8.6), 1.5, Vector2(0.4, 0.5), true, 0.01)
	_sea(8.4 - up, 0.30)


# ---- East of Everything -------------------------------------------------------------------------------------------------------

func _chart() -> void:
	_flat(0.72)
	for i in 9:
		_on.draw_line(Vector2(i * 2.0, 0), Vector2(i * 2.0, 9), _c(0.62), 0.02)
		_on.draw_line(Vector2(0, i * 1.6), Vector2(16, i * 1.6), _c(0.62), 0.02)
	_shape([Vector2(1.2, 3.2), Vector2(2.6, 2.2), Vector2(4.2, 2.7), Vector2(4.6, 4.4), Vector2(3.3, 5.8), Vector2(1.6, 5.2)], 0.42)
	_shape([Vector2(7.0, 2.6), Vector2(8.6, 2.0), Vector2(10.0, 3.3), Vector2(9.5, 5.6), Vector2(7.6, 5.9), Vector2(6.7, 4.4)], 0.42)
	_say("Maren", Vector2(2.9, 4.2), 0.42, 0.1)
	_say("Skelmar", Vector2(8.3, 4.2), 0.42, 0.1)
	_shape([Vector2(16, 0), Vector2(16, 9), Vector2(12.6, 9), Vector2(12.9, 7.4), Vector2(12.3, 5.8), Vector2(12.8, 4.2), Vector2(12.2, 2.6), Vector2(12.7, 1.2), Vector2(12.3, 0)], 0.05)
	var x := lerpf(9.8, 14.4, smoothstep(2.0, 11.0, _t))
	for i in 24:
		var d := 9.8 + i * 0.2
		if d < x:
			_dot(Vector2(d, 4.3 + sin(d * 1.4) * 0.3), 0.05, 0.15 if d < 12.5 else 0.8)
	_shape([Vector2(0, 0), Vector2(0.9, 0.5), Vector2(3.5, 4.6), Vector2(2.4, 5.2)], 0.3, Vector2(x, 4.3 + sin(x * 1.4) * 0.3))


func _under_sail() -> void:
	_sky(0.5, 0.92, 6.2)
	_dot(Vector2(12.5, 2.0), 0.8, 1.0)
	for i in 4:
		var x := fposmod(i * 4.6 - _t * 0.25, 19.0) - 1.5
		for k in 4:
			_dot(Vector2(x + k * 0.55, 1.6 + i % 2 * 0.9 - 0.2 * (k % 2)), 0.5, 0.96, 0.6)
	_sea(6.0, 0.42)
	_sail(Vector2(6.0 + _t * 0.2, 6.6 + sin(_t * 1.3) * 0.12), 1.2, sin(_t * 1.3) * 0.05)


func _sail(at: Vector2, size: float, tilt: float) -> void:
	_on.draw_set_transform_matrix(_on_sheet() * Transform2D(tilt, Vector2.ONE * size, 0.0, at))
	_shape([Vector2(-1.7, -0.1), Vector2(1.9, -0.25), Vector2(1.3, 0.5), Vector2(-1.3, 0.5)], 0.05)
	_box(-0.05, -3.9, 0.09, 3.9, 0.08)
	_shape([Vector2(0.12, -3.8), Vector2(1.7, -0.5), Vector2(0.12, -0.45)], 0.88)
	_shape([Vector2(-0.12, -3.5), Vector2(-1.5, -0.5), Vector2(-0.12, -0.5)], 0.74)
	_dot(Vector2(-1.0, -0.42), 0.17, 0.04)
	_dot(Vector2(-0.55, -0.38), 0.16, 0.04)
	_shape([Vector2(-1.2, -0.3), Vector2(-0.35, -0.3), Vector2(-0.35, 0), Vector2(-1.2, 0)], 0.04)
	_on.draw_set_transform_matrix(_on_sheet())


func _storm() -> void:
	var flash := fmod(_t, 4.3) < 0.14 or absf(fmod(_t, 4.3) - 0.3) < 0.06
	_sky(0.8 if flash else 0.05, 0.9 if flash else 0.16, 7.0)
	if flash:
		_stroke([Vector2(11.0, 0), Vector2(10.4, 1.4), Vector2(11.2, 1.9), Vector2(10.1, 4.6)], 1.0, 0.09)
	_sea(5.2, 0.14, 0.36)
	_sail(Vector2(8.0 + sin(_t * 0.7) * 1.4, 6.0 + sin(_t * 1.9) * 0.7), 0.95, sin(_t * 1.9 + 0.8) * 0.36)
	_sea(7.0, 0.09, 0.30)
	_rain(160)


func _flat_land() -> void:
	_sky(0.62, 0.98, 6.0)
	_sea(5.9, 0.6, 0.02)
	var near := smoothstep(0.0, 13.0, _t)
	_shape([Vector2(1.0 - near * 2.0, 5.95), Vector2(3.0, 5.7 - near * 0.4), Vector2(14.0, 5.65 - near * 0.4), Vector2(16.0 + near, 5.95), Vector2(16.0, 6.1 + near * 0.7), Vector2(0, 6.1 + near * 0.7)], 0.22)
	for i in 5:
		_box(5.0 + i * 1.6, 5.3 - near * 0.7, 0.5 + 0.3 * (i % 2), 0.4 + near * 0.3, 0.3)
	_person(Vector2(3.4, 9.0), 1.7, Vector2(0.8, -0.35), false, 0.02)
	_person(Vector2(4.9, 9.0), 1.6, Vector2(-0.2, 0.7), true, 0.02)


func _great_birds() -> void:
	_sky(0.5, 0.95, 7.0)
	_box(0, 7.0, 16, 2.0, 0.3)
	_shape([Vector2(6.0, 7.0), Vector2(10.0, 7.0), Vector2(14.0, 9.0), Vector2(2.0, 9.0)], 0.45)
	for i in 4:
		_box(7.9, 7.1 + i * 0.5, 0.2 + i * 0.03, 0.28, 0.9)
	for i in 3:
		var along := fposmod(_t * 0.16 + i * 0.34, 1.0)
		var size := lerpf(0.25, 1.9, along * along)
		var at := Vector2(lerpf(8.0, 3.0 + i * 5.0, along), lerpf(6.6, 0.6, along))
		_shape([Vector2(-1.6, -0.1), Vector2(-0.2, -0.16), Vector2(0, -0.5), Vector2(0.2, -0.16), Vector2(1.6, -0.1), Vector2(0.2, 0.08), Vector2(0, 0.4), Vector2(-0.2, 0.08)], 0.05, at, size)
	_person(Vector2(12.6, 8.6), 1.0, Vector2(0.2, -0.8 + 0.1 * sin(_t * 6.0)), false, 0.03)
	_person(Vector2(13.4, 8.6), 0.95, Vector2(-0.4, -0.5), true, 0.03)
