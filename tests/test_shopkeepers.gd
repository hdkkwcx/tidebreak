extends TestCase


func test_someone_serves_in_each_shop_and_runs_from_trouble() -> void:
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = "user://test_keepers.save"
	add_child(world)
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	world.day.hour = 20.0  # when the bar is open too
	await physics_frames(10)
	for place: StringName in Shopkeepers.GREETINGS:
		var room: Dictionary = world.city.map.interiors[place]
		var outside: Vector3 = world.city.map.places[place] * Vector3(0, 0.2, -14)
		world.city.load_around(outside)
		world.game.player.place(Transform3D(Basis.IDENTITY, outside))
		await physics_frames(90)
		check(world.keepers.is_open(place), "nobody in %s" % place)
		if not world.keepers.is_open(place):
			continue
		var keeper := world.keepers.keepers[place]
		var clerk: Transform3D = room.clerk
		world.game.player.place((room.counter as Transform3D).translated(Vector3.UP * 0.1))
		await physics_frames(120)
		check(keeper.global_position.distance_to(clerk.origin) < 0.4, "%s keeper wandered %.1f m" % [place, keeper.global_position.distance_to(clerk.origin)])
		if place == &"gun_shop":
			keeper.flee(world.game.player.global_position)
			await physics_frames(5)
			check(not world.keepers.is_open(place), "still serving while running away")
