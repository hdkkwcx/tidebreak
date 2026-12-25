extends TestCase
## Hollin Road High School: the campus and its rooms, the timetable, and the rule that weapons stay away and nobody is hurt there.

const SAVE := "user://school_test.save"
const TICKS := 120

var _world: PortMaren
var _site: WorldMap.Site


## The game with the player at a place of the site. Kept from test to test, as building two islands takes a while.
func _at(place: Vector3, hour := 10.0, day := 1) -> PortMaren:
	if _world == null:
		PortMaren.alone = false
		_world = PortMaren.new()
		_world.game.director.save_path = SAVE
		_world.game.profile.finished.append(Story.ORDER[-1])
		add_child(_world)
		PortMaren.alone = true
		_world.day.hours_per_second = 0.0
		_world.load_around(Vector3(4868.0, 0.0, -66.0))  # brings the second island in
	_site = SchoolRule.site
	if _site == null:
		return _world
	_world.day.weather.set_now(&"clear", false)
	_world.day.hour = hour
	_world.game.profile.hour = hour
	_world.game.profile.day = day
	var at := _site.front * place
	_world.load_around(at)
	_world.game.player.place(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.3))
	await physics_frames(5)
	return _world


func _exit_tree() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func _clear_people() -> void:
	var population := _world.game.population
	population.max_people = 0
	for person in population.people:
		person.queue_free()
	population.people.clear()
	await physics_frames(3)


func _pupil(place: Vector3) -> Pedestrian:
	var person := Pedestrian.new()
	var rng := RandomNumberGenerator.new()
	person.model = CharacterModel.create(CharacterModel.random_look(rng, &"pupil"))
	person.position = _site.front * place
	_world.add_child(person)
	return person


func _bystander(place: Vector3) -> Pedestrian:
	var person := Pedestrian.new()
	person.position = _site.front * place
	_world.add_child(person)
	return person


func _well(person: Pedestrian) -> bool:
	return person.mood != Pedestrian.Mood.DOWN and person.health.current == person.health.maximum


func _on_campus() -> Array[Pedestrian]:
	return _world.game.population.people.filter(func(person: Pedestrian) -> bool: return SchoolRule.covers(person.global_position))


func test_the_campus_is_placed_and_level() -> void:
	await _at(Vector3(0, 0, 10))
	check(_site != null, "there is no school")
	if _site == null:
		return
	check(_site.width == 200.0 and _site.depth == 180.0, "it is %s by %s" % [_site.width, _site.depth])
	for x in range(-96, 97, 16):
		for z in range(4, 178, 12):
			var at := _site.front * Vector3(x, 0, z)
			var off := _world.skelmar.map.height(at.x, at.z) - _site.front.origin.y
			check(absf(off) < 0.3, "the ground at %d, %d is %.2f m off" % [x, z, off])
	check(SchoolRule.covers(_site.front * Vector3(0, 0, 60)) and SchoolRule.covers(_site.front * Vector3(-28, 0, 141)), "the campus is not inside its gates")
	check(not SchoolRule.covers(_site.front * Vector3(0, 0, 1.5)), "the pavement counts as the campus")
	var bays := _world.skelmar.map.parking.filter(func(bay: Transform3D) -> bool: return SchoolRule.covers(bay.origin))
	check(bays.size() >= 8, "%d cars can stand in the car park" % bays.size())


## By foot along points of the site, held at walking pace with the stick.
func _walk(points: Array[Vector3]) -> String:
	var ines := _world.game.player
	ines.place(Transform3D(Basis.IDENTITY, _site.front * points[0] + Vector3.UP * 0.2))
	await physics_frames(10)
	for i in range(1, points.size()):
		var goal := _site.front * points[i]
		var away := INF
		for tick in TICKS * 14:
			var way := goal - ines.global_position
			away = Vector2(way.x, way.z).length()
			if away < 0.35:
				break
			ines.rig.yaw = atan2(-way.x, -way.z)
			Input.action_press(&"move_forward")
			await get_tree().physics_frame
		Input.action_release(&"move_forward")
		if away >= 0.35:
			return "stuck %.1f m before %s, at %s" % [away, points[i], _site.front.affine_inverse() * ines.global_position]
	return ""


func test_she_can_walk_through_every_door() -> void:
	await _at(Vector3(0, 0, 2))
	await _clear_people()
	var stuck := await _walk([Vector3(0, 0, 1.6), Vector3(0, 0, 34), Vector3(0, 0, 41)])
	check(stuck == "", "to the hall: " + stuck)
	check(_inside() == &"school_hall", "she is in %s" % _inside())
	stuck = await _walk([Vector3(0, 0, 41), Vector3(0, 0, 47.8), Vector3(15.5, 0, 47.8)])
	check(stuck == "", "along the corridor: " + stuck)
	check(_inside() == &"school_corridor", "she is in %s" % _inside())
	stuck = await _walk([Vector3(15.55, 0, 47.8), Vector3(15.6, 0, 43.4)])
	check(stuck == "", "to the classroom: " + stuck)
	check(_inside() == &"school_classroom", "she is in %s" % _inside())
	stuck = await _walk([Vector3(0, 0, 47.8), Vector3(0, 0, 53), Vector3(-8, 0, 60), Vector3(-8, 0, 76), Vector3(-4.2, 0, 78), Vector3(-4.2, 0, 86)])
	check(stuck == "", "over the courtyard to the canteen: " + stuck)
	check(_inside() == &"school_canteen", "she is in %s" % _inside())
	stuck = await _walk([Vector3(43, 0, 70), Vector3(43, 0, 76), Vector3(52, 0, 76)])
	check(stuck == "", "to the gym: " + stuck)
	check(_inside() == &"school_gym", "she is in %s" % _inside())


func _inside() -> StringName:
	return _world.atlas.interior_at(_world.game.player.global_position + Vector3.UP)


func test_weapons_stay_in_the_bag_inside_the_gates() -> void:
	await _at(Vector3(0, 0, -1.5))
	await _clear_people()
	var ines := _world.game.player
	ines.weapons.append(Weapon.make(&"pistol"))
	ines.held = ines.weapons.size() - 1
	var told: Array[String] = []
	var listen := func(text: String, _seconds: float) -> void: told.append(text)
	Events.message.connect(listen)
	await physics_frames(20)
	check(ines.weapon().id == &"pistol", "outside the gate she holds %s" % ines.weapon().id)
	ines.place(Transform3D(Basis.IDENTITY, _site.front * Vector3(0, 0.2, 9)))
	await physics_frames(20)
	check(ines.weapon().id == &"fists", "inside the gate she holds %s" % ines.weapon().id)
	check(told.count(SchoolRule.REMINDER) == 1, "she is told why %d times" % told.count(SchoolRule.REMINDER))
	ines._switch(1)
	await physics_frames(3)
	check(ines.weapon().id == &"fists", "she drew %s inside" % ines.weapon().id)
	check(not ines.ready_a_tool(), "she readied a tool inside")
	var blows := [0]
	var count := func(_traces: Array) -> void: blows[0] += 1
	ines.shot.connect(count)
	Input.action_press(&"fire")
	await physics_frames(12)
	Input.action_release(&"fire")
	check(blows[0] == 0, "she struck out inside the gates")
	ines.place(Transform3D(Basis.IDENTITY, _site.front * Vector3(0, 0.2, -1.5)))
	await physics_frames(5)
	ines._switch(1)
	await physics_frames(3)
	check(ines.weapon().id == &"pistol", "outside again she cannot draw: %s" % ines.weapon().id)
	Events.message.disconnect(listen)
	ines.shot.disconnect(count)
	ines.weapons.pop_back()
	ines.held = 0


func test_a_pupil_is_not_hurt_by_shots_blows_or_fire() -> void:
	await _at(Vector3(0, 0, -1.5))
	await _clear_people()
	# In the street, well outside the gates: the rule goes with the pupils.
	var street := Vector3(-60, 0.1, -3)
	check(not SchoolRule.covers(_site.front * street), "that is not the street")
	var space := _world.get_world_3d().direct_space_state
	for id: StringName in [&"pistol", &"fists", &"wrench"]:
		var pupil := _pupil(street)
		var behind := _bystander(street + Vector3(-1.0, 0, 0)) if id == &"pistol" else null
		await physics_frames(4)
		check(pupil.is_in_group(SchoolRule.PUPILS), "a pupil is not known as one")
		var chest := pupil.global_position + Vector3.UP * 1.1
		var side := _site.front.basis.x
		var traces := Ballistics.fire(Weapon.make(id), space, chest + side * 1.0, -side, _world.game.player, RandomNumberGenerator.new(), 0.0)
		check(_well(pupil), "%s hurt a pupil" % id)
		check(pupil.mood == Pedestrian.Mood.FLEE, "%s: the pupil stands there" % id)
		check(traces.all(func(trace: Dictionary) -> bool: return trace.collider != pupil), "%s left a mark on a pupil" % id)
		if behind:
			check(not _well(behind), "the bullet did not pass the pupil by")
			behind.free()
		pupil.free()
	var pupil := _pupil(street)
	await physics_frames(3)
	pupil.take_damage(DamageInfo.make(900.0, &"fire", pupil.global_position, Vector3.UP, _world.game.player))
	check(_well(pupil), "an explosion hurt a pupil")
	pupil.free()
	# Anybody on the campus is spared, and the same person outside is not.
	var guest := _bystander(Vector3(3, 0.1, 20))
	var stranger := _bystander(street)
	await physics_frames(3)
	for person: Pedestrian in [guest, stranger]:
		person.take_damage(DamageInfo.make(20.0, &"bullet", person.global_position, Vector3.UP, _world.game.player))
	check(_well(guest), "a visitor was hurt on the campus")
	check(not _well(stranger), "nobody can be hurt in the street any more")
	guest.free()
	stranger.free()


func test_an_exploding_car_leaves_pupils_unhurt() -> void:
	await _at(Vector3(-60, 0, 20))
	await _clear_people()
	var car := Car.new()
	car.position = _site.front * Vector3(-40, 0.9, 20)
	_world.add_child(car)
	var pupil := _pupil(Vector3(-43, 0.1, 20))
	await physics_frames(20)
	car.damage.explode()
	await physics_frames(20)
	check(_well(pupil), "the blast hurt a pupil")
	pupil.free()
	car.free()


func test_a_pupil_gets_out_of_the_way_of_a_car() -> void:
	await _at(Vector3(-60, 0, 20))
	await _clear_people()
	for pace: float in [8.0, 16.0, 28.0]:
		for lane: float in [-0.7, 0.0, 0.7]:
			var pupil := _pupil(Vector3(-70, 0.1, 22 + lane))
			var car := Car.new()
			var along := _site.front.basis.x
			var start := _site.front * Vector3(-98.0 if pace > 20.0 else -92.0, 0.7, 22)
			car.transform = Transform3D(Basis.looking_at(along, Vector3.UP), start)
			_world.add_child(car)
			await physics_frames(3)
			var closest := INF
			for tick in int(TICKS * 60.0 / pace * 0.9):
				car.linear_velocity = along * pace + Vector3.UP * car.linear_velocity.y
				await get_tree().physics_frame
				var offset := car.global_transform.affine_inverse() * pupil.global_position
				closest = minf(closest, maxf(absf(offset.x) - car.body_size.x * 0.5, absf(offset.z) - car.body_size.z * 0.5))
			check(_well(pupil), "a car at %.0f m/s hurt a pupil" % pace)
			check(pupil.model.is_inside_tree() and closest > 0.0, "a car at %.0f m/s went through a pupil (%.2f m)" % [pace, closest])
			pupil.free()
			car.free()


func test_no_job_or_road_block_is_set_there() -> void:
	await _at(Vector3(0, 0, 10))
	check(SchoolRule.is_off_limits(_site.front * Vector3(0, 0, 90)) and SchoolRule.is_off_limits(_site.front * Vector3(0, 0, -30)), "a job could be set at the school")
	check(not SchoolRule.is_off_limits(_site.front * Vector3(0, 0, -150)), "jobs are kept away from half the city")
	var fighter := Node3D.new()
	_world.add_child(fighter)
	fighter.global_position = _site.front * Vector3(0, 0, -20)
	check(SchoolRule.holds_back(fighter, _world.game.player), "she may be shot at on the campus")
	fighter.free()


func test_a_working_day_fills_it() -> void:
	await _at(Vector3(4, 0, 60), 10.0, 1)
	_world.game.population.max_people = 60
	await physics_frames(TICKS * 16)
	var there := _on_campus()
	var pupils := there.filter(func(person: Pedestrian) -> bool: return person.is_in_group(SchoolRule.PUPILS))
	print("SCHOOL 10:00 on Tuesday: %d people, %d of them pupils, %d seated" % [there.size(), pupils.size(), pupils.filter(func(person: Pedestrian) -> bool: return String(person.pose).begins_with("Sitting")).size()])
	check(pupils.size() >= 20, "%d pupils at ten" % pupils.size())
	check(there.size() > pupils.size(), "no teachers")
	check(pupils.all(func(person: Pedestrian) -> bool: return int(person.model.look.age) >= 14 and int(person.model.look.age) <= 18 and not person.model.look.outfit.has("skirt")), "a pupil does not look like one")
	for person in there:
		check(absf(person.global_position.y - _site.front.origin.y) < 0.9, "someone is at %s" % (_site.front.affine_inverse() * person.global_position))
	for phase: Array in [["break", 10.5], ["lunch", 12.4], ["clubs", 15.9]]:
		_world.day.hour = phase[1]
		await physics_frames(TICKS * 22)
		print("SCHOOL %s: %d people" % [phase[0], _on_campus().size()])
		check(_on_campus().size() >= 15, "%s: %d people" % [phase[0], _on_campus().size()])


func test_it_is_empty_at_night_and_on_saturday() -> void:
	for when: Array in [[3.0, 1], [10.0, 5]]:
		await _at(Vector3(4, 0, 60), when[0], when[1])
		await _clear_people()
		_world.game.population.max_people = 60
		await physics_frames(TICKS * 10)
		check(_on_campus().is_empty(), "%d people at %.0f on day %d" % [_on_campus().size(), when[0], when[1]])
		check(not SchoolRule.in_session(when[0], when[1]), "lessons at %.0f on day %d" % when)


func test_pupils_look_right() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 300:
		var look := CharacterModel.random_look(rng, CharacterLooks.PUPIL_ROLES[i % 2])
		check(CharacterModel.look_error(look) == "", CharacterModel.look_error(look))
		check(look.scale < 1.02 and look.beard == 0.0 and look.hair != "" and look.pupil, "pupil %d: %s" % [i, look])
		check(look.outfit.has("trousers"), "pupil %d wears %s" % [i, look.outfit.keys()])


func test_pupils_are_about_in_the_streets_at_school_run_times() -> void:
	await _at(Vector3(0, 0, -1.5))
	var life := _world.game.population.life
	var near := _site.front * Vector3(60, 0, -40)
	var count := func(hour: float, day: int, at: Vector3) -> int:
		var rng := RandomNumberGenerator.new()
		life.hour = hour
		life.day = day
		return range(200).filter(func(_i: int) -> bool: return life.role(rng, at) == &"pupil").size()
	var met: int = count.call(8.0, 1, near)
	check(met > 40, "%d of 200 are pupils at eight" % met)
	check(count.call(11.0, 1, near) == 0 and count.call(8.0, 5, near) == 0, "pupils in the streets during lessons or on Saturday")
	check(count.call(8.0, 1, _site.front * Vector3(0, 0, -900)) == 0, "pupils half a mile away")
