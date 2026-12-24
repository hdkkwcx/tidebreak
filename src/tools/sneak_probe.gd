extends Node
## Sends a stand-in through the ferry hall to the ledger and out again, again and again, and reports how often she stays
## unseen. She picks her way by where the guards are looking now; with --careful=0 she simply jogs there.
## With a window, --shot=captures/noticed.png takes a picture the first time a guard is unsure.
## godot --headless --fixed-fps 60 --path . res://scenes/sneak_probe.tscn -- --times=4 --seed=1 --careful=1

const LONGEST := 170  # seconds of play per round
const STEP := 0.6

var _grid := AStarGrid2D.new()
var _hall: Transform3D
var _game: Game


func _ready() -> void:
	var options := {"times": "4", "seed": "1", "careful": "1"}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		options[pair[0]] = pair[1]
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = "user://sneak_%s.save" % options.seed
	add_child(world)
	_game = world.game
	_game.population.max_cars = 0
	_game.population.max_people = 0
	_hall = FerryHall.frame(world.city.map)
	_game.prepare_ground.call(_hall.origin)
	await _ticks(30)
	_survey()
	_game.director._rng.seed = int(options.seed)
	var careful: bool = options.careful == "1"
	var clean := 0
	var shot := false
	for round in int(options.times):
		_game.player.health.revive()
		_game.player.wake()
		_game.player.crouching = false
		_game.player.place(Transform3D(_hall.basis.rotated(Vector3.UP, PI), _hall * Vector3(-1.0, 0.1, -4.0)))
		await _ticks(20)
		var mission := Story.build(&"shift_change", _game.places)
		_game.director.run(mission, 2)
		var ticks := 0
		var most := 0.0
		var got := -1.0
		while mission.running and mission.index < 4 and not _game.director.seen and ticks < 120 * LONGEST:
			var out := mission.index == 3
			_go(Vector2(-1.0, -5.0) if out else Vector2(FerryHall.DESK.x, FerryHall.DESK.z), careful, out)
			_hold("interact", mission.can_use())
			await _ticks(12)
			ticks += 12
			if out and got < 0.0:
				got = ticks / 120.0
			if out and (_hall.affine_inverse() * _game.player.global_position).z < -2.0:
				_game.player.place(_game.player.global_transform.translated(-_hall.basis.z * 40.0))
			for man in _game.director.guards:
				if is_instance_valid(man):
					most = maxf(most, (man as Sentry).notice)
			if options.has("shot") and most > 0.3 and not shot:  # a picture of being noticed, when run with a window
				shot = true
				_game.player.rig.yaw += 0.6
				await _ticks(8)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://" + options.shot))
		var won: bool = mission.index == 4 and mission.reward == 1600
		clean += int(won)
		for action: String in ["move_forward", "interact"]:
			_hold(action, false)
		print("  round %d: %s after %.0f s, ledger at %.0f s, most noticed %.2f, at %s" % [round, "unseen" if won else ("SEEN" if _game.director.seen else "slow"), ticks / 120.0, got, most,
			(_hall.affine_inverse() * _game.player.global_position).snappedf(0.1)])
		_game.director.abandon()
		await _ticks(5)
	print("SNEAK careful %s: unseen %d of %s" % [options.careful, clean, options.times])
	DirAccess.remove_absolute(_game.director.save_path)
	get_tree().quit()


func _survey() -> void:
	_grid.region = Rect2i(-34, -10, 68, 41)
	_grid.cell_size = Vector2.ONE * STEP
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var body := CapsuleShape3D.new()
	body.radius = 0.36
	body.height = 1.1
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 1
	for x in range(_grid.region.position.x, _grid.region.end.x):
		for y in range(_grid.region.position.y, _grid.region.end.y):
			query.transform.origin = _hall * Vector3(x * STEP, 0.7, y * STEP)
			_grid.set_point_solid(Vector2i(x, y), not _game.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty())


func _go(goal: Vector2, careful: bool, _out: bool) -> void:
	var player := _game.player
	var local := _hall.affine_inverse() * player.global_position
	var here := Vector2i((Vector2(local.x, local.z) / STEP).round()).clamp(_grid.region.position, _grid.region.end - Vector2i.ONE)
	var there := Vector2i((goal / STEP).round())
	if careful:
		_grid.fill_weight_scale_region(_grid.region, 1.0)
		for man: Sentry in _game.director.guards:
			if not is_instance_valid(man) or man.mood == Constable.Mood.DOWN:
				continue
			for x in range(maxi(here.x - 12, _grid.region.position.x), mini(here.x + 13, _grid.region.end.x)):
				for y in range(maxi(here.y - 12, 0), mini(here.y + 13, _grid.region.end.y)):
					var head := _hall * Vector3(x * STEP, 1.0, y * STEP)
					var worth := 0.0
					if man._sees_spot(head, Sentry.SIGHT_RANGE):
						worth = 14.0 * Sentry.rate(head.distance_to(man.global_position), true, 1.0)
					elif _will_see(man, head):
						worth = 7.0 * Sentry.rate(head.distance_to(man.global_position), true, 1.0)
					elif head.distance_to(man.global_position) < 3.5:
						worth = 12.0
					if worth > 0.0:
						_grid.set_point_weight_scale(Vector2i(x, y), _grid.get_point_weight_scale(Vector2i(x, y)) + worth)
	var way := _grid.get_id_path(here, there, true)
	if careful and not player.crouching and local.z > -2.0:
		player.crouching = true
	var wait := careful and way.size() > 1 and _grid.get_point_weight_scale(way[1]) > 6.0 and _grid.get_point_weight_scale(here) < 3.0
	if way.size() < 2 or wait:
		_hold("move_forward", false)
		return
	var next := _hall * Vector3(way[1].x * STEP, 0, way[1].y * STEP)
	var to := next - player.global_position
	player.rig.yaw = atan2(-to.x, -to.z)
	_hold("move_forward", true)


## Whether a guard who keeps to his round will see a spot in three seconds.
func _will_see(man: Sentry, spot: Vector3) -> bool:
	var goal := man.rounds[man._stop]
	var way := goal - man.global_position
	way.y = 0.0
	var eyes := man.global_position + way.limit_length(Sentry.STROLL * 3.0) + Vector3.UP * 1.65
	if way.length() < Sentry.STROLL * 2.0:
		way = man.rounds[(man._stop + 1) % man.rounds.size()] - goal
		way.y = 0.0
	var line := spot - eyes
	if line.length() > Sentry.SIGHT_RANGE or way.angle_to(Vector3(line.x, 0, line.z)) > Sentry.HALF_CONE:
		return false
	return man.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, spot, 1)).is_empty()


func _hold(action: String, on: bool) -> void:
	if on != Input.is_action_pressed(action):
		if on:
			Input.action_press(action)
		else:
			Input.action_release(action)


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
