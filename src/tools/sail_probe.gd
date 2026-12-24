extends Node
## Plays the boat escape of Lee Shore again and again with a stand-in at the helm, and reports how it goes: how long the launches
## hold on, what they do to the boat, and when she gets home. --skill=1 weaves through the skerries, 0 runs straight for home.
## godot --headless --fixed-fps 60 --path . res://scenes/sail_probe.tscn -- --times=2 --seed=1 --skill=1

const LONGEST := 180  # seconds of play per round
const THROUGH: Array[Vector2] = [Vector2(442, 930), Vector2(330, 948), Vector2(281, 926), Vector2(246, 903), Vector2(205, 925), Vector2(150, 850), Vector2(20, 700), Vector2(-120, 590)]
const STRAIGHT: Array[Vector2] = [Vector2(442, 935), Vector2(320, 985), Vector2(170, 960), Vector2(60, 760), Vector2(-120, 590)]

var _game: Game


func _ready() -> void:
	var options := {"times": "2", "seed": "1", "skill": "1"}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		options[pair[0]] = pair[1]
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = "user://sail_%s.save" % options.seed
	add_child(world)
	_game = world.game
	_game.population.max_cars = 0
	_game.population.max_people = 0
	_game.dispatch._rng.seed = int(options.seed) * 77
	var won := 0
	for round in int(options.times):
		won += int(await _play(round, options.skill == "1"))
	print("SAIL skill %s: home %d of %s" % [options.skill, won, options.times])
	DirAccess.remove_absolute(_game.director.save_path)
	get_tree().quit()


func _play(round: int, weaves: bool) -> bool:
	var ines := _game.player
	var start := Berths.landing(&"lighthouse")
	_game.heat.clear()
	_game.dispatch.stand_down()
	ines.health.revive()
	ines.wake()
	_game.prepare_ground.call(start)
	ines.place(Transform3D(Basis.IDENTITY, start + Vector3.UP * 0.1))
	await _ticks(60)
	var mission := Story.build(&"lee_shore", _game.places)
	_game.director.run(mission, 3)
	await _ticks(60)
	var near := ines.nearest_car()
	if near == null:
		print("  round %d: no boat within reach, nearest at %s" % [round, _game.director._boat.global_position])
		return false
	ines.enter_car(near)
	var boat := near as Boat
	var way := (THROUGH if weaves else STRAIGHT).duplicate()
	var clock := 0
	var free_at := -1.0
	var seen := 0
	var most := 0
	var nearest := INF
	var bumps := [0, 0.0]
	var clock_now := [0]
	boat.impact.connect(func(strength: float, _at: Vector3) -> void:
		if strength > 2.0:
			bumps[0] += 1
			bumps[1] += (strength - 1.2) * 14.0
			if OS.get_cmdline_user_args().has("--trace=1"):
				var by := boat.get_colliding_bodies().map(func(body: Node) -> String: return "%s %s" % [body.name, body.get_class()])
				print("    bump %.1f at %s, %.1f s, speed %.1f, wet %.1f, by %s" % [strength, _at.snappedf(0.1), clock_now[0] / 120.0, boat.speed, boat.wet, by]))
	while mission.running and mission.index < 6 and clock < 120 * LONGEST and not ines.health.dead and is_instance_valid(boat) and not boat.wrecked and ines.car == boat:
		if mission.index == 5 and free_at < 0.0:
			way = [Vector2(70, 800), Vector2(-120, 590)] if boat.global_position.z > 780.0 else [] as Array[Vector2]
			way.append(_flat(Berths.mooring(&"boatyard").origin))
		elif way.is_empty() or mission.index < 5 and weaves and _pressed(boat):
			way = [_flat(boat.global_position + _away(boat) * 40.0)] as Array[Vector2]
		var to: Vector2 = way[0] - _flat(boat.global_position)
		if to.length() < (14.0 if mission.index < 5 or way.size() > 1 else 5.0):
			way.pop_front()
		var ahead := -boat.global_basis.z
		var wanted := Vector3(to.x, 0, to.y)
		if to.length() > 30.0:
			wanted = boat.clear_way(wanted)
		var off := ahead.signed_angle_to(wanted, Vector3.UP)
		_hold("move_right", clampf(-off * 1.6, 0.0, 1.0))
		_hold("move_left", clampf(off * 1.6, 0.0, 1.0))
		_hold("accelerate", 0.45 if absf(off) > 1.0 or mission.index == 5 and way.size() == 1 and to.length() < 35.0 else 1.0)
		await _ticks(12)
		clock += 12
		clock_now[0] = clock
		if mission.index == 5 and free_at < 0.0:
			free_at = clock / 120.0
		most = maxi(most, _game.dispatch.launches.size())
		for launch in _game.dispatch.launches:
			if is_instance_valid(launch):
				nearest = minf(nearest, launch.global_position.distance_to(boat.global_position))
				if Dispatch.helm_of(launch) and Dispatch.helm_of(launch).sees:
					seen += 12
					break
	for action: String in ["move_left", "move_right", "accelerate"]:
		_hold(action, 0.0)
	var home := mission.index == 6
	var hits := "%d costing %.0f" % bumps
	print("  round %d: %s after %.0f s, shaken off at %.0f s, in sight %.0f s, %d launches, nearest %.0f m, bumps %s, boat %.0f%%, health %.0f, at %s" % [round, "home" if home else "LOST at step %d" % mission.index,
		clock / 120.0, free_at, seen / 120.0, most, nearest, hits, (boat.health / boat.spec.health * 100.0) if is_instance_valid(boat) else 0.0, ines.health.current, ines.global_position.snappedf(1.0)])
	_game.director.abandon()
	if ines.car:
		ines.leave_car()
	await _ticks(5)
	if is_instance_valid(boat):
		boat.queue_free()
	return home


## A launch close enough to change her plans, once she is clear of the rocks.
func _pressed(boat: Boat) -> bool:
	return boat.global_position.x < 180.0 and _game.dispatch.launches.any(func(launch: Car) -> bool: return is_instance_valid(launch) and launch.global_position.distance_to(boat.global_position) < 60.0)


## The way a person would run: from the launches, over clear water, without doubling back.
func _away(boat: Boat) -> Vector3:
	var best := -boat.global_basis.z
	var most := -INF
	for i in 24:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0)
		var worth := (-boat.global_basis.z).dot(way) * 22.0
		for far: float in [20.0, 45.0, 80.0, 130.0]:
			var there := boat.global_position + way * far
			if Sea.depth(there.x, there.z) < 1.5 or Vector2(there.x, there.z).length() > 1050.0:
				worth -= 4000.0 / far
			for launch in _game.dispatch.launches:
				if is_instance_valid(launch):
					worth += minf(there.distance_to(launch.global_position + launch.linear_velocity * far / 18.0), 120.0) * 0.4
		if worth > most:
			most = worth
			best = way
	return best


static func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


func _hold(action: String, strength: float) -> void:
	if strength > 0.02:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
