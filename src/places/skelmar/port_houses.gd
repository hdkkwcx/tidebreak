class_name PortHouses
extends TownPart
## What goes on in the houses of Tarrowmouth, and what of them lives: the departure board and the great clock of the terminal, the floodlights on its
## front and dome, the water before it, and what she can eat, drink and look at in the rooms.

const TERMINAL := TarrowTerminal.HALL
const CAFE := TarrowTerminal.CAFE
## What is painted on the ships.
const SHIPS := {
	&"liner": "Vesperine",
	&"container_ship": "Tarrow Meridian",
	&"tanker": "Ostra Keld",
	&"grain_ship": "Long Furrow",
}
const QUAYS := {&"liners": "Pier 3 west", &"containers": "Containers", &"tankers": "Oil jetty", &"grain": "Pier 2 west"}
const ROWS := 7
const AHEAD := 3  # days the board looks forward
const LETTERS := Color(1.0, 0.80, 0.42)
const FLOODS_SEEN := 700.0
## Dishes at the counters here: [words, price, mends, what it does for her, said afterwards].
const MEALS := {
	CAFE: ["Smoked fish soup", 22, 45.0, &"warm", "Smoke, cream and dill. Outside the window something very large blows its horn."],
	TarrowFish.PLACE: ["Fried skerry cod", 18, 40.0, &"warm", "Hot, salt, gone. Two men at the next table are still arguing about its price at five this morning."],
}

const DRINK := 12
const WATCHING := 2.6  # seconds the telescope rests on each ship
const ANSWERS := ["Nothing. 'Nothing,' writes the inspector, in a column of its own.", "One seagull, which followed you in. There is a form for it. There is a form for everything.",
	"She looks at your hands for a while. 'Diesel,' she says. 'No duty on that.'", "'Honest people come in here sweating,' she says. 'You are not sweating.'"]

## The barred door between the hall and the store of the customs house, shut and locked. See open(); marked places: TarrowCustoms.spots().
var store_door: SwingDoor
## Who may use the lock: a job puts its own words and its own hand here. Words as for any fixture, [action, text].
var at_the_store_door := Callable()
var use_the_store_door := Callable()

var _answer := 0
var _board: Array[Label3D] = []
var _watch: Array[Label3D] = []  # the two boards of the watch room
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
	_fit_control()
	_fit_customs(rooms)
	_fit_bar(rooms)
	_fit_fish()


func _fit_control() -> void:
	var front := _front(TarrowControl.PLACE)
	for side: float in [-1.0, 1.0]:
		var words := _letters(56, 0.0031)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		words.transform = front * Transform3D(Basis(Vector3.UP, PI * 0.5 * side), Vector3(side * 2.375, TarrowControl.TOP + 2.44, 13.05 + side * 1.2))
		words.visibility_range_end = 30.0
		_watch.append(words)
		_use(front, TarrowControl.CROWN, Vector3(side * 2.9, TarrowControl.TOP, 13.0), Vector3(side * 2.3, TarrowControl.TOP, 13.0), town._always.bind("Read the ships' board"), _read_board, 1.5)
	# The gallery lies outside the room, so this one belongs to no place.
	_use(front, &"", TarrowControl.TELESCOPE + Vector3(0, 0, -0.75), TarrowControl.TELESCOPE, town._always.bind("Look through the telescope"), look_out, 1.1)
	for turn in 4:
		var way := Vector3(0.7, 0, 0.7).rotated(Vector3.UP, PI * 0.5 * turn)
		_flood(front, TarrowControl.AXIS + way * 13.0 + Vector3.UP * 0.4, TarrowControl.AXIS + Vector3.UP * 34.0, 62.0, 22.0, 26.0, Color(1.0, 0.76, 0.50))


func _fit_customs(rooms: Dictionary) -> void:
	var place := TarrowCustoms.PLACE
	var front := _front(place)
	_hang_doors(place, rooms[place].door, 3.2, 3.6, Color(0.10, 0.22, 0.20))
	_use(front, place, Vector3(-1.5, TarrowCustoms.F, TarrowCustoms.COUNTER_Z - 0.95), Vector3(-1.5, TarrowCustoms.F, TarrowCustoms.COUNTER_Z), town._served.bind(place, "Declare something"), _declare, 1.2)
	var wide := TarrowCustoms.GATE_WIDE
	var tall := TarrowCustoms.GATE_TALL
	var bars := SwingDoor.mesh_of(func(batch: MeshBatch) -> void:
		var iron := Color(0.09, 0.10, 0.11)
		for i in 9:
			var x := 0.05 + i * (wide - 0.1) / 8.0
			batch.box(Transform3D.IDENTITY, Vector3(x - 0.016, 0.03, -0.016), Vector3(x + 0.016, tall - 0.02, 0.016), iron)
		for y: float in [0.03, 0.9, 1.7, tall - 0.1]:
			batch.box(Transform3D.IDENTITY, Vector3(0.02, y, -0.03), Vector3(wide - 0.02, y + 0.08, 0.03), iron)
		batch.box(Transform3D.IDENTITY, Vector3(wide - 0.34, 0.98, -0.07), Vector3(wide - 0.06, 1.3, 0.07), Color(0.62, 0.45, 0.20)), 0.8)
	store_door = SwingDoor.hang(front * Transform3D(Basis.IDENTITY, TarrowCustoms.GATE - Vector3(wide * 0.5, 0, 0)), bars, Vector3(0.0, 0.0, -0.06), Vector3(wide, tall, 0.06))
	store_door.angle = -store_door.angle  # into the store, where there is room for it
	add_child(store_door)
	_use(front, place, TarrowCustoms.GATE + Vector3(0, 0, -1.0), TarrowCustoms.GATE, _store_words, _store_used, 1.2)


func _fit_bar(rooms: Dictionary) -> void:
	var place := TarrowBar.PLACE
	var front := _front(place)
	_hang_doors(place, rooms[place].door, 1.7, 2.35, Color(0.09, 0.24, 0.24))
	_use(front, place, Vector3(-1.0, TarrowBar.F, TarrowBar.BAR_Z - 0.85), Vector3(-1.0, TarrowBar.F, TarrowBar.BAR_Z), _drink_words, _drink, 1.1)
	_use(front, place, TarrowBar.HER_STOOL + Vector3(0.3, -0.33, -0.6), TarrowBar.HER_STOOL, town._always.bind("Sit at the bar"), _sit_down.bind(front, place, TarrowBar.HER_STOOL, 180.0), 0.8)


func _fit_fish() -> void:
	var place := TarrowFish.PLACE
	var at := TarrowFish.KITCHEN
	# Work lamps in the roof: over the auction, the boxes, the stalls and the cookhouse.
	for spot: Vector2 in [Vector2(-16, 21), Vector2(-33, 14), Vector2(-20, 11), Vector2(-33, 30), Vector2(0, 17), Vector2(15, 14), Vector2(16, 30), Vector2(33, 24)]:
		_flood(_front(place), Vector3(spot.x, 6.6, spot.y), Vector3(spot.x, 0.0, spot.y + 0.5), 15.0, 62.0, 7.0, Color(1.0, 0.86, 0.66))
	_use(_front(place), place, at + Vector3(0, 0, -0.95), at, _meal_words.bind(place), _eat.bind(place), 1.4)


func _hang_doors(place: StringName, door: Transform3D, wide: float, high: float, paint: Color) -> void:
	town.doors.hang(place, door, wide, high, paint, Shopkeepers.HOURS[place])
	Interiors.light_up(town.doors)
	town.fixtures.add(&"", door * Vector3(0, 0, -0.9), door * Vector3(0, 0, 1.0), town.burglary.door_words.bind(place), func() -> void: pass, 1.7)


func is_busy() -> bool:
	return _busy


# --- The customs house --------------------------------------------------------------------------------------------

func _declare() -> void:
	Events.message.emit(ANSWERS[_answer % ANSWERS.size()], 5.0)
	_answer += 1


## The barred door of the store.
func is_open() -> bool:
	return store_door != null and store_door.wanted > 0.5


func open(wide := true) -> void:
	store_door.wanted = 1.0 if wide else 0.0


func _store_words() -> Array:
	if at_the_store_door.is_valid():
		return at_the_store_door.call()
	return [] if is_open() or town.is_busy() else [&"", "The store of seized goods. Locked"]


func _store_used() -> void:
	if use_the_store_door.is_valid():
		use_the_store_door.call()


# --- The bar ------------------------------------------------------------------------------------------------------

func _drink_words() -> Array:
	var place := TarrowBar.PLACE
	if town.is_busy() or not town.is_open.call(place):
		return []
	var price := town.dearer(place, DRINK)
	return [&"interact", "A drink for %d marks" % price] if game.profile.money >= price else [&"", "A drink is %d marks" % price]


func _drink() -> void:
	if _busy or not game.profile.spend(town.dearer(TarrowBar.PLACE, DRINK)):
		return
	AudioDirector.play_ui(&"ui_spend")
	game.player.act(&"Consume", 2.0)
	game.player.health.heal(15.0)
	town.book.feel(&"tipsy", 2.5)
	town._feel()
	Events.message.emit("Selwyn Crake: Dark, flat and cold, like the water out there. To the ones on watch.", 4.0)


# --- The telescope ------------------------------------------------------------------------------------------------

## What is worth a look from the gallery, in the world: ships at their quays, or else the mouth of the harbour and the liner quay.
func sights() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for ship: StringName in TarrowTimes.SHIPS:
		if TarrowTimes.is_berthed(ship, game.profile.day, game.profile.hour):
			var entry: Dictionary = TarrowTimes.SHIPS[ship]
			var wall: Array = Tarrow.QUAYS[entry.quay]
			var at := SkelmarMap.at((wall[0] as Vector2).move_toward(wall[1], entry.along))
			out.append(Vector3(at.x, 14.0, at.y))
	for more: Vector2 in [Vector2(-1000, 2040), Vector2(-780, 1480)]:
		if out.size() < 2:
			var at := SkelmarMap.at(more)
			out.append(Vector3(at.x, 10.0, at.y))
	return out


## Her eye goes from sight to sight; then the picture is hers again. It stops at once if somebody hurts her.
func look_out() -> void:
	var before := get_viewport().get_camera_3d()
	if _busy or before == null:
		return
	_busy = true
	var player := game.player
	player.occupied = true
	var life: float = player.health.current
	# The ships lie on all sides of the tower, so the eye goes round it, just outside the rail: from one place the tower itself would be in the way.
	var middle := _front(TarrowControl.PLACE) * Vector3(TarrowControl.AXIS.x, TarrowControl.TOP + 1.45, TarrowControl.AXIS.z)
	var out := Vector2(TarrowControl.TELESCOPE.x - TarrowControl.AXIS.x, TarrowControl.TELESCOPE.z - TarrowControl.AXIS.z).length() + 1.4
	var around := func(look: Quaternion) -> Transform3D:
		var way := -Basis(look).z * Vector3(1, 0, 1)
		return Transform3D(Basis(look), middle + way.normalized() * out)
	var eye := Camera3D.new()
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	eye.fov = 15.0
	eye.near = 0.3
	eye.far = before.far
	add_child(eye)
	var views: Array[Quaternion] = []
	for at in sights():
		views.append(Basis.looking_at(at - middle, Vector3.UP).get_rotation_quaternion())
	eye.global_transform = around.call(views[0])
	eye.make_current()
	var gone := 0.0
	while gone < WATCHING * views.size() and player.health.current >= life and is_instance_valid(before):
		var i := mini(int(gone / WATCHING), views.size() - 1)
		var on := smoothstep(0.7, 1.0, gone / WATCHING - i) if i + 1 < views.size() else 0.0
		eye.global_transform = around.call(views[i].slerp(views[mini(i + 1, views.size() - 1)], on))
		gone += 0.0 if get_tree().paused else get_physics_process_delta_time()
		await get_tree().physics_frame
	if is_instance_valid(before):
		before.make_current()
	eye.queue_free()
	player.occupied = false
	_busy = false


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
		var words := _letters(64, 0.0031)
		words.horizontal_alignment = column[1]
		words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		words.transform = at * Transform3D(Basis.IDENTITY, Vector3(-column[0], 1.38, 0.03))
		words.visibility_range_end = 70.0
		_board.append(words)


func _letters(size: int, pixel: float) -> Label3D:
	var words := Label3D.new()
	words.font = UiStyle.strong()
	words.font_size = size
	words.pixel_size = pixel
	words.outline_size = 0
	words.line_spacing = 0.0
	words.modulate = LETTERS
	words.shaded = false
	words.double_sided = false
	add_child(words)
	return words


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
	for k in 2:  # one side of the lift says what comes, the other what goes
		var way: StringName = [&"in", &"out"][k]
		var text := "INWARD" if k == 0 else "OUTWARD"
		for row: Array in rows.filter(func(one: Array) -> bool: return one[2] == way).slice(0, 5):
			text += "\n%s  %s" % [clock_words(row[3]), SHIPS[row[1]]]
		_watch[k].text = text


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
