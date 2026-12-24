extends TestCase
## Weather: what follows what, smooth changes, wet streets, lightning, and what the sky makes of it.


func _weather() -> Weather:
	var weather := Weather.new()
	add_child(weather)
	return weather


func test_every_kind_leads_to_known_kinds() -> void:
	for kind: StringName in Weather.KINDS:
		check(Weather.NEXT.has(kind), "%s leads nowhere" % kind)
		for next: StringName in Weather.NEXT[kind]:
			check(Weather.KINDS.has(next) and next != kind, "%s leads to %s" % [kind, next])
	for kind: StringName in [&"clear", &"mist"]:
		check(not Weather.NEXT[kind].has(&"storm"), "a storm comes out of nowhere after %s" % kind)


func test_odds_over_many_changes() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 4
	var hours := {}
	var total := 0.0
	var hour := 8.0
	var kind := &"clear"
	for i in 4000:
		var stay := random.randf_range(Weather.KINDS[kind][4], Weather.KINDS[kind][5])
		hours[kind] = hours.get(kind, 0.0) + stay
		total += stay
		hour = fposmod(hour + stay, 24.0)
		kind = Weather.choose(kind, hour, random.randf())
	check(hours.size() == Weather.KINDS.size(), "only saw %s" % [hours.keys()])
	var share := func(id: StringName) -> float: return hours[id] / total
	check(share.call(&"clear") > 0.4 and share.call(&"clear") < 0.7, "clear for %.2f of the time" % share.call(&"clear"))
	check(share.call(&"rain") > 0.06 and share.call(&"rain") < 0.2, "rain for %.2f" % share.call(&"rain"))
	check(share.call(&"storm") > 0.005 and share.call(&"storm") < 0.06, "storm for %.2f" % share.call(&"storm"))


func test_mist_belongs_to_the_morning() -> void:
	var count := func(hour: float) -> int:
		var found := 0
		for i in 1000:
			if Weather.choose(&"clear", hour, i / 1000.0) == &"mist":
				found += 1
		return found
	check(count.call(5.0) > 3 * count.call(14.0), "mist %d at dawn, %d after noon" % [count.call(5.0), count.call(14.0)])


func test_changes_are_smooth_and_announced_once() -> void:
	var weather := _weather()
	var heard: Array[StringName] = []
	var listen := func(kind: StringName) -> void: heard.append(kind)
	Events.weather_changed.connect(listen)
	weather.advance(0.1, 0.0, 12.0)
	check(heard == [&"clear"], "started with %s" % [heard])
	weather.change_to(&"rain", true)
	weather.advance(0.1, 0.0, 12.0)
	check(heard.size() == 1, "announced rain under a clear sky")
	var biggest := 0.0
	var before := [weather.overcast, weather.mist, weather.rain, weather.wind]
	for i in int(Weather.BLEND_SECONDS * 10.0) + 5:
		weather.advance(0.1, 0.0, 12.0)
		var now := [weather.overcast, weather.mist, weather.rain, weather.wind]
		for j in 4:
			biggest = maxf(biggest, absf(now[j] - before[j]))
		before = now
	check(biggest < 0.01, "jumped by %.3f in a tenth of a second" % biggest)
	check(is_equal_approx(weather.rain, Weather.KINDS[&"rain"][2]), "rain settled at %.2f" % weather.rain)
	check(heard == [&"clear", &"rain"], "heard %s" % [heard])
	Events.weather_changed.disconnect(listen)
	Events.weather_changed.emit(&"clear")
	weather.free()


func test_weather_moves_on_unless_held() -> void:
	var weather := _weather()
	weather.set_now(&"cloudy")
	weather.advance(0.1, 100.0, 12.0)
	check(weather.kind == &"cloudy", "held weather became %s" % weather.kind)
	weather.hold = false
	weather.advance(0.1, 100.0, 12.0)
	check(weather.kind != &"cloudy", "cloud never moved on")
	weather.free()


func test_streets_soak_then_dry() -> void:
	var weather := _weather()
	check(Weather.wetness == 0.0 and Weather.grip() == 1.0, "started wet")
	weather.set_now(&"storm")
	check(Weather.wetness == 1.0 and Weather.grip() < 0.9 and Weather.grip() > 0.7, "grip %.2f in a storm" % Weather.grip())
	weather.change_to(&"clear", true)
	for i in 60:
		weather.advance(1.0, 0.0, 12.0)
	check(Weather.wetness > 0.5, "dried in a minute")
	for i in 400:
		weather.advance(1.0, 0.0, 12.0)
	check(Weather.wetness == 0.0, "still %.2f wet" % Weather.wetness)
	weather.set_now(&"rain")
	weather.free()
	check(Weather.wetness == 0.0, "wet streets outlived the weather")


func test_wet_roads_lengthen_braking() -> void:
	var distances: Array[float] = []
	for wet: float in [0.0, 1.0]:
		var ground := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var slab := BoxShape3D.new()
		slab.size = Vector3(60, 1, 400)
		shape.shape = slab
		ground.add_child(shape)
		ground.position = Vector3(3000, -0.5, 0)
		add_child(ground)
		var car := Car.create(&"saloon")
		car.position = Vector3(3000, 0.6, 150)
		add_child(car)
		car.engine_on = true
		await physics_frames(60)
		Weather.wetness = wet
		car.linear_velocity = Vector3(0, 0, -22)
		car.brake = 1.0
		var from := car.global_position.z
		for i in 900:
			await get_tree().physics_frame
			if car.linear_velocity.length() < 0.5:
				break
		distances.append(from - car.global_position.z)
		car.queue_free()
		ground.queue_free()
		await physics_frames(2)
	Weather.wetness = 0.0
	check(distances[1] > distances[0] * 1.05 and distances[1] < distances[0] * 1.5, "stopped in %.1f m dry, %.1f m wet" % distances)


func test_lightning_fades_and_only_strikes_in_storms() -> void:
	check(Lightning.level(0.0) == 1.0 and Lightning.level(0.6) == 0.0, "flash does not end")
	var cycle := DayCycle.new()
	cycle.hours_per_second = 0.0
	add_child(cycle)
	cycle.weather.set_now(&"rain")
	cycle.apply()
	check(not cycle.lightning.active, "lightning in plain rain")
	cycle.weather.set_now(&"storm")
	cycle.apply()
	check(cycle.lightning.active, "no lightning in a storm")
	var strikes: Array[float] = []
	cycle.lightning.struck.connect(func(_at: Vector3, distance: float) -> void: strikes.append(distance))
	cycle.lightning.strike(686.0, 0.0)
	check(strikes.size() == 1 and is_equal_approx(cycle.lightning._thunder[-1].wait, 2.0), "thunder is not two seconds behind")
	cycle.queue_free()
	await get_tree().process_frame


func test_cloud_dims_the_sun_and_only_one_light_casts_shadows() -> void:
	var cycle := DayCycle.new()
	add_child(cycle)
	cycle.hour = 12.0
	cycle.weather.set_now(&"clear")
	cycle.apply()
	var bright := cycle._sun.light_energy
	cycle.weather.set_now(&"storm")
	cycle.apply()
	check(cycle._sun.light_energy < bright * 0.3, "sun %.2f in a storm, %.2f in the clear" % [cycle._sun.light_energy, bright])
	check(cycle.rain.amount > 0.9, "a storm without rain")
	for i in 96:
		cycle.hour = i * 0.25
		cycle.apply()
		check(not (cycle._sun.visible and cycle._moon.visible), "sun and moon both shine at %.2f" % cycle.hour)
	cycle.queue_free()
	await get_tree().process_frame
