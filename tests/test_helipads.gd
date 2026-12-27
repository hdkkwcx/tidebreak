extends PlaceCase
## Her own pads: a stolen helicopter that lands there stays hers, through saving, loading and even a wreck. And what a flight
## does to the streets below, to saving and to the constabulary.

const SAVE := "user://test_helipads.save"


func _craft(kind: StringName, at: Transform3D) -> Aircraft:
	var craft := Car.create(kind) as Aircraft
	craft.transform = at
	_world.game.add_child(craft)
	return craft


## Port Maren with nothing of hers on any pad.
func _fresh() -> Game:
	var game := (await _open()).game
	game.heat.clear()
	if game.player.car:
		game.player.leave_car()
	for node in get_tree().get_nodes_in_group("aircraft"):
		node.free()
	game.profile.hangar.clear()
	game.profile.pads.clear()
	game.profile.money = 20000
	return game


func _above(pad: StringName, high: float) -> Transform3D:
	return _world.game.helipads._frames[pad] * Transform3D(Basis.IDENTITY, Vector3(0, high, 0))


## Stands at the box in a pad's corner.
func _at_post(pad: StringName) -> void:
	_world.game.player.place(_world.game.helipads._frames[pad] * Transform3D(Basis.IDENTITY, Helipads.POST + Vector3(-1.2, 0.05, 0)))
	await physics_frames(4)


func test_the_yard_pad_can_be_walked_onto() -> void:
	var game := await _fresh()
	var frame := Helipads.yard_frame()
	_world.load_around(frame.origin)
	game.player.place(frame * Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 22.0)))
	await physics_frames(30)
	check(game.player.is_on_floor() and absf(game.player.global_position.y - frame.origin.y) < 0.3, "the quay lies at %.2f, the pad at %.2f" % [game.player.global_position.y, frame.origin.y])
	var query := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
	var last := game.player.global_position.y
	for i in 45:  # no gap and no step on the way out
		var at := frame * Vector3(0, 0, 22.0 - i * 0.6)
		query.from = at + Vector3.UP * 2.0
		query.to = at + Vector3.DOWN * 2.0
		var hit := game.get_world_3d().direct_space_state.intersect_ray(query)
		check(not hit.is_empty() and absf(hit.position.y - last) < 0.25, "%.1f m from the middle there is %s" % [22.0 - i * 0.6, hit.get("position", "nothing")])
		last = hit.position.y if hit else last


func test_a_stolen_helicopter_landed_there_is_hers() -> void:
	var game := await _fresh()
	var craft := _craft(&"dipper", _above(Helipads.YARD, 3.0))
	game.player.enter_car(craft)
	craft.health = craft.spec.health * 0.7
	await physics_frames(20)
	check(game.profile.hangar.is_empty(), "it was kept in the air")
	Input.action_press("fly_sink")
	await physics_frames(520)
	Input.action_release("fly_sink")
	check(game.profile.hangar.size() == 1, "%d kept, at %s, wheels %d" % [game.profile.hangar.size(), craft.global_position, craft.grounded_wheels])
	if game.profile.hangar.is_empty():
		return
	var entry := game.profile.hangar[0]
	check(entry.type == &"dipper" and entry.pad == Helipads.YARD, "it was written down as %s" % entry)
	check(game.helipads.claim(craft), "boarding it again would be theft")
	var again := Profile.restore(game.director.save_path)
	check(again != null and again.hangar.size() == 1 and absf(again.hangar[0].health - 0.7) < 0.05, "the save has %s" % (again.hangar if again else "nothing"))


func test_not_with_the_constables_behind_her() -> void:
	var game := await _fresh()
	var craft := _craft(&"dipper", _above(Helipads.YARD, 0.1))
	game.player.enter_car(craft)
	game.heat.raise_to(2, game.player.global_position)
	await physics_frames(420)
	check(game.profile.hangar.is_empty(), "kept with two stars")
	game.heat.clear()
	await physics_frames(240)
	check(game.profile.hangar.size() == 1, "not kept once they gave up")


func test_a_pad_holds_one() -> void:
	var game := await _fresh()
	game.profile.hangar.append({"type": &"bustard", "paint": Color.WHITE, "health": 0.0, "fittings": {}, "pad": Helipads.YARD})
	var craft := _craft(&"dipper", _above(Helipads.YARD, 0.1))
	game.player.enter_car(craft)
	await physics_frames(420)
	check(game.profile.hangar.size() == 1 and not game.helipads.claim(craft), "two are kept on one pad")


func test_hers_waits_on_its_pad_and_can_be_mended_and_rebuilt() -> void:
	var game := await _fresh()
	await _at_post(Helipads.YARD)
	check(game.counters.offered() == &"helipads", "the box offers nothing")
	check(game.counters.prompt(&"helipads")[0] == &"", "an empty pad sells something")
	game.profile.hangar.append({"type": &"dipper", "paint": Color(0.2, 0.3, 0.4), "health": 0.5, "fittings": {&"skids": &"floats"}, "pad": Helipads.YARD})
	var craft := game.helipads.bring(game.profile.hangar[0])
	await physics_frames(60)
	check(craft.paint.is_equal_approx(Color(0.2, 0.3, 0.4)) and craft.fittings.get(&"skids") == &"floats", "it came back in other paint or without its fittings")
	check(absf(craft.global_position.y - Helipads.yard_frame().origin.y) < 0.2 and craft.global_basis.y.y > 0.99, "it stands at %s" % craft.global_position)
	var price := game.helipads.price_of_repair(game.profile.hangar[0])
	check(price == 2400, "mending half of it costs %d" % price)
	game.counters.use(&"helipads")
	await physics_frames(4)
	check(game.profile.money == 20000 - price and game.profile.hangar[0].health == 1.0, "%d marks left, health %.2f" % [game.profile.money, game.profile.hangar[0].health])
	craft = game.helipads.craft_of(game.profile.hangar[0])
	check(craft != null and craft.health > craft.spec.health * 0.98, "no mended one stands there")
	craft.damage.explode()
	await physics_frames(100)
	check(game.profile.hangar.size() == 1 and game.profile.hangar[0].health == 0.0, "a wreck is %s in the book" % [game.profile.hangar])
	craft.free()
	await physics_frames(100)
	check(game.helipads.craft_of(game.profile.hangar[0]) == null, "a wreck came back by itself")
	await _at_post(Helipads.YARD)
	game.counters.use(&"helipads")
	await physics_frames(4)
	check(game.helipads.craft_of(game.profile.hangar[0]) != null and game.profile.money == 20000 - price - 8000, "not rebuilt; %d marks left" % game.profile.money)


func test_saving_in_the_air_wakes_her_on_the_ground() -> void:
	var game := await _fresh()
	var street := _world.city.map.places[&"boatyard"] * Story.STAND
	_world.load_around(street)
	var craft := _craft(&"dipper", Transform3D(Basis.IDENTITY, street + Vector3.UP * 60.0))
	craft.spool = 1.0
	game.player.enter_car(craft)
	await physics_frames(60)
	check(game.interface._where_to_wake().distance_to(street) < 8.0, "she would wake at %s" % game.interface._where_to_wake())
	craft.global_position = Vector3(40, 60, 600)  # over the bay
	craft.reset_physics_interpolation()
	await physics_frames(30)
	check(absf(game.interface._where_to_wake().y - Berths.DECK) < 0.1, "over water she would wake at %s" % game.interface._where_to_wake())


func test_the_streets_are_filled_below_her() -> void:
	var game := await _fresh()
	var street := _world.city.map.places[&"boatyard"] * Story.STAND
	_world.load_around(street)
	var craft := _craft(&"dipper", Transform3D(Basis.IDENTITY, street + Vector3.UP * 90.0))
	craft.spool = 1.0
	game.player.enter_car(craft)
	await physics_frames(30)
	game.population.max_cars = 12
	game.population.max_people = 12
	await physics_frames(600)
	check(game.population.cars.size() >= 6, "%d cars below her" % game.population.cars.size())
	check(game.population.people.size() >= 6, "%d people below her" % game.population.people.size())
	craft.global_position += Vector3.UP * 150.0
	craft.linear_velocity = Vector3.ZERO
	await physics_frames(60)
	check(game.population.cars.size() >= 6, "the streets are empty from high up")
	game.population.max_cars = 0
	game.population.max_people = 0
	game.heat.raise_to(3, street)
	await physics_frames(200)
	check(game.dispatch.constables.is_empty(), "officers on foot come for someone 200 m up")
	game.heat.clear()
	game.dispatch.stand_down()


func test_a_save_from_before_there_were_pads_loads() -> void:
	var profile := Profile.new()
	profile.money = 77
	check(profile.save(SAVE) == OK, "could not save")
	var data: Dictionary = str_to_var(FileAccess.get_file_as_string(SAVE))
	data.erase("hangar")
	data.erase("pads")
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(var_to_str(data))
	file.close()
	var old := Profile.restore(SAVE)
	check(old != null and old.money == 77 and old.hangar.is_empty() and old.pads.is_empty(), "an older save came back as %s" % old)
