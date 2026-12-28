extends Node
## Plays the dock fight many times with a simple stand-in for the player, and reports how often she wins. The stand-in only
## knows how to walk up and swing, so --tool is wrench or fists.
## godot --headless --fixed-fps 60 --path . res://scenes/fight_probe.tscn -- --tool=wrench --armed=wrench --times=10 --seed=1

func _ready() -> void:
	var options := {"tool": "wrench", "armed": "wrench", "times": "10", "seed": "1"}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		options[pair[0]] = pair[1]
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = "user://fight_%s.save" % options.seed
	add_child(world)
	var game := world.game
	game.population.max_cars = 0
	game.population.max_people = 0
	var ines := game.player
	if options.tool != "fists":
		ines.give(StringName(options.tool), 24)
	var spot: Transform3D = game.places[&"ferry_terminal"]
	var at := spot * (Story.STAND + Vector3(-6, 0.2, 0))
	game.prepare_ground.call(at)
	var wins := 0
	var left := 0.0
	var took := 0.0
	game.director._rng.seed = int(options.seed)
	for round in int(options.times):
		game.heat.clear()
		ines.health.revive()
		ines.wake()
		ines.place(Transform3D(spot.basis, at))
		await _ticks(30)
		ines.held = ines.weapons.size() - 1
		game.director._spawn_guards(3, StringName(options.armed), at)
		var ticks := 0
		while ticks < 120 * 60 and not ines.health.dead:
			var foe: Guard
			for guard in game.director.guards:
				if not guard.health.dead and (foe == null or guard.global_position.distance_to(ines.global_position) < foe.global_position.distance_to(ines.global_position)):
					foe = guard
			if foe == null:
				break
			var way := foe.global_position - ines.global_position
			way.y = 0.0
			ines.rig.yaw = atan2(-way.x, -way.z)
			var near := way.length() < 1.7
			_hold("move_forward", not near)
			_hold("fire", near and ticks % 24 < 12)
			if near:
				ines.rotation.y = ines.rig.yaw
			await _ticks(1)
			ticks += 1
		for action: String in ["move_forward", "fire"]:
			_hold(action, false)
		if not ines.health.dead and ticks < 120 * 60:
			wins += 1
			left += ines.health.current
			took += ticks / 120.0
		else:
			for guard in game.director.guards:
				print("  LOST after %.0f s, health %.0f: guard down %s, mood %d, at %s, she is at %s" % [ticks / 120.0, ines.health.current, guard.health.dead, guard.mood, guard.global_position.snappedf(0.1), ines.global_position.snappedf(0.1)])
		game.director._clear_guards()
		await _ticks(5)
	print("FIGHT %s against %s: won %d of %s, health left %.0f, %.1f s" % [options.tool, options.armed, wins, options.times, left / maxi(wins, 1), took / maxi(wins, 1)])
	DirAccess.remove_absolute(world.game.director.save_path)
	get_tree().quit()


func _hold(action: String, on: bool) -> void:
	if on != Input.is_action_pressed(action):
		if on:
			Input.action_press(action)
		else:
			Input.action_release(action)


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
