extends DeliveryCase
## Cars sent for from every named place in Port Maren.


## Places out over the water, where no car can come.
func _is_afloat(place: StringName) -> bool:
	return place == &"race_skerries" or Berths.LANDINGS.any(func(id: StringName) -> bool: return place == StringName(id + "_jetty"))


func test_cars_find_their_way_to_every_place() -> void:
	save = "user://test_delivery_places.save"
	await _deliver_to(func(game: Game) -> Dictionary:
		var spots := {}
		for place in game.places:
			if not _is_afloat(place):
				spots[place] = game.places[place] * Story.STAND
		return spots)


func test_no_car_is_promised_out_on_the_water() -> void:
	save = "user://test_delivery_afloat.save"
	_clean()
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	_world = world
	world.game.director.save_path = save
	add_child(world)
	await physics_frames(20)
	world.game.profile.money = 500
	var kept := _keep(world.game, &"saloon")
	var asked := 0
	for place in world.game.places:
		if not _is_afloat(place):
			continue
		asked += 1
		world.game.player.place(world.game.places[place].translated(Vector3.UP * 0.3))
		await physics_frames(3)
		check(world.game.delivery.order(kept) == "There is no road near you.", "a car was promised at %s" % place)
	check(asked == Berths.LANDINGS.size() + 1 and world.game.profile.money == 500, "%d places asked, %d marks left" % [asked, world.game.profile.money])
	await _end()
