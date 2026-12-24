extends TestCase
## The hospital lobby, the keeper's room and the Pilot's Rest: walking in, who is there, and what they do for her.

const SAVE := "user://test_rooms.save"


func _city(hour: float) -> PortMaren:
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	world.day.hour = hour
	await physics_frames(10)
	return world


## Walks her from the pavement through the door and up to the counter, with only the forward key.
func _walk_in(world: PortMaren, place: StringName) -> bool:
	var game := world.game
	var room: Dictionary = game.map.interiors[place]
	var door: Transform3D = room.door
	game.prepare_ground.call(door.origin)
	var out: float = -3.2 if place == &"bar" else -6.0
	var from := door * Vector3(0, 0, out)
	from.y = maxf(game.map.height(from.x, from.z), door.origin.y - 0.2) + 0.4
	game.player.place(Transform3D(door.basis, from))
	await physics_frames(60)
	Input.action_press(&"move_forward")
	for i in 120:
		var here := game.player.global_position
		var inside := (door.affine_inverse() * here).z > 0.8
		var target: Vector3 = (room.counter as Transform3D).origin if inside else door * Vector3(0, 0, 1.0)
		var way := target - here
		game.player.rig.yaw = atan2(-way.x, -way.z)
		await physics_frames(8)
		if game.counters.offered() == place:
			break
	Input.action_release(&"move_forward")
	return game.counters.offered() == place


func test_the_hospital_mends_her() -> void:
	var world := await _city(11.0)
	var game := world.game
	check(await _walk_in(world, &"hospital"), "she cannot get to the desk: %s" % game.player.global_position)
	check(world.keepers.company.get(&"hospital", []).size() == 4, "the waiting room is empty")
	game.profile.money = 100
	check(game.counters.prompt(&"hospital")[0] == &"", "a dressing for someone in good health")
	game.player.health.current = 30.0
	game.counters.use(&"hospital")
	check(game.player.health.current == game.player.health.maximum and game.profile.money == 100 - Counters.DRESSING, "health %.0f, money %d" % [game.player.health.current, game.profile.money])
	game.player.health.current = 30.0
	game.counters.use(&"hospital")
	check(game.player.health.current < 40.0 and game.profile.money == 100 - Counters.DRESSING, "dressed without paying")


func test_the_bar_keeps_late_hours_and_knows_the_letters() -> void:
	var world := await _city(12.0)
	var game := world.game
	check(not await _walk_in(world, &"bar"), "the bar serves at noon")
	world.day.hour = 22.0
	game.player.place(game.map.interiors[&"bar"].door * Transform3D(Basis.IDENTITY, Vector3(0, 0.3, -3.2)))
	check(await _walk_in(world, &"bar"), "she cannot get to the bar at night: %s" % game.player.global_position)
	var people: Array = world.keepers.company.get(&"bar", [])
	check(people.size() == 5, "%d guests" % people.size())
	for i in people.size():
		var spot: Array = Shopkeepers.COMPANY[&"bar"][i]
		check(people[i].global_position.distance_to(game.map.interiors[&"bar"].door * Vector3(spot[0], spot[1], spot[2])) < 0.1, "guest %d slid off the seat" % i)
	game.profile.money = 50
	game.counters.use(&"bar")
	check(game.profile.money == 50 - Counters.DRINK and game.interface.waypoint.is_finite(), "no rumour for her money")
	var marked := false
	for i in LettersText.ALL.size():
		marked = marked or Letters.spot(i).distance_to(Vector2(game.interface.waypoint.x, game.interface.waypoint.z)) < 0.1
	check(marked, "the mark on the chart is not at a letter box")
	# A shot empties the stools.
	Events.noise_made.emit(game.player.global_position, 40.0, game.player)
	await physics_frames(60)
	check(is_instance_valid(world.keepers._wireless) and world.keepers._wireless.global_position.distance_to((game.map.interiors[&"bar"].clerk as Transform3D).origin) < 2.0, "the music went with Halina")
	check(people.all(func(person: Pedestrian) -> bool: return person.mood == Pedestrian.Mood.FLEE and person.pose == &""), "they sit through a gunshot")


func test_waiting_for_the_tide_at_the_lighthouse() -> void:
	var world := await _city(12.5)
	var game := world.game
	check(await _walk_in(world, &"lighthouse"), "she cannot get to Agda: %s" % game.player.global_position)
	var wanted := Tide.next(true, 12.5)
	check(game.counters.prompt(&"lighthouse")[1] == "Wait for high water", "offered: %s" % game.counters.prompt(&"lighthouse")[1])
	game.counters.use(&"lighthouse")
	await physics_frames(400)
	check(absf(game.profile.hour - wanted) < 0.3, "it is %.1f, and high water was at %.1f" % [game.profile.hour, wanted])
	check(game.counters.offered() == &"lighthouse", "still behind the curtain")
	check(Profile.restore(SAVE) != null, "nothing was saved")
