extends TestCase
## The troops of Sollen Field: who is challenged and who is not, how the alarm starts and ends, and that the constabulary has no part in it.

const SAVE := "user://test_garrison.save"

var world: PortMaren


func _open() -> Garrison:
	PortMaren.alone = false
	PortMaren.without_base = false
	world = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	PortMaren.alone = true
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	world.game.profile.finish(Story.ORDER[-1])
	world.day.hours_per_second = 0.0
	world.day.hour = 11.0
	world.load_around(SollenWay.gate())
	PortMaren.without_base = true
	return world.base.garrison


func _put(p: Vector2, high := SollenMap.LEVEL) -> void:
	var at := SollenMap.at(p)
	var spot := Vector3(at.x, high + 0.3, at.y)
	world.load_around(spot)
	world.game.player.place(Transform3D(Basis.IDENTITY, spot))


func _until(done: Callable, seconds: float) -> bool:
	for i in int(seconds * 12.0):
		if done.call():
			return true
		await physics_frames(10)
	return done.call()


func test_warning_then_alarm_then_calm() -> void:
	var garrison := _open()
	var game := world.game
	_put(Vector2(-40, -260))
	check(await _until(func() -> bool: return garrison.soldiers.size() >= 8, 6.0), "%d soldiers near the hangars" % garrison.soldiers.size())
	check(garrison.soldiers.size() <= Garrison.MOST, "%d soldiers" % garrison.soldiers.size())
	check(await _until(func() -> bool: return garrison.state != Garrison.State.CALM, 25.0), "she walks about on the apron and nobody minds")
	check(garrison.state == Garrison.State.WARNING, "they shoot without a word")
	check(game.player.health.current >= game.player.health.maximum - 0.1, "hurt during the warning")
	check(await _until(func() -> bool: return garrison.state == Garrison.State.ALARM, 40.0), "she stays and nothing follows")
	check(garrison.soldiers.all(func(man: Soldier) -> bool: return man.watch == Sentry.Watch.ALARM), "somebody goes on with his round")
	game.player.health.maximum = 100000.0
	game.player.health.current = 100000.0
	check(await _until(func() -> bool: return game.player.health.current < 99999.0, 25.0), "nobody hits her in the open")
	check(game.heat.level == 0, "the constabulary knows, at level %d" % game.heat.level)
	# Far out over the sea they give up, and stay where they are.
	var out := Vector3(SollenMap.MIDDLE.x + 900.0, 60.0, SollenMap.MIDDLE.y)
	game.player.set_physics_process(false)
	game.player.global_position = out
	check(await _until(func() -> bool: return garrison.state == Garrison.State.CALM, 20.0), "the alarm goes on for ever")
	check(garrison.soldiers.all(func(man: Soldier) -> bool: return garrison.is_on_base(man.global_position)), "somebody left the island")
	check(not garrison.exposed, "they would know her again")
	world.free()


func test_a_uniform_and_a_lorry_pass_but_a_theft_does_not() -> void:
	var garrison := _open()
	var game := world.game
	game.profile.outfit = {"id": FieldDesks.UNIFORM}
	_put(Vector2(-40, -260))
	await _until(func() -> bool: return garrison.soldiers.size() >= 8, 6.0)
	await physics_frames(120 * 8)
	check(garrison.state == Garrison.State.CALM, "a uniform is no use at a distance")
	# At the gate the boom goes up for a lorry and stays down for a coupe.
	game.profile.outfit = {}
	var gate := world.base.gate
	var before := gate.global_position + Vector3(-12, 0.8, 5.5)
	world.load_around(before)
	for type: StringName in [&"lorry", &"coupe"]:
		var car := Car.create(type)
		car.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), before)
		game.add_child(car)
		game.player.enter_car(car)
		await physics_frames(200)
		check((gate._open > 0.9) == (type == &"lorry"), "for a %s the boom stands at %.2f" % [type, gate._open])
		if type == &"coupe":
			garrison.call_off("")
			car.linear_velocity = Vector3(16, 0, 0)
			await physics_frames(90)
			check(gate.broken and garrison.state == Garrison.State.ALARM, "she drives through and nobody minds: broken %s, state %d, car at %s" % [gate.broken, garrison.state, car.global_position - gate.global_position])
			var loose := gate.get_children().filter(func(node: Node) -> bool: return node is RigidBody3D)
			check(loose.size() == 1 and (loose[0] as RigidBody3D).collision_mask & (1 << 2) != 0, "the broken boom does not give way to cars: whoever drives into it stops dead")
		game.player.leave_car()
		car.queue_free()
		await physics_frames(5)
	garrison.call_off("")
	# In uniform she may even sit down in a helicopter, but not take off.
	game.profile.outfit = {"id": FieldDesks.UNIFORM}
	var pad := world.base.line.stands[0].origin
	_put(SollenMap.local(pad.x, pad.z) + Vector2(6, 0))
	check(await _until(func() -> bool: return is_instance_valid(world.base.line._craft[0]) and not world.base.line._craft[0].freeze, 6.0), "no helicopter on the pad")
	var craft := world.base.line._craft[0]
	game.player.enter_car(craft)
	await physics_frames(60)
	check(garrison.state == Garrison.State.CALM, "sitting down in it sets off the alarm")
	Input.action_press("fly_rise")
	var up := await _until(func() -> bool: return garrison.state == Garrison.State.ALARM, 15.0)
	Input.action_release("fly_rise")
	check(up, "she flies off with it and nobody minds, %.1f m up" % (craft.global_position.y - pad.y))
	check(game.heat.level == 0, "the constabulary knows")
	world.free()


func test_night_and_the_switch_make_them_see_less() -> void:
	var garrison := _open()
	world.day.hour = 11.0
	_put(Vector2(-40, -700))
	await physics_frames(60)
	var day := garrison.sight
	world.day.hour = 23.5
	await physics_frames(60)
	var night := garrison.sight
	world.base.lights.burning = false
	await physics_frames(60)
	check(day > night + 5.0 and night > garrison.sight + 5.0, "by day %.0f m, by night %.0f, in the dark %.0f" % [day, night, garrison.sight])
	world.free()
