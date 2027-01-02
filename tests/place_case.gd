class_name PlaceCase
extends TestCase
## Port Maren at eight in the evening with empty streets, for tests of its rooms.

var _world: PortMaren


func _open() -> PortMaren:
	if _world == null:
		for ending: String in ["", ".bak"]:  # the backup too, or the last run's game goes on
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s.save%s" % [get_script().resource_path.get_file(), ending]))
		_world = load("res://scenes/port_maren.tscn").instantiate()
		_world.game.director.save_path = "user://%s.save" % get_script().resource_path.get_file()
		add_child(_world)
		_world.game.population.max_cars = 0
		_world.game.population.max_people = 0
		_world.day.hour = 20.0
		_world.day.hours_per_second = 0.0
		await physics_frames(10)
	return _world


func _enter(place: StringName) -> Transform3D:
	var world := await _open()
	var door: Transform3D = world.city.map.interiors[place].door
	world.city.load_around(door.origin)
	world.game.player.place(door * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, -14)))
	await physics_frames(60)
	return door


## Stands her at a fixture, looking at it.
func _stand(fixture: Fixtures.Fixture) -> void:
	var away := fixture.toward - fixture.at
	away.y = 0.0
	_world.game.player.place(Transform3D(Basis.looking_at(away.normalized(), Vector3.UP), fixture.at + Vector3.UP * 0.05))


## Stands at a fixture of the shift and uses it, and says so if another one gets the button.
func _use(fixture: Fixtures.Fixture) -> void:
	_stand(fixture)
	await physics_frames(2)
	var found := _world.game.town.fixtures.found()
	if found != fixture:
		var door: Transform3D = _world.city.map.interiors[fixture.place].door
		var at := door.affine_inverse() * fixture.at
		check(false, "%s: at %.1f, %.1f she is offered %s" % [fixture.place, at.x, at.z, found.words.call() if found else "nothing"])
	check(_world.game.counters.offered() == &"town", "%s: another counter gets the button" % fixture.place)
	_world.game.counters.use(_world.game.counters.offered())


## A stand-in who never forgets an order works a whole shift, standing where a player would.
func work_a_shift(place: StringName, most := 400) -> void:
	var world := await _open()
	var game := world.game
	await _enter(place)
	var before := game.profile.money
	var worked := game.town.book.count(StringName("shifts_" + place))
	game.town.begin_shift(place)
	await physics_frames(2)
	var shift := game.town.shift
	check(shift != null, "no shift in %s" % place)
	if shift == null:
		return
	var round_ := shift.round_
	while is_instance_valid(shift) and not round_.is_over():
		for i in round_.guests.size():
			if not is_instance_valid(shift) or round_.offer(i) == "":
				continue
			if round_.offer(i) == "take":
				await _use(game.town.fixtures.only[i])
			var needs: Array = round_.guests[i].wants.duplicate()
			if needs.is_empty():
				continue
			round_.empty_tray()
			for item: StringName in needs:
				var k: int = round_.guests.size() + Shift.FLOOR[place].items.keys().find(item)
				while is_instance_valid(shift) and round_.brewing[item] > 0.0 and not round_.is_over():
					await physics_frames(10)
				if not is_instance_valid(shift) or round_.is_over():
					break
				await _use(game.town.fixtures.only[k])
			if is_instance_valid(shift) and not round_.is_over():
				await _use(game.town.fixtures.only[i])
		await physics_frames(20)
	await physics_frames(5)
	check(round_.served >= 5, "%s: only %d served, %d lost" % [place, round_.served, round_.lost])
	check(game.town.shift == null and not game.town.is_busy(), "%s: the shift never ends" % place)
	check(game.profile.money == before + round_.earned, "%s: paid %d for %d" % [place, game.profile.money - before, round_.earned])
	check(round_.earned >= 60 and round_.earned <= most, "%s: a first shift pays %d" % [place, round_.earned])
	check(game.town.book.count(StringName("shifts_" + place)) == worked + 1, "%s: the shift is forgotten" % place)


## Walks a body as wide as hers in through each door and out again.
func walk_the_doors(places: Array[StringName]) -> void:
	var world := await _open()
	var step := 1.0 / Engine.physics_ticks_per_second
	for place in places:
		var door := await _enter(place)
		check(world.game.places.has(place), "%s is not on the map" % place)
		var body := CharacterBody3D.new()
		body.floor_snap_length = 0.35
		body.floor_max_angle = deg_to_rad(48)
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
		body.global_position = door * Vector3(0, 0.5, -3.0)
		await physics_frames(1)
		for to: Vector3 in [door * Vector3(0, 0, 1.6), door * Vector3(0, 0, -3.0)]:
			for i in 420:
				var away := to - body.global_position
				away.y = 0.0
				if away.length() < 0.12:
					break
				var flat := away.normalized() * 3.0
				body.velocity = Vector3(flat.x, body.velocity.y - 18.0 * step, flat.z)
				body.move_and_slide()
				if body.is_on_floor():
					body.velocity.y = 0.0
			await physics_frames(1)
			check(Vector2(to.x - body.global_position.x, to.z - body.global_position.z).length() < 0.15, "%s: stuck in the doorway" % place)
		body.free()


## Stands her at everything there is to use in each room: the spot is free, and that very thing gets the button.
func try_the_fixtures(places: Array[StringName], least := 3) -> void:
	var world := await _open()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.31
	capsule.height = 1.78
	for place in places:
		await _enter(place)
		check(world.keepers.is_open(place), "nobody serves in %s at 20:00" % place)
		var count := 0
		for fixture in world.game.town.fixtures.all:
			if fixture.place != place:
				continue
			count += 1
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = capsule
			query.transform.origin = fixture.at + Vector3.UP * 0.95
			query.collision_mask = 1 | 2
			query.exclude = [world.game.player.get_rid()]
			var door: Transform3D = world.city.map.interiors[place].door
			var at := door.affine_inverse() * fixture.at
			for hit in world.get_world_3d().direct_space_state.intersect_shape(query, 3):
				check(false, "%s: %s stands on the spot at %.1f, %.1f" % [place, hit.collider.name, at.x, at.z])
			if (fixture.words.call() as Array).is_empty():
				continue  # the machines that run today
			_stand(fixture)
			await physics_frames(2)
			var found := world.game.town.fixtures.found()
			check(found == fixture, "%s: at %.1f, %.1f she is offered %s" % [place, at.x, at.z, found.words.call() if found else "nothing"])
			check(world.game.counters.offered() == &"town", "%s: another counter gets the button at %.1f, %.1f" % [place, at.x, at.z])
		check(count >= least, "%s has only %d things to do" % [place, count])
