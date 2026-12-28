extends PlaceCase
## The gun and the rockets of the light helicopter: fitted and loaded in her hangar only, what they hurt and what never, who comes when they
## are fired, and where and when they stay shut.

const SAVE_AS := "user://test_armed.save"


func _exit_tree() -> void:
	for action: String in ["craft_gun", "craft_rocket"]:
		Input.action_release(action)


func _fresh() -> Game:
	PortMaren.alone = false
	var game := (await _open()).game
	PortMaren.alone = true
	_world._have_skelmar()
	game.profile.finish(Story.ORDER[-1])
	game.heat.clear()
	if game.player.car:
		game.player.leave_car()
	for node in get_tree().get_nodes_in_group("aircraft"):
		node.free()
	game.profile.hangar.clear()
	game.profile.pads.assign([Helipads.ACRE, Helipads.HANGAR])
	game.profile.money = 200000
	game.population.max_cars = 0
	game.population.max_people = 0
	return game


func _entry(kind: StringName, pad := Helipads.HANGAR) -> Dictionary:
	var entry := {"type": kind, "paint": CarSpec.named(kind).paints[0], "health": 1.0, "fittings": {}, "pad": pad, "outside": true}
	_world.game.profile.hangar.append(entry)
	return entry


## Hanging still over a place on the airstrip's plot with both pods full, looking along the runway to the east.
func _hang(game: Game, at := Vector3(-120, 9, 43)) -> Aircraft:
	var strip := game.helipads.hangar.transform
	var where := strip * Transform3D(Basis(Vector3.UP, -PI * 0.5), at)
	_world.load_around(where.origin)
	game.player.place(where.translated(Vector3.DOWN * 8.0))
	var craft := Car.create(&"dipper") as Aircraft
	craft.transform = where
	game.add_child(craft)
	craft.fit({"paint": craft.paint, "fittings": {CraftArms.SLOT: CraftArms.FITTED}, "rounds": CraftArms.ROUNDS, "rockets": CraftArms.ROCKETS})
	game.player.enter_car(craft)
	craft.spool = 1.0
	await _look(game, strip * (at + Vector3(60, -8.0, 0)))
	return craft


## Turns her view until the place is in the middle of it.
func _look(game: Game, at: Vector3) -> void:
	for i in 12:
		game.player.car.linear_velocity = Vector3.ZERO
		var way := at - game.player.rig.global_position
		game.player.rig.yaw = atan2(-way.x, -way.z)
		game.player.rig.pitch = atan2(way.y, Vector2(way.x, way.z).length())
		game.player.rig._since_look = 0.0
		await physics_frames(3)


func _target(kind: StringName, at: Vector3) -> Car:
	var car := Car.create(kind)
	car.transform = _world.game.helipads.hangar.transform * Transform3D(Basis.IDENTITY, at)
	_world.game.add_child(car)
	return car


func test_fitted_and_loaded_in_the_hangar_only() -> void:
	var game := await _fresh()
	var pads := game.helipads
	var away := _entry(&"dipper", Helipads.ACRE)
	check(pads.shop_for(away).item(&"arms_fit").is_empty(), "the pad fits them too")
	var big := _entry(&"bustard")
	check(pads.shop_for(big, Helipads.HANGAR).item(&"arms_fit").is_empty(), "the transport takes them")
	game.profile.hangar.clear()
	var entry := _entry(&"dipper")
	_world.load_around(pads.hangar.transform * AcreHangar.STAND)
	game.player.place(pads.hangar.transform * Transform3D(Basis.IDENTITY, AcreHangar.POST + Vector3(0, 0.1, 1.5)))
	var craft := pads.bring(entry)
	await physics_frames(10)
	check(craft.arms == null, "it comes armed")
	var shop := pads.shop_for(entry, Helipads.HANGAR)
	var before := game.profile.money
	check(shop.buy(&"arms_fit") and before - game.profile.money == CraftArms.PRICE and CraftArms.PRICE >= 50000, "they cost %d" % (before - game.profile.money))
	check(craft.arms != null and craft.arms.rockets == CraftArms.ROCKETS and craft.arms.rounds == CraftArms.ROUNDS and craft.model.has_node(^"Pods"), "they are not on it")
	check(shop.item(&"arms_rockets").state == &"none", "a full drum takes more")
	craft.arms.load_up(100, 3)
	shop = pads.shop_for(entry, Helipads.HANGAR)
	before = game.profile.money
	check(shop.buy(&"arms_rockets") and before - game.profile.money == 5 * CraftArms.ROCKET_PRICE and craft.arms.rockets == CraftArms.ROCKETS and craft.arms.rounds == 100, "five rockets cost %d" % (before - game.profile.money))
	check(shop.buy(&"wasp") and craft.arms.rounds == 100 and CraftArms.on(craft.fittings), "paint takes them off")
	# Off and on again for nothing
	before = game.profile.money
	check(shop.buy(&"arms_off") and craft.arms == null and not craft.model.has_node(^"Pods"), "they cannot be taken off")
	check(shop.buy(&"arms_fit") and game.profile.money == before and craft.arms.rounds == 100, "they are paid for twice")
	# Saved, and loaded again
	craft.arms.load_up(77, 2)
	pads.note_all()
	check(game.profile.save(SAVE_AS) == OK, "it cannot be saved")
	var again := Profile.restore(SAVE_AS)
	check(CraftArms.on(again.hangar[0].fittings) and again.hangar[0].rockets == 2 and again.hangar[0].rounds == 77, "the book says %s" % [again.hangar[0]])
	# Away from the hangar nobody loads it
	craft.global_position += Vector3(0, 0, 400)
	check(pads.shop_for(entry, Helipads.HANGAR).item(&"arms_rockets").is_empty(), "it is loaded from afar")
	# A wreck takes what was in them with it, though not the pods.
	pads.put_away(entry)
	entry.health = 0.0
	check(pads.shop_for(entry, Helipads.HANGAR).buy(&"repair"), "it cannot be rebuilt")
	check(pads.craft_of(entry).arms != null and pads.craft_of(entry).arms.rockets == 0, "it comes back loaded")


func test_what_they_do_and_who_comes() -> void:
	var game := await _fresh()
	var craft := await _hang(game)
	var car := _target(&"saloon", Vector3(-60, 0.4, 43))
	await _look(game, car.global_position + Vector3.UP * 0.6)
	Input.action_press("craft_gun")
	await physics_frames(100)
	Input.action_release("craft_gun")
	await physics_frames(4)
	var shot := CraftArms.ROUNDS - craft.arms.rounds
	check(shot >= 9 and shot <= 12, "%d rounds in 100 ticks" % shot)
	check(car.health < car.spec.health - 60.0, "the gun cost the car %.0f" % (car.spec.health - car.health))
	check(game.heat.level == 4, "heat %d after the gun" % game.heat.level)
	check(craft.health == craft.spec.health, "it shoots itself")
	Input.action_press("craft_rocket")
	await physics_frames(2)
	Input.action_release("craft_rocket")
	check(craft.arms.rockets == CraftArms.ROCKETS - 1, "%d rockets left" % craft.arms.rockets)
	check(game.heat.level == 5, "heat %d after a rocket" % game.heat.level)
	await physics_frames(200)
	check(car.damage.burning or car.wrecked, "a rocket leaves the car %.0f" % car.health)
	check(craft.health > craft.spec.health * 0.98, "it hurts whoever fired it")
	check(craft.arms.rockets == CraftArms.ROCKETS - 1, "one press fires more than one")
	# People are hurt as by any other weapon, and stone is not.
	var person := Pedestrian.new()
	person.position = game.helipads.hangar.transform * Vector3(-40, 0.2, 43)
	game.add_child(person)
	await _look(game, person.global_position + Vector3.UP * 0.9)
	craft.launches = true
	await physics_frames(150)
	check(not is_instance_valid(person) or person.health.dead, "somebody stands in the blast and is well")
	# Empty is empty
	craft.arms.load_up(0, 0)
	craft.guns = true
	craft.launches = true
	await physics_frames(20)
	check(craft.arms.rounds == 0 and craft.arms.rockets == 0, "it fires what it has not got")


func test_boats_and_the_open_sea() -> void:
	var game := await _fresh()
	var strip := game.helipads.hangar.transform
	var at := strip * Vector3(0, 0, 1000)
	at.y = 0.0
	if Sea.depth(at.x, at.z) < 1.0 or CraftArms.near_people(game, at):
		at = Vector3(5700, 0, 900)
	check(Sea.depth(at.x, at.z) > 1.0, "the test found no sea at %s" % at)
	var craft := await _hang(game)
	craft.global_transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 12, 60))
	craft.reset_physics_interpolation()
	var boat := Car.create(CarSpec.BOATS[0])
	boat.position = at
	game.add_child(boat)
	await _look(game, boat.global_position + Vector3.UP * 0.4)
	check(craft.over_water, "it does not hang over the sea")
	Input.action_press("craft_rocket")
	await physics_frames(3)
	Input.action_release("craft_rocket")
	await physics_frames(170)
	check(boat.health < boat.spec.health * 0.6, "the boat has %.0f left" % boat.health)
	check(game.heat.level == 0, "somebody heard it out there")


## Whoever hangs over an empty field and fires into a street is not alone out there.
func test_from_the_fields_into_a_town() -> void:
	var game := await _fresh()
	var craft := await _hang(game)
	var strip := game.helipads.hangar.transform
	var field := Vector3.INF
	var street := Vector3.INF
	for i in 400:
		var at := strip * Vector3((i % 20 - 10) * 60.0, 0.0, (i / 20 - 10) * 60.0)
		if CraftArms.near_people(game, at):
			street = at if street == Vector3.INF else street
		elif Sea.depth(at.x, at.z) <= 0.0:
			field = at if field == Vector3.INF else field
	check(field != Vector3.INF and street != Vector3.INF, "the test found no field or no street")
	craft.freeze = true
	craft.set_physics_process(false)
	craft.arms.set_physics_process(false)
	craft.over_water = false
	craft.ground = field
	craft.arms.aim_point = field
	craft.arms._raise_hell(game, 4)
	check(game.heat.level == 0, "somebody heard it in the empty fields")
	craft.arms.aim_point = street
	craft.arms._raise_hell(game, 4)
	check(game.heat.level == 4, "heat %d after shots into a street" % game.heat.level)


func test_where_and_when_they_stay_shut() -> void:
	var game := await _fresh()
	var craft := await _hang(game)
	check(craft.arms.refusal(game, craft.arms.aim_point) == "", "shut without a reason")
	# The school: neither from over it nor into it, and a pupil in a blast elsewhere is spared.
	var school := SchoolRule.site.front * Vector3(0, 0, SchoolRule.site.depth * 0.5)
	check(craft.arms.refusal(game, school) != "", "it fires into the school")
	var pupil := Pedestrian.new()
	pupil.position = game.helipads.hangar.transform * Vector3(-50, 0.2, 43)
	game.add_child(pupil)
	pupil.add_to_group(SchoolRule.PUPILS)
	await _look(game, pupil.global_position)
	craft.arms._fire_rocket(game)
	await physics_frames(150)
	check(is_instance_valid(pupil) and not pupil.health.dead and pupil.health.current == pupil.health.maximum, "a pupil was hurt")
	game.heat.clear()
	craft.global_position = school + Vector3.UP * 60.0
	craft.ground = school
	Input.action_press("craft_gun")
	craft.launches = true
	await physics_frames(40)
	Input.action_release("craft_gun")
	check(craft.arms.rounds == CraftArms.ROUNDS and craft.arms.rockets == CraftArms.ROCKETS - 1 and game.heat.level == 0, "it fired over the school")
	check(craft.arms.shut != "", "and nobody says why not")
	# Jobs and races
	craft.global_transform = game.helipads.hangar.transform * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-120, 9, 43))
	craft.ground = craft.global_position - Vector3.UP * 9.0
	check(craft.arms.refusal(game, craft.ground) == "", "still shut")
	game.races.running = &"quay_dash"
	check(craft.arms.refusal(game, craft.ground) != "", "it fires during a race")
	game.races.running = &""
	game.director.mission = Mission.new()
	check(craft.arms.refusal(game, craft.ground) != "", "it fires during a job")
	game.director.mission = null
	for id: StringName in [&"quay_dash", &"night_timetable"]:
		check(game.races.refusal(id) == "Come back on the ground", "a race takes it: %s" % game.races.refusal(id))


func test_at_sollen_it_is_an_alarm() -> void:
	PortMaren.without_base = false
	var game := await _fresh()
	_world.load_around(SollenWay.gate())
	PortMaren.without_base = true
	game.player.health.maximum = 1e6
	game.player.health.current = 1e6
	check(_world.base != null, "there is no field")
	if _world.base == null:
		return
	game.profile.finish(StoryThree.ORDER[-1])
	game.profile.hour = 12.0
	var craft := await _hang(game)
	var at := SollenMap.at(Vector2(190, 0))
	craft.global_transform = Transform3D(Basis.IDENTITY, Vector3(at.x, SollenMap.LEVEL + 40.0, at.y))
	craft.reset_physics_interpolation()
	_world.load_around(craft.global_position)
	await _look(game, craft.global_position + Vector3(0, -30, -120))
	check(_world.base.garrison.state != Garrison.State.ALARM, "an alarm before it")
	craft.guns = true
	Input.action_press("craft_gun")
	await physics_frames(20)
	Input.action_release("craft_gun")
	check(_world.base.garrison.state == Garrison.State.ALARM, "nobody minds")
	check(game.heat.level == 0, "the constables hear it over there")
