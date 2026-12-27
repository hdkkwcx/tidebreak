class_name Cinema
extends TownPart
## Lamplight Cinema: tickets, four films that go round by day and hour, the projection room, and the roof above it all,
## where nobody looks for her and the sign has been dark for years. An hour of the town is a film of two minutes.

const SHOWS: Array[float] = [13.5, 15.5, 17.5, 19.5, 21.5, 23.0]
const RUNS := 1.0  # hours
const LATE := 0.6  # until then she is still let in
const TICKET := 12
const PAID := 150  # for the sign
const ROOF := 20.9
const HUT := Vector3(8.4, ROOF, 12.2)
const CHAIR := Vector3(4.4, ROOF, 7.4)
const LETTERS := "LAMPLIGHT"
## What is wrong with the sign, and the letters it keeps dark. Until then it says LAMP.
const FAULTS := [["The gulls have been at the wire", [4, 5]], ["The tube has come out of its clip", [6]], ["A fuse, and a nest on top of it", [7, 8]]]
const SCREEN := Rect2(-3.0, 0.62, 6.0, 3.375)  # on the back wall
const DOOR := Vector3(2.5, 0.0, 5.55)  # hinge of the projection room's door

var view := FilmView.new()

var _door := Transform3D.IDENTITY
var _sheet: MeshInstance3D
var _glass: StandardMaterial3D
var _light := SubViewport.new()
var _paper := Control.new()
var _reel := FilmReel.new()
var _shown := &""
var _sound: AudioStreamPlayer3D
var _letters: Dictionary[int, Label3D] = {}
var _hinge := Node3D.new()
var _shape := CollisionShape3D.new()
var _unlocked := false
var _open := 0.0
var _wait := 0.0
var _seated := false


func _ready() -> void:
	add_child(view)


func fit(rooms: Dictionary) -> void:
	if not rooms.has(&"cinema"):
		return
	_door = rooms[&"cinema"].door
	_build_sheet()
	_build_door()
	_build_roof()
	town._spot(&"cinema", [-5.75, 3.2, -7.6, 3.2], town._served.bind(&"cinema", "Talk to Nadia Ferrant"), town._talk.bind(&"nadia"), 1.1)
	town._spot(&"cinema", [8.4, 5.55, 8.4, 6.4], town._always.bind("Read what is on"), _read_board, 0.9)
	for seat: Vector3 in [Vector3(1.3, 0, 8.7), Vector3(-1.3, 0, 10.2), Vector3(1.3, 0, 11.7)]:
		town._spot(&"cinema", [0.0, seat.z, seat.x, seat.z], _seat_words, _watch.bind(seat), 0.7)
	town._spot(&"cinema", [3.3, 4.95, 2.4, 4.95], _door_words, _try_door, 0.8).hunted = true
	town._spot(&"cinema", [0.35, 5.2, -0.4, 6.0], town._always.bind("Look at the projector"), _look, 0.7)
	town._spot(&"cinema", [-1.6, 4.95, -2.4, 4.95], _ladder_words, _climb, 0.8).hunted = true
	_up(HUT.x, HUT.z - 1.95, HUT.x, HUT.z, func() -> Array: return [] if town.is_busy() else [&"interact", "Go down"], func() -> void: town.go_below(&"cinema", Vector3(-1.4, 0, 4.95)), 0.9).hunted = true
	_up(CHAIR.x + 0.95, CHAIR.z, CHAIR.x, CHAIR.z, _chair_words, _rest, 0.8).hunted = true
	for i in FAULTS.size():
		_up(_fault_x(i), 2.5, _fault_x(i), 1.3, _mend_words.bind(i), _mend.bind(i), 0.85)


func _up(x: float, z: float, to_x: float, to_z: float, words: Callable, use: Callable, reach: float) -> Fixtures.Fixture:
	return town.fixtures.add(&"cinema", _door * Vector3(x, ROOF, z), _door * Vector3(to_x, ROOF, to_z), words, use, reach)


func is_busy() -> bool:
	return _seated


func ease_of_search() -> float:
	return Curios.HIDDEN if is_on_roof(game.player.global_position) else 1.0


func is_on_roof(at: Vector3) -> bool:
	if _sheet == null:
		return false
	var here := _door.affine_inverse() * at
	return absf(here.x) < 12.3 and here.z > 0.0 and here.z < 18.5 and here.y > ROOF - 0.5 and here.y < ROOF + 4.0


# ---- what is on ----------------------------------------------------------------------------------------------------------

static func film_of(day: int, show: int) -> StringName:
	return FilmReel.ORDER[posmod(day + show, FilmReel.ORDER.size())]


## The film that she would see now: {film, start, wait, into}, the last two in hours. Empty after the last one.
static func next_show(day: int, hour: float) -> Dictionary:
	for i in SHOWS.size():
		if hour < SHOWS[i] + LATE and hour >= 6.0:
			return {"film": film_of(day, i), "start": SHOWS[i], "wait": maxf(SHOWS[i] - hour, 0.0), "into": maxf(hour - SHOWS[i], 0.0)}
	return {}


## The film that runs at this moment, and how many seconds of it are gone.
static func running(day: int, hour: float) -> Array:
	for i in SHOWS.size():
		if hour >= SHOWS[i] and hour < SHOWS[i] + RUNS:
			return [film_of(day, i), (hour - SHOWS[i]) / RUNS * FilmReel.LONG]
	return []


func rows(who: StringName) -> Array:
	if who != &"nadia":
		return []
	var out: Array = []
	var next := next_show(game.profile.day, game.profile.hour)
	if town.book.count(&"ticket") > 0:
		out.append(Town._row("A ticket", "It is in your pocket. Any seat, any film.", "Yours", Callable(), false))
	elif next.is_empty():
		out.append(Town._row("A ticket", "The last film has begun. Tomorrow from half past one.", "", Callable(), false))
	else:
		var one: Dictionary = FilmReel.FILMS[next.film]
		out.append(Town._row("A ticket: %s" % one.title, "%s %s" % ["At %s." % Doors.clock(next.start) if next.wait > 0.0 else "It has just begun.", one.detail], str(price()), _buy, game.profile.money >= price()))
	if town.book.count(&"sign") == FAULTS.size() and town.book.count(&"sign_paid") == 0:
		out.append(Town._row("About the sign", "All nine letters.", "", _be_paid))
	elif town.book.count(&"sign") < FAULTS.size():
		out.append(Town._row("Ask about the sign", "Outside it says LAMP.", "", func() -> String: return "Four letters out of nine. I had a man look at it. He looked at it. There is a ladder in the projection room, if you are the sort who mends things."))
	return out


func price() -> int:
	return roundi(town.dearer(&"cinema", TICKET) * (0.5 if town.book.rank(&"nadia") >= TownBook.FRIEND else 1.0))


func _buy() -> String:
	if town.book.count(&"ticket") > 0 or not game.profile.spend(price()):
		return ""
	town.book.add(&"ticket")
	AudioDirector.play_ui(&"ui_spend")
	town.warm(&"nadia", 1, &"ticket")
	town._save()
	return "Through the curtain, any seat. Not the third from the left in the second row. It has opinions."


func _read_board() -> void:
	var lines: Array[String] = []
	for i in SHOWS.size():
		if game.profile.hour < SHOWS[i] + LATE or game.profile.hour < 6.0:
			lines.append("%s  %s" % [Doors.clock(SHOWS[i]), FilmReel.title(film_of(game.profile.day, i))])
	Events.message.emit("Today: " + "; ".join(lines) + "." if not lines.is_empty() else "The board has been wiped for tomorrow.", 7.0)


# ---- in the seat -----------------------------------------------------------------------------------------------------------

func _seat_words() -> Array:
	if town.is_busy() or not town.is_open.call(&"cinema") or game.director.mission:
		return []
	if town.book.count(&"ticket") == 0:
		return [&"", "Nadia sells the tickets, by the door"]
	var next := next_show(game.profile.day, game.profile.hour)
	if next.is_empty():
		return [&"", "The last film is nearly over"]
	return [&"interact", "Take a seat. %s" % ("The film begins at %s" % Doors.clock(next.start) if next.wait > 0.02 else "The film has begun")]


func _watch(seat: Vector3) -> void:
	var next := next_show(game.profile.day, game.profile.hour)
	if _seated or next.is_empty() or town.book.count(&"ticket") == 0:
		return
	_seated = true
	town.book.add(&"ticket", -1)
	game.player.take_seat(town._seat(&"cinema", seat, 180.0))
	AudioDirector.play_ui(&"cloth")
	if next.wait > 0.02:
		await town.pass_time(next.wait, func() -> void: pass)
	_hush()
	view.run(next.film, float(next.into) / RUNS * FilmReel.LONG, game.player.global_position)
	var seen: Array = await view.finished
	await town.pass_time(maxf(float(seen[1]) / FilmReel.LONG * RUNS, 0.05), func() -> void: pass)
	if seen[0]:
		_keep_stub(next.film)
	_seated = false
	town._save()


## Four different stubs are a poster, which Nadia had put by.
func _keep_stub(film: StringName) -> void:
	var book := town.book
	book.add(StringName("stub_%s" % film))
	town.warm(&"nadia", 1, &"film")
	var many := stubs()
	if many < FilmReel.ORDER.size():
		game.hud.announce(FilmReel.title(film), "Lamplight Cinema", "%d of %d ticket stubs" % [many, FilmReel.ORDER.size()])
	elif book.count(&"poster") == 0:
		book.add(&"poster")
		for home: StringName in HomePieces.SPOTS:
			town.life.homes.give(home, &"picture_lamplight")
		AudioDirector.play_ui(&"ui_notify")
		game.hud.announce("All four films", "Lamplight Cinema", "Nadia has kept a poster for your wall at home")


func stubs() -> int:
	return FilmReel.ORDER.filter(func(film: StringName) -> bool: return town.book.count(StringName("stub_%s" % film)) > 0).size()


# ---- the projection room ----------------------------------------------------------------------------------------------------

func _door_words() -> Array:
	if town.is_busy() or game.director.mission or _open > 0.0:
		return []
	if town.book.rank(&"nadia") >= TownBook.CLOSE or _unlocked:
		return [&"interact", "Projection room"]
	if game.heat.level > 0:
		return []
	return [&"interact", "Projection room. Pick the lock"] if town.book.has(&"pick") > 0 else [&"", "Projection room. Nadia has the key"]


func _try_door() -> void:
	if town.book.rank(&"nadia") < TownBook.CLOSE and not _unlocked:
		if not await town.burglary.pick_lock("The projection room", 1):
			return
	_unlocked = true
	AudioDirector.play_at(&"cabinet_slide", _hinge.global_position + Vector3.UP)


func _look() -> void:
	Events.message.emit(["It is older than Nadia, and better oiled. A card says: DO NOT KICK. Below, in pencil: LEFT SIDE.", "Reels in flat tins. 'Keeper', 'Clock', 'Door', 'Island'. A fifth one is labelled 'NO'.", "Through the little window one sees the backs of everybody's heads. They lean in at the same moment."][town.book.add(&"projector") % 3], 5.0)


func _ladder_words() -> Array:
	if town.is_busy() or game.director.mission:
		return []
	return [&"interact", "Climb up to the roof"] if game.heat.level == 0 or game.heat.unseen_for > 3.0 else [&"", "They would see you go up"]


func _climb() -> void:
	await town.go_below(&"cinema", Vector3(HUT.x, ROOF, HUT.z - 2.4))
	if town.book.add(&"cinema_roof") == 1:
		Events.message.emit("Chimneys, washing, the whole harbour. Nobody ever looks up here, not even for you.", 5.0)
		town._save()


# ---- on the roof --------------------------------------------------------------------------------------------------------------

func _chair_words() -> Array:
	if town.is_busy():
		return []
	if game.heat.level == 0:
		return [&"interact", "Sit for an hour"]
	return [&"interact", "Lie low for an hour"] if game.heat.unseen_for > 5.0 else [&"", "They are too close. Wait a moment"]


func _rest() -> void:
	await town.lie_low()
	Events.message.emit(["Somewhere below, a whole room laughs at once.", "The noon ferry goes out. From here one can tell the time by how late it is.", "A gull has decided that you are furniture."][town.book.add(&"roof_hours") % 3], 4.0)


func _key(i: int) -> StringName:
	return StringName("sign_%d" % i)


func _mend_words(i: int) -> Array:
	return [] if town.is_busy() or town.book.count(_key(i)) > 0 else [&"interact", "%s. Mend it" % FAULTS[i][0]]


func _mend(i: int) -> void:
	if not await town.hold(3.5, &"Fixing_Kneeling") or town.book.count(_key(i)) > 0:
		return
	town.book.add(_key(i))
	AudioDirector.play_ui(&"ui_notify")
	if town.book.add(&"sign") == FAULTS.size():
		town.warm(&"nadia", 4)
		game.hud.announce("LAMPLIGHT", "All nine letters", "Nadia should see this")
	else:
		Events.message.emit("%s: it buzzes, thinks about it, and stays on." % " and ".join(FAULTS[i][1].map(func(k: int) -> String: return LETTERS[k])), 3.0)
	_light_letters()
	town._save()


func _be_paid() -> String:
	if town.book.count(&"sign_paid") > 0:
		return ""
	town.book.add(&"sign_paid")
	game.profile.earn(PAID)
	AudioDirector.play_ui(&"ui_spend")
	town._save()
	return "I went out to post a letter, and there it was, all of it. I had forgotten the G. Here, this is what the man would have cost me, had he done it."


## Where one kneels for it, in the middle of its letters.
static func _fault_x(i: int) -> float:
	return (_letter_x(FAULTS[i][1][0]) + _letter_x(FAULTS[i][1][-1])) * 0.5


static func _letter_x(i: int) -> float:
	return (4.0 - i) * 1.75


func _light_letters() -> void:
	var night := game.profile.hour > 18.4 or game.profile.hour < 6.2
	var dark: Array = []
	for i in FAULTS.size():
		if town.book.count(_key(i)) == 0:
			dark.append_array(FAULTS[i][1])
	for i in _letters:
		var works := not i in dark
		_letters[i].modulate = Color(2.6, 1.25, 0.38) if night and works else Color(0.62, 0.52, 0.38) if works else Color(0.20, 0.18, 0.17)


# ---- as time goes by ------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _sheet == null:
		return
	if _open < 1.0 and _unlocked:
		_open = minf(_open + delta * 1.4, 1.0)
		_hinge.transform.basis = _door.basis * Basis(Vector3.UP, deg_to_rad(-94.0) * smoothstep(0.0, 1.0, _open))
		_shape.disabled = true
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.4
	_light_letters()
	var here := game.player.global_position
	var inside: bool = game.map.interior_at(here) == &"cinema"
	if _unlocked and not inside and here.distance_to(_door.origin) > 14.0 and not is_on_roof(here):  # Nadia locks up behind her
		_unlocked = false
		_open = 0.0
		_hinge.transform.basis = _door.basis
		_shape.disabled = false
	var now := running(game.profile.day, game.profile.hour) if inside and not view.visible and town.is_open.call(&"cinema") else []
	if now.is_empty():
		_hush()
	elif _shown != now[0]:
		_shown = now[0]
		_glass.albedo_color = Color(1.25, 1.25, 1.25)
		_glass.albedo_texture = _light.get_texture()
		_light.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_sound = AudioDirector.play_record(FilmReel.FILMS[_shown].music, self, 24.0)
		if _sound:
			_sound.global_position = _door * Vector3(0, 2.5, 16.2)


func _process(_delta: float) -> void:
	if _shown != &"":
		_paper.queue_redraw()


func _hush() -> void:
	if _shown == &"":
		return
	_shown = &""
	_glass.albedo_texture = null
	_glass.albedo_color = Color(0.20, 0.19, 0.18)
	_light.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if is_instance_valid(_sound):
		_sound.queue_free()


# ---- what is built here and not by the room -----------------------------------------------------------------------------------------

## The sheet on the back wall. It is drawn small, and only while she is in the house and a film runs.
func _build_sheet() -> void:
	_light.size = Vector2i(640, 360)
	_light.disable_3d = true
	_light.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_light)
	_paper.size = Vector2(640, 360)
	_paper.draw.connect(func() -> void:
		var now := running(game.profile.day, game.profile.hour)
		if not now.is_empty():
			_reel.paint(_paper, Rect2(0, 0, 640, 360), now[0], now[1]))
	_light.add_child(_paper)
	_glass = StandardMaterial3D.new()
	_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glass.albedo_color = Color(0.20, 0.19, 0.18)
	var quad := QuadMesh.new()
	quad.size = SCREEN.size
	_sheet = MeshInstance3D.new()
	_sheet.mesh = quad
	_sheet.material_override = _glass
	_sheet.visibility_range_end = 40.0
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sheet)
	_sheet.global_transform = _door * Transform3D(Basis(Vector3.UP, PI), Vector3(SCREEN.get_center().x, SCREEN.get_center().y, 16.82))


func _build_door() -> void:
	_hinge.transform = _door * Transform3D(Basis.IDENTITY, DOOR)
	add_child(_hinge)
	var made := MeshBatch.new()
	made.box(Transform3D.IDENTITY, Vector3(-0.04, 0.02, -1.2), Vector3(0.02, 2.15, 0.0), MeshBatch.tint(Color(0.16, 0.30, 0.31), 11))
	made.box(Transform3D.IDENTITY, Vector3(0.02, 0.98, -1.12), Vector3(0.07, 1.04, -0.98), MeshBatch.tint(Color(0.72, 0.56, 0.28), 11))
	made.box(Transform3D.IDENTITY, Vector3(0.02, 1.5, -0.85), Vector3(0.028, 1.68, -0.35), MeshBatch.tint(Color(0.80, 0.76, 0.66), 11))
	_hinge.add_child(RecordShop._shown(made, 40.0))
	var body := StaticBody3D.new()
	body.name = "ProjectionRoomDoor"
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(0.1, 2.2, 1.2)
	_shape.shape = box
	_shape.position = Vector3(0, 1.1, -0.6)
	body.add_child(_shape)
	_hinge.add_child(body)


func _build_roof() -> void:
	var made := MeshBatch.new()
	var iron := Color(0.20, 0.20, 0.21)
	var put := func(low: Vector3, high: Vector3, colour: Color) -> void: made.box(Transform3D.IDENTITY, low, high, MeshBatch.tint(colour, 11))
	var solid := StaticBody3D.new()
	solid.name = "CinemaRoof"
	solid.collision_mask = 0
	var bar := func(low: Vector3, high: Vector3) -> void:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = high - low
		shape.shape = box
		shape.position = (low + high) * 0.5
		solid.add_child(shape)
	# The scaffold for the sign.
	for y: float in [1.55, 3.55]:
		put.call(Vector3(-8.2, y, 1.26), Vector3(8.2, y + 0.08, 1.34), iron)
	for i in 6:
		var x := -8.0 + i * 3.2
		put.call(Vector3(x - 0.04, 0, 1.36), Vector3(x + 0.04, 3.7, 1.44), iron)
		made.box(Transform3D(Basis(Vector3.RIGHT, -0.55), Vector3(x, 0, 2.02)), Vector3(-0.03, 0, -0.03), Vector3(0.03, 1.9, 0.03), MeshBatch.tint(iron, 11))
	bar.call(Vector3(-8.2, 0, 1.2), Vector3(8.2, 3.7, 1.5))
	for i in FAULTS.size():  # a grey box and a cable where something is wrong
		put.call(Vector3(_fault_x(i) - 0.2, 0.75, 1.44), Vector3(_fault_x(i) + 0.2, 1.3, 1.6), Color(0.46, 0.48, 0.47))
		put.call(Vector3(_fault_x(i) - 0.02, 1.3, 1.46), Vector3(_fault_x(i) + 0.02, 1.6, 1.5), Color(0.08, 0.08, 0.08))
	# The hut over the ladder.
	var hut := HUT - Vector3(0, ROOF, 0)
	put.call(hut + Vector3(-1.0, 0, -1.0), hut + Vector3(1.0, 2.35, 1.0), Color(0.66, 0.60, 0.50))
	put.call(hut + Vector3(-1.15, 2.35, -1.2), hut + Vector3(1.15, 2.47, 1.15), Color(0.34, 0.32, 0.30))
	put.call(hut + Vector3(-0.45, 0.02, -1.03), hut + Vector3(0.45, 2.05, -1.0), Color(0.16, 0.30, 0.31))
	put.call(hut + Vector3(0.28, 0.98, -1.08), hut + Vector3(0.38, 1.04, -1.03), Color(0.72, 0.56, 0.28))
	bar.call(hut + Vector3(-1.0, 0, -1.0), hut + Vector3(1.0, 2.4, 1.0))
	# Nadia's deck chair, a crate, a cup, and basil in tins.
	var chair := CHAIR - Vector3(0, ROOF, 0)
	var stripes := [Color(0.72, 0.36, 0.20), Color(0.84, 0.78, 0.64)]
	for i in 6:
		made.box(Transform3D(Basis(Vector3.RIGHT, 0.62), chair + Vector3(-0.3 + i * 0.1, 0.38, 0.30)), Vector3(0, -0.12, -0.02), Vector3(0.1, 0.82, 0.0), MeshBatch.tint(stripes[i % 2], 11))
		put.call(chair + Vector3(-0.3 + i * 0.1, 0.32, -0.42), chair + Vector3(-0.2 + i * 0.1, 0.34, 0.32), stripes[i % 2])
	for x: float in [-0.36, 0.30]:
		made.box(Transform3D(Basis(Vector3.RIGHT, 0.62), chair + Vector3(x, 0.30, 0.34)), Vector3(0, -0.35, -0.03), Vector3(0.06, 0.98, 0.03), MeshBatch.tint(Color(0.56, 0.40, 0.24), 11))
		made.box(Transform3D(Basis(Vector3.RIGHT, -0.7), chair + Vector3(x, 0.02, 0.4)), Vector3(0, 0, -0.03), Vector3(0.06, 0.95, 0.03), MeshBatch.tint(Color(0.50, 0.35, 0.21), 11))
	bar.call(chair + Vector3(-0.4, 0, -0.5), chair + Vector3(0.4, 0.5, 0.75))
	put.call(chair + Vector3(-1.15, 0, -0.2), chair + Vector3(-0.65, 0.4, 0.3), Color(0.52, 0.38, 0.23))
	made.column(Transform3D(Basis.IDENTITY, chair + Vector3(-0.9, 0.4, 0.05)), 0.04, 0.045, 0.0, 0.09, 10, MeshBatch.tint(Color(0.84, 0.80, 0.72), 11), true)
	for i in 5:
		var at := Transform3D(Basis.IDENTITY, Vector3(2.0 + i * 0.42, 0, 9.4 + 0.12 * (i % 2)))
		made.column(at, 0.13, 0.13, 0.0, 0.27, 12, MeshBatch.tint([Color(0.62, 0.30, 0.18), Color(0.24, 0.42, 0.42), Color(0.72, 0.58, 0.28)][i % 3], 11), true)
		made.column(at, 0.20, 0.09, 0.27, 0.52, 9, MeshBatch.tint(Color(0.20, 0.34, 0.14), 11), true)
	var node := RecordShop._shown(made, 260.0)
	add_child(node)
	node.global_transform = _door * Transform3D(Basis.IDENTITY, Vector3(0, ROOF, 0))
	node.add_child(solid)
	for i in LETTERS.length():
		var letter := Label3D.new()
		letter.text = LETTERS[i]
		letter.font = UiStyle.title()
		letter.font_size = 128
		letter.outline_size = 0
		letter.pixel_size = 1.75 / 92.0
		letter.double_sided = true
		letter.visibility_range_end = 480.0
		letter.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(_letter_x(i), 2.6, 1.2))
		node.add_child(letter)
		_letters[i] = letter
	_light_letters()
