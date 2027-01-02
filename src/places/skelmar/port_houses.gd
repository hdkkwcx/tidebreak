class_name PortHouses
extends TownPart
## What goes on in the houses of Tarrowmouth, and what of them lives: the departure board and the great clock of the terminal, the floodlights on its
## front and dome, the water before it, and what she can eat, drink and look at in the rooms.

const TERMINAL := TarrowTerminal.HALL
const CAFE := TarrowTerminal.CAFE
## What is painted on the ships.
const SHIPS := {
	&"liner": "Lady of Skelmar",
	&"container_ship": "Tarrow Meridian",
	&"tanker": "Osprey Endeavour",
	&"grain_ship": "Barley Moon",
}
const QUAYS := {&"liners": "Pier 3 west", &"containers": "Containers", &"tankers": "Oil jetty", &"grain": "Pier 2 west"}
const ROWS := 7
const AHEAD := 3  # days the board looks forward
const LETTERS := Color(1.0, 0.80, 0.42)
const FLOODS_SEEN := 700.0
## Dishes at the counters here: [words, price, mends, what it does for her, said afterwards].
const MEALS := {
	CAFE: ["Smoked fish soup", 22, 45.0, &"warm", "Smoke, cream and dill. Outside the window something very large blows its horn."],
}

var _board: Array[Label3D] = []
var _hands: Array[Node3D] = []
var _floods: Array[SpotLight3D] = []
var _water: PortWater
var _wait := 0.0
var _written := -1
var _busy := false


func fit_later(rooms: Dictionary) -> void:
	if not rooms.has(TERMINAL):
		return
	var front := _front(&"tarrow_terminal")
	_hang_board(front)
	_hang_clock(front)
	_set_floods(front)
	_water = PortWater.at(_front(&"tarrow_forecourt"))
	add_child(_water)
	_use(front, TERMINAL, Vector3(0, TarrowTerminal.F, 76.0), TarrowTerminal.BOARD, town._always.bind("Read the board"), _read_board, 1.6)
	var clerk: Transform3D = rooms[TERMINAL].counter
	town.fixtures.add(TERMINAL, clerk.origin, rooms[TERMINAL].clerk.origin, town._served.bind(TERMINAL, "Ask about the liner"), _ask, 1.2)
	_use(front, CAFE, Vector3(41.0, TarrowTerminal.F, 61.2), Vector3(41.0, TarrowTerminal.F, 58.4), _meal_words.bind(CAFE), _eat.bind(CAFE), 1.3)
	_use(front, CAFE, TarrowTerminal.HER_SEAT + Vector3(0.1, 0, -0.75), TarrowTerminal.HER_SEAT, town._always.bind("Sit down by the window"), _sit_down.bind(front, CAFE, TarrowTerminal.HER_SEAT, 90.0), 1.0)


func is_busy() -> bool:
	return _busy


static func _front(site: StringName) -> Transform3D:
	for row in TarrowSites.TABLE:
		if row[0] == site:
			var at := SkelmarMap.at(row[2])
			return Transform3D(Basis(Vector3.UP, deg_to_rad(row[3])), Vector3(at.x, Tarrow.LEVEL, at.y))
	return Transform3D.IDENTITY


## A thing to use, in the space of a plot instead of a room's.
func _use(front: Transform3D, place: StringName, at: Vector3, toward: Vector3, words: Callable, use: Callable, reach := 0.9) -> void:
	town.fixtures.add(place, front * at, front * toward, words, use, reach)


# --- Meals and seats ----------------------------------------------------------------------------------------------

func _price(place: StringName) -> int:
	return town.dearer(place, MEALS[place][1])


func _meal_words(place: StringName) -> Array:
	if town.is_busy() or not town.is_open.call(place):
		return []
	var price := _price(place)
	return [&"interact", "%s for %d marks" % [MEALS[place][0], price]] if game.profile.money >= price else [&"", "%s is %d marks" % [MEALS[place][0], price]]


func _eat(place: StringName) -> void:
	if _busy or not game.profile.spend(_price(place)):
		return
	_busy = true
	AudioDirector.play_ui(&"ui_spend")
	AudioDirector.play_at(&"bowl_down", game.player.global_position + Vector3.UP)
	game.player.act(&"Consume", 2.4)
	await get_tree().create_timer(2.4, false).timeout
	_busy = false
	if game.player.health.dead:
		return
	var meal: Array = MEALS[place]
	game.player.health.heal(meal[2])
	town.book.feel(meal[3], NoodleBar.LASTS)
	town._feel()
	Events.message.emit(meal[4], 4.0)


func _sit_down(front: Transform3D, place: StringName, at: Vector3, degrees: float) -> void:
	var seat := (game.map.interiors[place].door as Transform3D).affine_inverse() * front * Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at)
	town._sit(place, seat.origin, rad_to_deg(seat.basis.get_euler().y))


# --- The timetable ------------------------------------------------------------------------------------------------

## The next movements of ships from now on, soonest first: [hours from now, ship, "in" or "out", hour of the day].
static func movements(day: int, hour: float) -> Array[Array]:
	var out: Array[Array] = []
	for ship: StringName in TarrowTimes.SHIPS:
		var entry: Dictionary = TarrowTimes.SHIPS[ship]
		for ahead in range(-1, AHEAD):
			if not entry.days.is_empty() and posmod(day + ahead, 7) not in entry.days:
				continue
			for call: Array in entry.calls:
				for k in 2:
					var left: float = ahead * 24.0 + call[k] - hour
					if left > -0.25:  # one that has just gone stays there for a while
						out.append([left, ship, [&"in", &"out"][k], fposmod(call[k], 24.0)])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out


static func clock_words(hour: float) -> String:
	var minutes := roundi(hour * 60.0) % 1440
	return "%02d:%02d" % [minutes / 60, minutes % 60]


static func _remark(row: Array) -> String:
	if row[0] <= 0.0:
		return "At the quay" if row[2] == &"in" else "Gone"
	if row[0] < TarrowTimes.WAY and row[2] == &"in":
		return "In the sound"
	if row[0] < 1.0 and row[2] == &"out":
		return "Boarding" if row[1] == &"liner" else "Casting off"
	return "On time" if row[0] < 24.0 else "Tomorrow" if row[0] < 48.0 else "Later"


func _hang_board(front: Transform3D) -> void:
	var at := front * Transform3D(Basis(Vector3.UP, PI), TarrowTerminal.BOARD)
	for column: Array in [[3.2, HORIZONTAL_ALIGNMENT_LEFT], [2.25, HORIZONTAL_ALIGNMENT_LEFT], [-0.15, HORIZONTAL_ALIGNMENT_LEFT], [-1.75, HORIZONTAL_ALIGNMENT_LEFT]]:
		var words := Label3D.new()
		words.font = UiStyle.strong()
		words.font_size = 64
		words.pixel_size = 0.0031
		words.outline_size = 0
		words.line_spacing = 0.0
		words.modulate = LETTERS
		words.shaded = false
		words.horizontal_alignment = column[1]
		words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		words.transform = at * Transform3D(Basis.IDENTITY, Vector3(-column[0], 1.38, 0.03))
		words.visibility_range_end = 70.0
		add_child(words)
		_board.append(words)


func _write_board() -> void:
	var rows := movements(game.profile.day, game.profile.hour)
	var texts := ["TIME", "SHIP", "QUAY", ""]
	for i in mini(ROWS, rows.size()):
		var row := rows[i]
		texts[0] += "\n" + clock_words(row[3])
		texts[1] += "\n%s %s" % [SHIPS[row[1]], "in" if row[2] == &"in" else "out"]
		texts[2] += "\n" + QUAYS[TarrowTimes.SHIPS[row[1]].quay]
		texts[3] += "\n" + _remark(row)
	for i in 4:
		_board[i].text = texts[i]


func _liner_words() -> String:
	var name: String = SHIPS[&"liner"]
	var state := TarrowTimes.state(&"liner", game.profile.day, game.profile.hour)
	var next := ""
	for row in movements(game.profile.day, game.profile.hour):
		if row[1] == &"liner" and row[0] > 0.0:
			next = clock_words(row[3]) if row[0] < 24.0 - game.profile.hour else "%s tomorrow" % clock_words(row[3]) if row[0] < 48.0 - game.profile.hour else "%s the day after tomorrow" % clock_words(row[3])
			break
	match state[0]:
		&"berthed": return "The %s lies at the quay, through the west wing. She sails at %s." % [name, next]
		&"arriving": return "The %s is in the sound. She berths at %s." % [name, next]
		&"leaving": return "The %s has just cast off." % name
	return "No liner today until %s." % next if not "tomorrow" in next else "The %s berths at %s." % [name, next]


func _read_board() -> void:
	Events.message.emit(_liner_words(), 5.0)


func _ask() -> void:
	Events.message.emit("Ticket clerk: %s" % _liner_words(), 5.0)


# --- The clock, the lights and the water --------------------------------------------------------------------------

func _hang_clock(front: Transform3D) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.05, 0.07, 0.08)
	paint.roughness = 0.5
	var long := TarrowTerminal.CLOCK_SIZE
	for hand: Array in [[long * 0.56, 0.17, 0.05], [long * 0.86, 0.11, 0.09]]:
		var batch := MeshBatch.new()
		batch.box(Transform3D.IDENTITY, Vector3(-hand[1] * 0.5, -long * 0.16, 0.0), Vector3(hand[1] * 0.5, hand[0], 0.03), Color.WHITE)
		var mesh := ArrayMesh.new()
		batch.add_to(mesh, paint)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.transform = front * Transform3D(Basis(Vector3.UP, PI), TarrowTerminal.CLOCK + Vector3(0, 0, -hand[2]))
		node.visibility_range_end = 600.0
		node.set_meta(&"hung", node.transform)
		add_child(node)
		_hands.append(node)


func _set_floods(front: Transform3D) -> void:
	var y := TarrowTerminal.F
	var top := TarrowTerminal.F + TarrowTerminal.TOP
	var warm := Color(1.0, 0.74, 0.46)
	var sea := Color(0.56, 0.92, 0.80)
	for side: float in [-1.0, 1.0]:
		# The front and the back from the ground, the dome from the roof, the wings from their colonnades.
		_flood(front, Vector3(side * 17.0, y + 0.3, 22.0), Vector3(side * 9.0, y + 12.0, 37.0), 34.0, 46.0, 16.0, warm)
		_flood(front, Vector3(side * 34.0, y + 0.3, 24.0), Vector3(side * 25.0, y + 13.0, 40.0), 32.0, 30.0, 15.0, warm)
		_flood(front, Vector3(side * 20.0, y + 0.3, 109.0), Vector3(side * 12.0, y + 10.0, 95.0), 32.0, 48.0, 15.0, warm)
		for end: float in [-1.0, 1.0]:
			_flood(front, Vector3(side * 25.5, top + 1.2, 66.0 + end * 15.0), Vector3(side * 6.0, top + 15.0, 66.0 + end * 4.0), 34.0, 44.0, 11.0, sea)


func _flood(front: Transform3D, at: Vector3, toward: Vector3, reach: float, angle: float, strength: float, colour: Color) -> void:
	var light := SpotLight3D.new()
	light.transform = front * Transform3D(Basis.looking_at(toward - at, Vector3.UP), at)
	light.spot_range = reach
	light.spot_angle = angle
	light.spot_attenuation = 0.8
	light.spot_angle_attenuation = 0.6
	light.light_color = colour
	light.light_energy = strength
	light.light_specular = 0.3
	light.light_bake_mode = Light3D.BAKE_DISABLED
	light.shadow_enabled = false
	light.distance_fade_enabled = true
	light.distance_fade_begin = FLOODS_SEEN * 0.7
	light.distance_fade_length = FLOODS_SEEN * 0.3
	light.visible = false
	light.set_meta(&"strength", strength)
	add_child(light)
	_floods.append(light)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _hands.is_empty():
		return
	_wait = 0.25
	var hour: float = game.profile.hour
	for i in 2:
		var turn := TAU * fposmod(hour / 12.0 if i == 0 else hour, 1.0)
		_hands[i].transform = (_hands[i].get_meta(&"hung") as Transform3D) * Transform3D(Basis(Vector3.BACK, -turn), Vector3.ZERO)
	var night := 1.0 - clampf(float(town.daylight.call()) * 1.6, 0.0, 1.0)
	_water.light(night)
	for light in _floods:
		light.visible = night > 0.05
		light.light_energy = float(light.get_meta(&"strength")) * night
	var minute := game.profile.day * 1440 + int(hour * 60.0)
	if absi(minute - _written) >= 5:
		_written = minute
		_write_board()
