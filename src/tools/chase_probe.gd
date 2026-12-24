extends Node
## Plays the photographer chase many times with a simple stand-in at the wheel, and reports how often she stops him.
## godot --headless --fixed-fps 60 --path . res://scenes/chase_probe.tscn -- --times=6 --seed=1 --speed=27 --traffic=26

const LONGEST := 150  # seconds of play per round

## Follows the quarry along the roads and rams him from close by. Runs after Player, whose controls it replaces.
class Chaser extends RouteDriver:
	var prey: Car
	var fast := 27.0

	func _ready() -> void:
		_car = get_parent() as Car
		process_physics_priority = 10

	func _goal() -> Vector3:
		return prey.global_position if is_instance_valid(prey) else _car.global_position

	func _ignored() -> Array[RID]:
		return [prey.get_rid()] if is_instance_valid(prey) else []

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(prey):
			_hold()
			return
		if _back > 0.0:
			_reverse(delta)
			return
		var apart := _car.global_position.distance_to(prey.global_position)
		if apart < 26.0:
			var lead := clampf(apart / maxf(_car.speed, 8.0), 0.0, 0.7)
			_steer_past(prey.global_position + prey.linear_velocity * lead, minf(fast, prey.linear_velocity.length() + 7.0), delta)
		else:
			_plan_wait -= delta
			if _plan_wait <= 0.0:
				_plan_wait = 1.0
				_plan(prey.global_position)
			_steer_past(_ahead(5.0 + maxf(_car.speed, 0.0) * 0.55), minf(fast, _bend_speed()), delta)
		_check_stuck(delta)


func _ready() -> void:
	var options := {"times": "6", "seed": "1", "speed": "27", "traffic": "26"}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		options[pair[0]] = pair[1]
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = "user://chase_%s.save" % options.seed
	add_child(world)
	var game := world.game
	game.population.max_cars = int(options.traffic)
	game.population.max_people = 0
	var spot: Transform3D = game.places[&"cable_car_base"]
	var at := spot * (Story.STAND + Vector3(0, 0.2, 0))
	var wins := 0
	var times: Array[float] = []
	for round in int(options.times):
		game.heat.clear()
		game.player.health.revive()
		if game.player.car:
			game.player.leave_car()
		game.prepare_ground.call(at)
		game.player.place(Transform3D(spot.basis, at))
		await _ticks(60)
		var mission := Story.build(&"high_line", game.places)
		var why := ["stuck"]
		mission.failed.connect(func(reason: String) -> void: why[0] = reason)
		game.director.run(mission, 2)
		var quarry := game.director.quarry
		quarry.driver.rng.seed = int(options.seed) * 100 + round
		var ticks := 0
		await _ticks(120 * 4)  # to walk to the car
		game.player.enter_car(quarry.loan)
		var chaser := Chaser.new()
		chaser.graph = game.graph
		chaser.prey = quarry.car
		chaser.fast = float(options.speed)
		quarry.loan.add_child(chaser)
		var most := 0.0
		var run := 0.0
		var last := quarry.car.global_position
		var nerve := 1.0
		var theirs := game.player.car
		while mission.running and mission.index == 2 and ticks < 120 * LONGEST:
			await _ticks(1)
			ticks += 1
			if ticks % 60 == 0 and is_instance_valid(quarry) and is_instance_valid(quarry.car):
				nerve = quarry.driver.nerve()
				if options.has("trace") and ticks % 240 == 0:
					print("    %3d s he is at %s doing %.0f, lead %.0f; she is at %s doing %.0f, tries %d, swerve %.1f" % [ticks / 120, quarry.car.global_position.snappedf(1.0),
						quarry.car.speed, quarry.driver.lead(), theirs.global_position.snappedf(1.0), theirs.speed, chaser._tries, chaser._swerve])
				most = maxf(most, quarry.driver.lead())
				run += quarry.car.global_position.distance_to(last)
				last = quarry.car.global_position
		var won := mission.running and mission.index == 3
		wins += int(won)
		if won:
			times.append(ticks / 120.0)
		print("  round %d: %s after %.0f s, he drove %.0f m, longest lead %.0f m, nerve %.2f, her car %.2f, she is alive %s" % [round,
			"caught" if won else "lost: " + why[0], ticks / 120.0, run, most, nerve,
			theirs.health / theirs.spec.health if is_instance_valid(theirs) else -1.0, not game.player.health.dead])
		if is_instance_valid(chaser):
			chaser.queue_free()
		game.director.abandon()
		await _ticks(5)
	times.sort()
	print("CHASE at %s m/s: caught %d of %s, median %.0f s" % [options.speed, wins, options.times, times[times.size() / 2] if not times.is_empty() else -1.0])
	DirAccess.remove_absolute(world.game.director.save_path)
	get_tree().quit()


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
