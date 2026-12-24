extends TestCase
## The systems running together in the sandbox.

const TICKS := 120
const SANDBOX := preload("res://scenes/sandbox.tscn")


func _start() -> Node:
	var sandbox := SANDBOX.instantiate()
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
	check(game.constables.size() >= 2, "%d constables came" % game.constables.size())
	var before := game.profile.money
	game.player.take_damage(DamageInfo.make(1000.0, &"fall", Vector3.ZERO, Vector3.DOWN))
	await physics_frames(int(TICKS * 3.3))
	check(not game.player.health.dead and game.heat.level == 0, "did not recover")
	check(game.player.global_position.distance_to(Vector3(-60, 0, 0)) < 3.0, "woke at %s" % game.player.global_position)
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
	await physics_frames(TICKS * 5)
	Input.action_release("accelerate")
	check(victim.health.dead, "health %.0f" % victim.health.current)
	check(killings[0] == 1, "%d killings recorded" % killings[0])
