extends RoadCase
## The lorry, the farm truck, the grand tourer, the vehicles in service and the tram, and which streets they turn up in.

const ADDED: Array[StringName] = [&"lorry", &"farm_truck", &"tourer", &"ambulance", &"fire_engine", &"school_bus", &"estate"]
## These come when they are called or stand where they belong, and are in nobody's ordinary traffic.
const IN_SERVICE: Array[StringName] = [&"ambulance", &"fire_engine", &"school_bus", &"refuse_lorry", &"city_bus"]
## Forty draws, so that nobody changes Port Maren's traffic without meaning to. Drawn anew on purpose on 26 Dec 2026, for the estate car,
## and on 28 Dec, for the box van, the off-roader and the cart.
const TOWN_DRAWS := "hatch,box_van,hatch,sports,hatch,delivery_cart,taxi,pickup,trail_car,estate,estate,pickup,delivery_cart,box_van,saloon,coupe,trail_car,van,van,box_van,estate,van,estate,hatch,box_van,pickup,pickup,box_van,hatch,taxi,box_van,pickup,saloon,hatch,estate,hatch,trail_car,coupe,estate,van"
const TOWN_STATE := 4712234840564507626


func test_port_maren_draws_the_cars_it_should() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224
	var drawn := PackedStringArray()
	for i in 40:
		drawn.append(CarSpec.random(rng).id)
	check(",".join(drawn) == TOWN_DRAWS, "drew %s" % ",".join(drawn))
	check(rng.state == TOWN_STATE, "used the dice differently")
	for id in ADDED:
		check(CarSpec.weight(id) == 0.0 or id == &"estate", "%s is in Port Maren's traffic" % id)
	for mix: StringName in [&"town", &"city", &"docks", &"farm"]:
		check(CarSpec.weight(&"estate", mix) > 0.0, "no family car in the %s" % mix)


func test_each_mix_has_its_own_cars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var often := {&"docks": &"lorry", &"farm": &"farm_truck", &"city": &"saloon"}
	for mix: StringName in CarSpec.MIXES:
		for id: StringName in CarSpec.MIXES[mix]:
			check(CarSpec.IDS.has(id), "%s asks for a %s" % [mix, id])
		var count := {}
		for i in 2000:
			var id := CarSpec.random(rng, mix).id
			count[id] = count.get(id, 0) + 1
		var most: StringName = count.keys().reduce(func(a: StringName, b: StringName) -> StringName: return a if count[a] >= count[b] else b)
		check(most == often[mix], "%s is mostly %s" % [mix, most])
		check(count.size() == CarSpec.MIXES[mix].size(), "%s drew only %s" % [mix, count])
		check(not count.has(&"patrol"), "%s has police in its ordinary traffic" % mix)
	check(CarSpec.weight(&"tourer", &"city") > 0.0, "no tourer in the city")


func test_service_vehicles_keep_out_of_ordinary_traffic() -> void:
	for id in IN_SERVICE:
		check(CarSpec.weight(id) == 0.0, "%s is in Port Maren's traffic" % id)
		for mix: StringName in CarSpec.MIXES:
			check(CarSpec.weight(id, mix) == 0.0, "%s is in the traffic of the %s" % [id, mix])


func test_drivers_keep_them_in_lane() -> void:
	for id in ADDED:
		var graph := _loop()
		var car := Car.create(id)
		car.transform = graph.lane_transform(0, true, 0, 20.0).translated(Vector3.UP * 0.1)
		add_child(car)
		var driver := TrafficDriver.new()
		driver.graph = graph
		car.add_child(driver)
		driver.start(0, true, 0, 20.0)
		var worst := 0.0
		var steepest := 1.0
		for i in TICKS * 60:
			await physics_frames(1)
			worst = maxf(worst, driver.off_line)
			steepest = minf(steepest, car.global_basis.y.y)
		print("     %-10s %d roads in 60 s, %.2f m worst drift" % [id, driver.roads_driven, worst])
		check(driver.roads_driven >= 3, "%s drove only %d roads" % [id, driver.roads_driven])
		check(worst < 1.3, "%s drifted %.2f m from its lane" % [id, worst])
		check(steepest > 0.98, "%s leaned over" % id)
		for child in get_children():
			child.queue_free()
		await physics_frames(2)


func test_fits_between_the_lines() -> void:
	for id in ADDED:
		check(CarSpec.named(id).body_size.x < RoadGraph.Road.new().lane_width - 0.9, "%s is too wide for a lane" % id)


func test_a_lorry_is_boarded_at_the_cab() -> void:
	_floor()
	var lorry := Car.create(&"lorry")
	add_child(lorry)
	var ines := Player.new()
	add_child(ines)
	await physics_frames(TICKS)
	ines.place(Transform3D(Basis.IDENTITY, lorry.to_global(Vector3(-2.0, 0.1, -2.6))))
	await physics_frames(5)
	check(ines.nearest_car() == lorry, "no way in at the cab door")
	ines.place(Transform3D(Basis.IDENTITY, lorry.to_global(Vector3(0.0, 0.1, 5.0))))
	await physics_frames(5)
	check(ines.nearest_car() == null, "got in from behind")
	ines.enter_car(lorry)
	await physics_frames(5)
	ines.leave_car()
	await physics_frames(TICKS / 2)
	var at := lorry.to_local(ines.global_position)
	check(absf(at.x) > lorry.body_size.x * 0.5 and at.y < 0.5, "left standing at %v" % at)


func test_service_vehicles_are_boarded_at_the_cab() -> void:
	_floor()
	var ines := Player.new()
	add_child(ines)
	for id in IN_SERVICE:
		var car := Car.create(id)
		add_child(car)
		await physics_frames(TICKS)
		ines.place(Transform3D(Basis.IDENTITY, car.to_global(Vector3(-car.body_size.x * 0.5 - 0.8, 0.1, car.spec.seat.z))))
		await physics_frames(5)
		check(ines.nearest_car() == car, "no way in at the door of the %s" % id)
		ines.enter_car(car)
		await physics_frames(5)
		ines.leave_car()
		await physics_frames(TICKS / 2)
		var at := car.to_local(ines.global_position)
		check(absf(at.x) > car.body_size.x * 0.5 and at.y < 0.5, "left standing at %v beside the %s" % [at, id])
		car.free()


func test_they_sound_like_something() -> void:
	for id in CarSpec.IDS:
		check(GameAudio.ENGINES.has(id) and EngineSound.characters().has(GameAudio.ENGINES[id]), "%s has no engine sound" % id)


func test_the_tram_model() -> void:
	var tram := TramModel.create()
	add_child(tram)
	for part in ["Body", "Glass", "Interior", "LightsFront", "LightsRear", "Pantograph", "Far", "DoorFrontFore", "DoorFrontAft", "DoorRearFore", "DoorRearAft"]:
		check(tram.has_node(part), "the tram has no %s" % part)
	var found := {}
	for mesh: MeshInstance3D in tram.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(i)
			for slot in ["Paint", "Detail", "Glass"]:
				if material == VehicleModel.material(slot):
					found[slot] = true
	check(found.size() == 3, "slots found: %s" % [found.keys()])
	var size := (tram.get_node("Body") as MeshInstance3D).get_aabb()
	check(absf(size.size.z - TramModel.LENGTH) < 0.1 and absf(size.size.x - 2.4) < 0.05 and absf(size.end.y - 3.3) < 0.05, "body measures %v" % size.size)
	check(absf(size.position.y) < 0.02 and absf(size.get_center().z) < 0.02, "its origin is not at rail level in the middle")
	var bow := tram.get_node("Pantograph") as MeshInstance3D
	check(absf(bow.position.y + bow.get_aabb().end.y - TramModel.WIRE) < 0.02, "the collector reaches %.2f m" % (bow.position.y + bow.get_aabb().end.y))
	# The boxes given for walking about in block the walls, not the doorways.
	check(tram.hulls.size() == 8, "%d hulls" % tram.hulls.size())
	var door := Vector3(1.16, 1.2, TramModel.DOORWAYS[0].x + 0.7)
	check(_inside(tram, door) == 0 and _inside(tram, door * Vector3(1, 1, -1)) == 0, "a doorway is blocked")
	check(_inside(tram, door * Vector3(-1, 1, 1)) == 1 and _inside(tram, Vector3(1.16, 1.2, 0.0)) == 1, "a wall is open")
	check(_inside(tram, Vector3(0, TramModel.FLOOR - 0.05, 0)) == 1 and _inside(tram, Vector3(0, TramModel.FLOOR + 0.05, 0)) == 0, "the floor is not at %.2f m" % TramModel.FLOOR)
	var fore := tram.get_node("DoorFrontFore") as MeshInstance3D
	var aft := tram.get_node("DoorFrontAft") as MeshInstance3D
	check(_gap(fore, aft) < 0.03, "shut doors leave a gap of %.2f m" % _gap(fore, aft))
	tram.open_doors(1.0)
	check(_gap(fore, aft) > 1.2, "open doors leave only %.2f m" % _gap(fore, aft))
	tram.open_doors(0.0)
	check(_gap(fore, aft) < 0.03, "the doors did not shut again")
	tram.show_destination("7  COURT HILL")
	tram.light(true, true)
	check(tram.find_children("*", "Label3D", false, false).size() == 2, "no route boards")


func _inside(tram: TramModel, point: Vector3) -> int:
	var count := 0
	for hull in tram.hulls:
		var box := AABB(hull[0], Vector3.ZERO)
		for corner in hull:
			box = box.expand(corner)
		count += int(box.has_point(point))
	return count


func _gap(fore: MeshInstance3D, aft: MeshInstance3D) -> float:
	return (aft.position.z + aft.get_aabb().position.z) - (fore.position.z + fore.get_aabb().end.z)


## Doors that open at the back, a ramp and a bed, and everything back where it was once they are shut.
func test_an_ambulance_opens_at_the_back() -> void:
	var car := Car.create(&"ambulance")
	add_child(car)
	for part: StringName in [&"GateL", &"GateR", &"Ramp", &"Bed"]:
		check(car.model.extras.has(part), "no %s" % part)
	var gate: MeshInstance3D = car.model.extras[&"GateR"]
	var ramp: MeshInstance3D = car.model.extras[&"Ramp"]
	var tip := func() -> Vector3: return ramp.transform * Vector3(0, ramp.get_aabb().end.y, 0)
	check(gate.position.z + gate.get_aabb().end.z < 2.95 and tip.call().z < 2.8, "shut doors stick out")
	car.model.open_gates(1.0)
	car.model.lower_ramp(1.0)
	check((gate.transform * gate.get_aabb()).end.z > 3.3 and (gate.transform * gate.get_aabb()).position.x > 0.6, "the doorway is not free")
	check(absf(tip.call().y) < 0.08 and tip.call().z > 3.8, "the ramp ends at %v" % tip.call())
	car.model.open_gates(0.0)
	car.model.lower_ramp(0.0)
	check(tip.call().z < 2.8 and is_zero_approx(gate.rotation.y), "they did not shut")
	var doors := {}
	for town: StringName in [&"", VehicleModel.TOWN]:
		var other := Car.create(&"ambulance")
		other.town = town
		add_child(other)
		doors[town] = other.model.panels[&"DoorL"].mesh
		other.free()
	check(doors[&""] != doors[VehicleModel.TOWN], "both hospitals write the same on their doors")


func test_each_island_letters_its_own_patrol_cars() -> void:
	var doors := {}
	for town: StringName in [&"", VehicleModel.TOWN]:
		var car := Car.create(&"patrol")
		car.town = town
		car.position = Vector3(0, 0.5, 0)
		add_child(car)
		check(car.model.panels.size() == VehicleModel.PANELS.size(), "%d panels on a patrol car of %s" % [car.model.panels.size(), town])
		doors[town] = [car.model.panels[&"DoorL"].mesh, car.model.panels[&"DoorR"].mesh]
		check(car.model.find_children("Door*", "MeshInstance3D", false, false).size() == 2, "both letterings show at once")
		check(CarShop.describe(car).get("town", &"") == town, "the garage forgets whose car it was")
		car.free()
	check(doors[&""][0] != doors[VehicleModel.TOWN][0] and doors[&""][1] != doors[VehicleModel.TOWN][1], "the doors read the same")
