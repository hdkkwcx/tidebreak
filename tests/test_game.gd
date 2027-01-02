extends TestCase
## The systems running together in the sandbox.

const TICKS := 120
const SANDBOX := preload("res://scenes/sandbox.tscn")


func _start() -> Node:
	var sandbox := SANDBOX.instantiate()
	sandbox.game.director.save_path = "user://test_director.save"
	add_child(sandbox)
	await physics_frames(TICKS)
	return sandbox


func test_shot_from_the_crosshair_hits() -> void:
	var game: Game = (await _start()).game
	var target := Pedestrian.new()
	target.position = game.player.global_position + Vector3(0, 0, -8)
	game.population.add_child(target)
	game.player.rig.yaw = 0.0
	game.player.rig.pitch = -0.06
	game.player.held = 1
	Input.action_press("aim")
	await physics_frames(TICKS)
	var middle := (target.global_position + Vector3.UP - game.player.rig.global_position).normalized()
	game.player.rig.yaw = atan2(-middle.x, -middle.z)
	game.player.rig.pitch = asin(middle.y)
	await physics_frames(6)
	Input.action_press("fire")
	await physics_frames(4)
	Input.action_release("fire")
	Input.action_release("aim")
	check(game.player.weapon().loaded == 11, "%d rounds left" % game.player.weapon().loaded)
	check(target.health.current < 60.0, "missed")


func test_heat_brings_constables_and_defeat_recovers() -> void:
	var game: Game = (await _start()).game
	game.heat._report(&"trial", game.player.global_position, 12.0)
	check(game.heat.level == 3, "level %d" % game.heat.level)
	await physics_frames(TICKS * 8)
	check(game.dispatch.constables.size() >= 2, "%d constables came" % game.dispatch.constables.size())
	var before := game.profile.money
	game.player.take_damage(DamageInfo.make(1000.0, &"fall", Vector3.ZERO, Vector3.DOWN))
	await physics_frames(int(TICKS * 3.3))
	check(not game.player.health.dead and game.heat.level == 0, "did not recover")
	check(game.player.global_position.distance_to(game.places[&"hospital"].origin) < 3.0, "woke at %s" % game.player.global_position)
	check(game.profile.money == before - before / 10, "fined %d" % (before - game.profile.money))


func test_car_hurts_a_pedestrian_and_counts_against_the_driver() -> void:
	var game: Game = (await _start()).game
	var killings := [0]
	Events.crime_committed.connect(func(kind: StringName, _at: Vector3, _severity: float) -> void: killings[0] += int(kind == &"killing"))
	var car := game.player.nearest_car()
	check(car != null, "no car in reach")
	if car == null:
		return
	game.player.enter_car(car)
	var victim := Pedestrian.new()
	victim.position = car.global_position + Vector3(0, 0, -25)
	game.population.add_child(victim)
	game.population.people.append(victim)
	Input.action_press("accelerate")
	var before := 0.0
	for i in TICKS * 5:
		await physics_frames(1)
		if victim.health.current < 60.0:
			break
		before = car.linear_velocity.length()
	await physics_frames(10)
	Input.action_release("accelerate")
	check(car.linear_velocity.length() > before * 0.7, "the car went from %.1f to %.1f m/s" % [before, car.linear_velocity.length()])
	check(victim.health.dead, "health %.0f" % victim.health.current)
	check(killings[0] == 1, "%d killings recorded" % killings[0])


func test_getting_out_does_not_launch_the_car() -> void:
	var game: Game = (await _start()).game
	game.population.max_cars = 0
	var car := game.player.nearest_car()
	game.player.enter_car(car)
	await physics_frames(TICKS)
	game.player.leave_car()
	var fastest := 0.0
	for i in TICKS:
		await physics_frames(1)
		fastest = maxf(fastest, car.linear_velocity.length())
	check(fastest < 1.0, "the car reached %.1f m/s" % fastest)
	check(is_equal_approx(game.player.health.current, 100.0), "health %.0f" % game.player.health.current)
	check(not game.player._collider.disabled and game.player.is_on_floor(), "not solid again after getting out")


func test_first_mission_plays_in_the_world_and_saves() -> void:
	var game: Game = (await _start()).game
	var director := game.director
	check(director.offered() == &"slack_water", "offered %s" % director.offered())
	director.start(&"slack_water")
	var car := game.player.nearest_car()
	var before := game.profile.money
	for i in 40:
		if director.mission == null:
			break
		var step := director.mission.current()
		if step.get("by_car", false):
			if game.player.car == null:
				game.player.enter_car(car)
			car.global_position = step.at + Vector3.UP * 0.4
			car.linear_velocity = Vector3.ZERO
		else:
			if game.player.car:
				game.player.leave_car()
			game.player.place(Transform3D(Basis.IDENTITY, step.at + Vector3.UP * 0.1))
		Input.action_press("interact")
		await physics_frames(TICKS / 2)
	Input.action_release("interact")
	check(director.mission == null and game.profile.finished == [&"slack_water"], "finished %s" % [game.profile.finished])
	check(game.profile.money == before + 600, "paid %d" % (game.profile.money - before))
	var saved := Profile.restore(director.save_path)
	check(saved != null and saved.finished == [&"slack_water"], "not saved")
	for suffix: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(director.save_path + suffix)


func test_guards_count_and_defeat_returns_to_the_checkpoint() -> void:
	var game: Game = (await _start()).game
	var director := game.director
	director.start(&"shift_change")
	director.mission.begin(2)
	var place := game.player.global_position
	check(director.guards.size() == 3, "%d guards" % director.guards.size())
	director.guards[0].take_damage(DamageInfo.make(500.0, &"bullet", place, Vector3.FORWARD, game.player))
	await physics_frames(5)
	check(game.heat.level == 0, "a guard's death raised heat")
	game.player.take_damage(DamageInfo.make(1000.0, &"bullet", place, Vector3.FORWARD))
	await physics_frames(int(TICKS * 3.3))
	check(not director.mission.running and director.guards.is_empty(), "defeat did not end the attempt")
	director._retry()
	await physics_frames(10)
	check(director.mission.index == 2 and director.guards.size() == 3, "retry at step %d" % director.mission.index)
	check(game.player.global_position.distance_to(place) < 2.0, "retried %.1f m away" % game.player.global_position.distance_to(place))


## Whoever has been deleted neither hides the others who saw her nor the guards who are left.
func test_somebody_deleted_hides_nobody_else() -> void:
	var game: Game = (await _start()).game
	var spot := game.player.global_position
	var people: Array[Pedestrian] = []
	for i in 2:
		var person := Pedestrian.new()
		person.position = spot + Vector3(2.0 + i, 0.1, 0.0)
		game.population.add_child(person)
		people.append(person)
	game.population.people.assign(people)
	people[0].free()
	check(game.population.witnesses(spot, 30.0).has(people[1]), "a witness is missing")
	game.population.people.assign([people[1]])
	game.director._spawn_guards(3, &"pistol", spot)
	game.director.guards[0].free()
	check(game.director._state().get("foes") == 2, "%s guards are left" % game.director._state().get("foes"))
	game.director._clear_guards()
