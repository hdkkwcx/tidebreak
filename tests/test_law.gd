extends PlaceCase
## The wrong side of the counter: rules of locks, safes and alarms, a burglary from the door to the morning after,
## the room behind the cabinet, and a night in the cell.

const ROOMS: Array[StringName] = [&"vesper", &"penrose", &"police_station"]


func test_a_steady_hand_opens_every_lock() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for grade in PinLock.ROOM.size():
		for go in 20:
			var lock := PinLock.make(grade, rng)
			var held := true
			for i in 6000:
				held = not lock.catches()
				if lock.step(1.0 / 60.0, held) == "open":
					break
			check(lock.is_open() and lock.slips == 0, "a lock of grade %d cannot be opened" % grade)
	var clumsy := PinLock.make(0, rng)
	var broken := 0
	for i in 3000:
		if clumsy.step(1.0 / 60.0, true) == "snap":
			broken += 1
	check(broken >= 3 and not clumsy.is_open(), "holding on breaks no picks")


func test_a_patient_ear_opens_every_safe() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for go in 40:
		var safe := SafeDial.make(rng)
		for i in 12000:
			var left := safe.ahead() if not safe.is_open() else 0
			var turn := 0.0 if left == 0 else safe.way() * (1.0 if left > 6 else 0.35)
			if safe.step(1.0 / 60.0, turn) == "open":
				break
		check(safe.is_open(), "safe %d stays shut: %s, mark %d" % [go, safe.numbers, safe.mark()])


func test_a_fitters_note_points_to_one_wire() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for go in 200:
		var box := AlarmBox.make(rng)
		check(box.wires.size() == 5 and box.right >= 0 and box.right < 5, "five wires")
		var seen := {}
		for wire in box.wires:
			seen[wire] = true
		check(seen.size() == 5, "a colour twice: %s" % [box.wires])
		var fits: Array[int] = []
		for i in 5:
			if _fits(box, i):
				fits.append(i)
		check(fits == [box.right], "'%s' fits %s of %s, not %d" % [box.note, fits, box.wires, box.right])


## Reads the note as a player would.
func _fits(box: AlarmBox, i: int) -> bool:
	if box.note.begins_with("Bell wire: next to the "):
		return i < 4 and box.note.begins_with("Bell wire: next to the %s one" % box.name_of(i + 1))
	if box.note.begins_with("The "):
		return i > 0 and box.note.begins_with("The %s wire" % box.name_of(i - 1))
	if box.note.begins_with("Leave alone"):
		return not box.note.contains(box.name_of(i))
	return box.note.begins_with("Bell is the %s from the left" % AlarmBox.PLACES[i])


func test_rooms_light_themselves() -> void:
	var world := await _open()
	var game := world.game
	world.day.hour = 14.0  # the shop is open
	var door := await _enter(&"vesper")
	game.player.place(door * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 3.0)))
	await physics_frames(70)
	var rooms := get_tree().get_nodes_in_group(&"room_paint")
	check(not rooms.is_empty(), "no room works out its own light")
	var inside: Array = game.town.company.call(&"vesper") + [game.town.keeper.call(&"vesper"), game.player]
	check(inside.size() == 4 and not null in inside, "Vesper's is open and somebody is missing: %s" % [inside])
	for person: Node in inside:
		for mesh: MeshInstance3D in person.find_children("*", "MeshInstance3D", true, false):
			check(mesh.layers & Interiors.INDOORS != 0, "the lamps miss %s of %s" % [mesh.name, person.name])
	for hour: float in [0.0, 1.0]:
		game.town.daylight = func() -> float: return hour
		game.town.shines_in = func(_out: Vector3) -> bool: return true
		game.town._tend_lamps()
		for room: MeshInstance3D in rooms:
			var paint: ShaderMaterial = room.material_override
			var place: StringName = room.get_meta(&"room")
			check(int(paint.get_shader_parameter("lamp_count")) > 0, "a room without lamps")
			var far := place != &"vesper" and hour == 0.0  # the nearest other room is 30 m away
			check(paint.shader == (Interiors.ROOM_FAR if far else Interiors.ROOM_PAINT), "%s has the wrong paint, daylight %.0f" % [place, hour])


func test_the_new_rooms_can_be_walked_and_used() -> void:
	var world := await _open()
	var game := world.game
	for place in ROOMS:
		var door := await _enter(place)
		check(game.places.has(place) and Places.TITLES.has(place), "%s is not on the map" % place)
		var space := game.player.get_world_3d().direct_space_state
		var shape := CapsuleShape3D.new()
		shape.radius = 0.3
		shape.height = 1.7
		var spots := 0
		for fixture in game.town.fixtures.all:
			if fixture.place != place:
				continue
			spots += 1
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = shape
			query.transform = Transform3D(Basis.IDENTITY, fixture.at + Vector3.UP * 0.95)
			query.collision_mask = 1
			var at := door.affine_inverse() * fixture.at
			var hits := space.intersect_shape(query)
			check(hits.is_empty(), "%s: something stands at %.2f, %.2f: %s" % [place, at.x, at.z, hits.map(func(hit: Dictionary) -> String: return str(hit.collider.name))])
		check(spots >= 7, "%s has only %d things to use" % [place, spots])


func test_a_burglary_from_the_lock_to_the_morning_after() -> void:
	var world := await _open()
	var game := world.game
	var book := game.town.book
	game.town._save()
	world.day.hour = 2.0
	game.profile.hour = 2.0
	var door := await _enter(&"vesper")
	await physics_frames(120)
	check(game.town.doors.is_locked(&"vesper"), "Vesper's stands open at two in the morning")
	game.player.place(door * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.05, -0.7)))
	await physics_frames(3)
	check(game.town.fixtures.prompt() != [] and game.town.fixtures.prompt()[0] == &"", "she can pick it without a wire: %s" % [game.town.fixtures.prompt()])
	book.put(&"pick", 2)
	check(game.town.fixtures.prompt()[0] == &"interact", "with a wire she still cannot: %s" % [game.town.fixtures.prompt()])
	game.town.fixtures.use()
	await _pick_it()
	check(game.town.doors.forced.has(&"vesper") and not game.player.occupied, "the lock is open, the door is not")
	await physics_frames(100)
	check(not game.town.doors.is_locked(&"vesper"), "the door stays shut")
	# Inside the alarm runs, and the night man walks.
	game.player.place(door * Transform3D(Basis(Vector3.UP, PI), Vector3(-6.4, 0.05, 9.6)))
	await physics_frames(60)
	var visit := game.town.burglary.visit
	check(visit != null and visit.fuse > 0.0, "no alarm runs")
	check(is_instance_valid(game.town.burglary.guard), "nobody watches at night")
	game.town.burglary.guard.queue_free()
	await physics_frames(2)
	await _use(_at(&"vesper", LawRooms.ALARM.x + 0.65, LawRooms.ALARM.z))
	var work := game.town.work
	check(work.visible and not get_tree().paused, "the wires stop the game or do not show")
	work._choice = work.box.right
	work._armed = true
	_press(work)
	await _until(func() -> bool: return not game.town.is_busy())
	check(visit.silent and visit.fuse < 0.0 and game.heat.level == 0, "the right wire does not silence it")
	# One case quietly, then the safe.
	game.player.crouching = true
	var case_at := _at(&"vesper", LawRooms.CASES[0].x + 1.3, LawRooms.CASES[0].z)
	await _use(case_at)
	await _until(func() -> bool: return not game.town.is_busy())
	check(book.has(&"hot_ring") == 1 and book.has(&"hot_chain") == 1, "the case gives nothing: %s" % book.bag())
	check((case_at.words.call() as Array).is_empty(), "the case can be emptied twice")
	await _use(_at(&"vesper", LawRooms.SAFE.x, 9.35))
	check(work.visible and work.kind == &"dial", "the safe has no dial")
	var before := game.profile.money
	for i in 12000:
		if work.dial.is_open():
			break
		var left := work.dial.ahead()
		work.advance(1.0 / 60.0, false, 0.0 if left == 0 else work.dial.way() * (1.0 if left > 6 else 0.35))
	await _until(func() -> bool: return not game.town.is_busy())
	check(book.has(&"hot_stones") == 1 and game.profile.money == before + Burglary.SAFE_CASH, "the safe is empty")
	# Away with it. Nobody saw her: the shop is shut, but Vesper does not know.
	game.player.place(door * Transform3D(Basis.IDENTITY, Vector3(0, 0.2, -45)))
	await physics_frames(60)
	check(game.town.burglary.visit == null and book.count(&"burglaries") == 1, "the visit never ends")
	check(game.town.is_closed(&"vesper") and not book.feels(&"cross_vesper"), "the morning after is wrong")
	check(not game.town.doors.forced.has(&"vesper"), "the lock is never mended")
	# Penrose takes it, five a day and no more.
	world.day.hour = 14.0
	game.profile.hour = 14.0
	game.town.host.who = &"penrose"
	var rows: Array = game.town._rows().filter(func(row: Dictionary) -> bool: return row.title.begins_with("Show the"))
	check(rows.size() == 3, "Penrose sees %d stolen things" % rows.size())
	before = game.profile.money
	rows[0].act.call()
	check(game.profile.money > before, "Penrose pays nothing")
	check(game.town._rows().all(func(row: Dictionary) -> bool: return not row.title.begins_with("Give the paper of")), "stolen goods as gifts")
	for item: StringName in [&"hot_ring", &"hot_chain", &"hot_stones"]:
		while book.take(item):
			pass


func test_the_bell_brings_the_constables_and_costs_a_friend() -> void:
	var world := await _open()
	var game := world.game
	var book := game.town.book
	world.day.hour = 2.0
	game.profile.hour = 2.0
	book.forget(&"shut_vesper")
	for i in 4:
		book.forget(StringName("case_%d" % i))
	book.grow(&"vesper", 12)
	var door := await _enter(&"vesper")
	game.town.doors.forced[&"vesper"] = true
	game.town.burglary._begin(&"vesper")
	game.player.crouching = false
	game.player.place(door * Transform3D(Basis(Vector3.UP, PI), Vector3(3.4, 0.05, 3.0)))
	await physics_frames(60)
	await _use(_at(&"vesper", LawRooms.CASES[2].x - 1.3, LawRooms.CASES[2].z))
	check(book.has(&"hot_ring") == 1, "breaking the glass gives nothing")
	game.town.burglary.visit.fuse = 0.05
	await physics_frames(30)
	check(game.heat.level == 2 and game.town.burglary.visit.rang, "the bell brings heat %d" % game.heat.level)
	check(Record.owed(book) > 0, "nothing is written down")
	game.player.place(door * Transform3D(Basis.IDENTITY, Vector3(0, 0.2, -45)))
	await physics_frames(60)
	check(book.feels(&"cross_vesper") and book.warmth(&"vesper") <= 4, "Vesper does not mind")
	# Taken at level two it is as it always was, but what she stole stays with them.
	game._on_arrested()
	check(book.has(&"hot_ring") == 0 and book.evidence().get(&"hot_ring", 0) == 1, "they let her keep it")
	check(not game.town.jail.is_held() and Record.owed(book) == 0, "a small arrest leads to a cell")
	book.evidence().clear()


func test_the_clock_opens_the_cabinet_and_nobody_finds_her_there() -> void:
	var world := await _open()
	var game := world.game
	var book := game.town.book
	world.day.hour = 14.0
	game.profile.hour = 14.0
	var door := await _enter(&"penrose")
	var clock := _at(&"penrose", 1.75, 9.0)
	await _use(clock)
	var work := game.town.work
	work.hour = Curios.WANTED - 1.0
	work._armed = true
	_press(work)
	await _until(func() -> bool: return not game.town.is_busy())
	check(book.count(&"cabinet") == 0, "the wrong hour opens it")
	await _use(clock)
	work.hour = Curios.WANTED + 0.03
	work._armed = true
	_press(work)
	await _until(func() -> bool: return not game.town.is_busy())
	check(book.count(&"cabinet") == 1 and game.town.curios.is_ajar(), "twenty past four does nothing")
	await physics_frames(300)
	# She can walk through the gap now.
	var body := CharacterBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 1
	var shape := CapsuleShape3D.new()
	shape.radius = 0.31
	shape.height = 1.78
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.89
	body.add_child(collider)
	add_child(body)
	var middle := (LawRooms.GAP.x + LawRooms.GAP.y) * 0.5
	body.global_position = door * Vector3(middle, 0.05, 9.0)
	await physics_frames(1)
	for i in 200:
		body.velocity = door.basis * Vector3(0, 0, 3.0)
		body.move_and_slide()
	check((door.affine_inverse() * body.global_position).z > 11.5, "the gap is blocked")
	body.queue_free()
	# Shut in behind it, a search ends sooner.
	game.player.place(door * Transform3D(Basis.IDENTITY, Vector3(3.7, 0.05, 11.75)))
	await physics_frames(3)
	game.town.fixtures.use()
	await physics_frames(330)
	check(game.town.curios.is_hidden(game.player.global_position), "she is not hidden")
	game.heat.raise_to(2, door * Vector3(0, 0, -20))
	await physics_frames(70)
	check(game.heat.ease > 2.5, "hiding there helps %.1f" % game.heat.ease)
	game.heat.clear()
	await _use(_at(&"penrose", 1.4, 12.7))
	await _until(func() -> bool: return not game.town.is_busy())
	check(book.has(&"sextant") == 1, "the crate is empty")


func test_a_night_in_the_cell_and_three_ways_out() -> void:
	var world := await _open()
	var game := world.game
	var book := game.town.book
	var jail := game.town.jail
	var door := await _enter(&"police_station")
	game.player.give(&"pistol", 20)
	# Bail.
	await _arrest(game, door)
	check(game.player.disarmed and game.player.weapon().id == &"fists", "she is armed in the cell")
	check(not _can_leave(door), "the cell stands open")
	check(game.town.is_open.call(&"police_station"), "nobody is at the desk")
	Record.add(book, &"assault")
	var sum := jail.bail()
	game.profile.earn(5000)
	var before := game.profile.money
	jail.pay_bail()
	check(game.profile.money == before - sum and not jail.is_held() and Record.owed(book) == 0, "bail is wrong")
	await physics_frames(200)
	check(not game.player.disarmed and _can_leave(door), "paid, and still inside")
	check(game.player.weapons.any(func(owned: Weapon) -> bool: return owned.id == &"pistol"), "her pistol is gone")
	# Waiting.
	await _arrest(game, door)
	for i in 4:
		Record.add(book, &"burglary")
	var owed := Record.owed(book)
	before = game.profile.money
	var hour := game.profile.hour
	jail.wait_it_out()
	await _until(func() -> bool: return not game.town.is_busy() and not jail.is_held())
	check(absf(fposmod(game.profile.hour - hour, 24.0) - Jail.SENTENCE) < 0.1, "a night lasts %.1f hours" % fposmod(game.profile.hour - hour, 24.0))
	check(Record.owed(book) == owed - owed / 2 and game.profile.money == before, "waiting costs money")
	# The lock.
	await _arrest(game, door)
	await _use(_at(&"police_station", 7.9, 10.35))
	jail._looking = false
	jail._clock = 60.0
	await _pick_it(true)
	check(jail.loose, "the cell stays locked")
	await physics_frames(200)
	check(_can_leave(door), "picked, and still shut")
	game.player.place(door * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, -8)))
	await physics_frames(5)
	check(not jail.is_held() and book.count(&"escapes") == 1 and game.heat.level == 0, "the escape is wrong")
	check(book.count(&"crime_escape") == 1, "nobody writes it down")
	# Seen on her way out.
	await _enter(&"police_station")
	await _arrest(game, door)
	jail._picked = true
	jail.loose = true
	jail._looking = true
	jail._clock = 60.0
	game.player.place(door * Transform3D(Basis.IDENTITY, Vector3(2.0, 0.1, 5.0)))
	await physics_frames(200)
	check(game.heat.level >= 3 and not jail.is_held(), "the sergeant sees nothing: heat %d" % game.heat.level)
	game.heat.clear()
	game.dispatch.stand_down()
	Record.settle(book)


func test_three_nights_work_lift_the_grating() -> void:
	var world := await _open()
	var game := world.game
	var book := game.town.book
	var door := await _enter(&"police_station")
	for night in Jail.GRATING:
		await _arrest(game, door)
		var grating := _at(&"police_station", Curios.CELL.x, Curios.CELL.z)
		await _use(grating)
		await _until(func() -> bool: return not game.town.is_busy())
		check(book.count(&"grating") == night + 1, "night %d: no progress" % night)
		if night < Jail.GRATING - 1:
			check(grating.words.call()[0] == &"", "all in one night")
			game.town.jail.release()
	await _use(_at(&"police_station", Curios.CELL.x, Curios.CELL.z))
	await _until(func() -> bool: return not game.town.is_busy())
	await physics_frames(5)
	check(world.city.map.interior_at(game.player.global_position) == &"penrose", "the drain leads elsewhere")
	check(not game.town.jail.is_held() and book.count(&"cabinet") == 1, "out, but not free")
	check(_at(&"penrose", Curios.HATCH.x, Curios.HATCH.z).words.call()[0] == &"interact", "no way back down")
	Record.settle(book)


func test_no_cell_in_the_middle_of_a_job_and_the_book_is_saved() -> void:
	var world := await _open()
	var game := world.game
	var book := game.town.book
	book.sway(&"exchange", -6)
	check(book.standing(&"exchange") <= -6, "nobody minds")
	check(game.town.dearer(&"vesper", 100) > 100, "prices do not care")
	check(game.heat.patience.call(game.places[&"vesper"].origin) < 1.0, "they wait as long as ever to call")
	game.profile.day += 6
	check(book.standing(&"exchange") == 0, "they never forget")
	game.profile.day -= 6
	book.evidence()[&"hot_watch"] = 1
	Record.add(book, &"theft")
	var copy := Profile.new()
	copy.town = bytes_to_var(var_to_bytes(game.profile.town))
	var again := TownBook.of(copy)
	check(again.evidence().get(&"hot_watch", 0) == 1 and Record.owed(again) == Record.owed(book), "the record is not saved")
	Record.settle(book)
	book.evidence().clear()


# ---- hands -----------------------------------------------------------------------------------------------------------

func _at(place: StringName, x: float, z: float) -> Fixtures.Fixture:
	var spot: Vector3 = (_world.city.map.interiors[place].door as Transform3D) * Vector3(x, 0, z)
	for fixture in _world.game.town.fixtures.all:
		if fixture.place == place and fixture.at.distance_to(spot) < 0.02:
			return fixture
	check(false, "nothing to use in %s at %.2f, %.2f" % [place, x, z])
	return null


func _press(work: FineWork) -> void:
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	work._unhandled_input(event)


func _until(done: Callable) -> void:
	for i in 3000:
		if done.call():
			return
		await physics_frames(1)
	check(false, "it never ends")


## A steady hand at the lock now open on the screen.
func _pick_it(in_cell := false) -> void:
	var town := _world.game.town
	await physics_frames(2)
	check(town.work.visible and town.work.kind == &"lock", "no lock to work at")
	for i in 6000:
		if town.work.pins.is_open():
			break
		town.work.advance(1.0 / 60.0, not town.work.pins.catches(), 0.0)
	await _until(func() -> bool: return not town.is_busy())
	check(in_cell or town.book.has(&"pick") > 0, "a steady hand breaks its wire")


func _arrest(game: Game, door: Transform3D) -> void:
	game.player.place(door * Transform3D(Basis.IDENTITY, Vector3(0, 0.2, -10)))
	game.heat.raise_to(3, game.player.global_position)
	game._on_arrested()
	await physics_frames(80)
	check(game.town.jail.is_held() and game.heat.level == 0, "level three ends in no cell")
	check(_world.city.map.interior_at(game.player.global_position) == &"police_station", "the cell is elsewhere")


## Whether somebody of her size can get from the cell into the hall.
func _can_leave(door: Transform3D) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	for z: float in [10.4, 10.0, 9.65, 9.3, 8.9]:
		query.transform = Transform3D(Basis.IDENTITY, door * Vector3(7.9, 0.98, z))
		if not _world.game.player.get_world_3d().direct_space_state.intersect_shape(query).is_empty():
			return false
	return true
