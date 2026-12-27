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
func work_a_shift(place: StringName) -> void:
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
	check(round_.earned >= 60 and round_.earned <= 400, "%s: a first shift pays %d" % [place, round_.earned])
	check(game.town.book.count(StringName("shifts_" + place)) == worked + 1, "%s: the shift is forgotten" % place)
