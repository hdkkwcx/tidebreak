extends TestCase
## The radio masts of Skelmar: that they stand free, that Ines can climb each of them, throw the switch and come down again,
## and that each brings one more programme.

const SAVE := "user://test_masts.save"

var _world: PortMaren


func _start() -> PortMaren:
	PortMaren.alone = false
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	world.game.profile.finished.append(Story.ORDER[-1])
	add_child(world)
	for i in 6000:
		if world.skelmar and world.skelmar._opening.is_empty():
			break
		await get_tree().process_frame
	check(world.skelmar != null, "the second island never came")
	_world = world
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	return world


func _end() -> void:
	for action: StringName in [&"move_forward", &"move_back", &"sprint"]:
		Input.action_release(action)
	_world.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	PortMaren.alone = true
	for file: String in [SAVE, SAVE + ".bak"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	check(Ladder.all.is_empty(), "%d ladders stay behind" % Ladder.all.size())


## Climbs the ladder she stands before, one way or the other.
func _climb(ladder: Ladder, action: StringName) -> void:
	var player := _world.game.player
	player.take_ladder(ladder)
	Input.action_press(action)
	Input.action_press(&"sprint")
	for i in int(ladder.high / 3.4 * 120.0) + 200:
		await get_tree().physics_frame
		if player.ladder == null:
			break
	Input.action_release(action)
	Input.action_release(&"sprint")
	await physics_frames(25)


## Walks her to a place in a straight line. False if something is in the way.
func _walk(to: Vector3, near := 0.45, most := 700) -> bool:
	var player := _world.game.player
	for i in most:
		var way := to - player.global_position
		way.y = 0.0
		if way.length() < near:
			break
		player.rig.yaw = atan2(-way.x, -way.z)
		Input.action_press(&"move_forward")
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	await physics_frames(12)
	return Vector2(to.x - player.global_position.x, to.z - player.global_position.z).length() < near + 0.35


func test_they_can_all_be_climbed() -> void:
	var world := await _start()
	var game := world.game
	var player := game.player
	var masts := game.masts.all
	check(masts.size() == 12, "%d masts" % masts.size())
	for mast in masts:
		var name := Masts.title(mast.index)
		# From the road along the slabs to the foot; Meridian from the door of its lift.
		var stops: Array[Vector3] = []
		for k in range(0, mast.way.size(), 6):
			stops.append(mast.way[k])
		if mast.index == 3:
			stops = [mast.front * Vector3(-2.0, 0.1, -1.2), mast.front * Vector3(-9.0, 0.1, -1.2)]
		else:
			stops.append(mast.front * Vector3(0, 0.1, 0.4 if mast.index != 2 else 0.9))
		player.place(Transform3D(Basis.IDENTITY, stops[0] + Vector3.UP * 0.25))
		for at: Vector3 in [stops[0], mast.front.origin]:
			world.load_around(at)
		await physics_frames(10)
		for stop in stops:
			if not await _walk(stop, 0.6):
				check(false, "%s: she is stuck at %s on the way to %s" % [name, mast.front.affine_inverse() * player.global_position, mast.front.affine_inverse() * stop])
				player.place(Transform3D(Basis.IDENTITY, stop + Vector3.UP * 0.3))
				await physics_frames(10)
		check(await _walk(mast.ladders[0].foot.origin), "%s: the foot of the ladder cannot be reached, she is at %s" % [name, mast.front.affine_inverse() * player.global_position])
		for ladder in mast.ladders:
			if ladder != mast.ladders[0]:
				await _round_to(mast, ladder.foot.origin)
			check(Ladder.near(player.global_position) == ladder, "%s: ladder %d is not at hand at %s" % [name, mast.ladders.find(ladder) + 1, mast.front.affine_inverse() * player.global_position])
			await _climb(ladder, &"move_forward")
			check(player.ladder == null and player.global_position.distance_to(ladder.top) < 0.5, "%s: she is at %s, the landing at %s" % [name, player.global_position, ladder.top])
		await _round_to(mast, mast.box * Vector3(0, 0, -0.8))
		await physics_frames(30)
		check(game.masts.offered() == mast.index, "%s: no switch at hand at %s" % [name, mast.box.affine_inverse() * player.global_position])
		var before := game.masts.count()
		game.masts.switch_on(game.masts.offered())
		check(game.masts.count() == before + 1 and game.masts.offered() == -1, "%s: the switch did nothing" % name)
		await _try_to_fall(mast)
		var down := mast.ladders.duplicate()
		down.reverse()
		for ladder: Ladder in down:
			await _round_to(mast, ladder.top)
			check(Ladder.near(player.global_position) == ladder and ladder.from_top(player.global_position), "%s: no way down at %s" % [name, mast.front.affine_inverse() * player.global_position])
			await _climb(ladder, &"move_back")
			check(player.ladder == null and player.global_position.distance_to(ladder.foot.origin) < 0.6, "%s: she came down at %s" % [name, mast.front.affine_inverse() * player.global_position])
		check(not player.health.dead and player.health.current > 99.0, "%s hurt her" % name)
	for i: int in [3, 7, 9]:  # a game saved at the top begins there again: over a roof, over a field, over the mud
		player.place(Transform3D(Basis.IDENTITY, masts[i].box * Vector3(0, 0.1, -0.8)))
		world.load_around(player.global_position)
		await physics_frames(20)
		check(game.interface.save_game(), "could not save on %s" % Masts.title(i))
		player.place(Transform3D(Basis.IDENTITY, masts[0].front * Vector3(0, 1.0, -3.0)))
		world.enter(Profile.restore(SAVE))
		await physics_frames(90)
		check(player.global_position.distance_to(masts[i].box * Vector3(0, 0, -0.8)) < 0.5, "%s: loaded, she stands at %s" % [Masts.title(i), player.global_position])
	check(game.masts.count() == 12 and AudioDirector.stations().size() == 4, "%d masts, %d stations" % [game.masts.count(), AudioDirector.stations().size()])
	check(AudioDirector.stations()[3].pieces.size() == 13, "%d programmes" % AudioDirector.stations()[3].pieces.size())
	await _end()


## Walks round the spine of the mast on a deck, keeping off the hatch.
func _round_to(mast: MastSites.Mast, to: Vector3) -> void:
	var into := mast.front.affine_inverse()
	var player := _world.game.player
	var here := into * player.global_position
	var goal := into * to
	var foot := MastSites.base(MastSites.TABLE[mast.index])
	if (here.z - foot.z) * (goal.z - foot.z) < 0.0 and absf(here.y - goal.y) < 1.0 and absf(here.x) < 2.0 and absf(goal.x) < 2.0:
		await _walk(mast.front * Vector3(1.2, here.y, foot.z + signf(here.z - foot.z) * 0.3), 0.3)
		await _walk(mast.front * Vector3(1.2, here.y, goal.z), 0.3)
	await _walk(to, 0.25)


## Runs against the rail on all four sides of the top deck.
func _try_to_fall(mast: MastSites.Mast) -> void:
	var player := _world.game.player
	var level := mast.box.origin.y
	for degrees: float in [0.0, 90.0, 180.0, 270.0]:
		player.rig.yaw = deg_to_rad(degrees)
		Input.action_press(&"move_forward")
		Input.action_press(&"sprint")
		await physics_frames(70)
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await physics_frames(20)
	check(absf(player.global_position.y - level) < 0.4, "%s: she fell off the top to %s" % [Masts.title(mast.index), player.global_position])
	if absf(player.global_position.y - level) > 0.4:
		player.place(Transform3D(Basis.IDENTITY, mast.ladders[-1].top))
	else:  # back to the box, wherever the running left her
		player.place(Transform3D(Basis.IDENTITY, mast.box * Vector3(0, 0.1, -0.8)))
	await physics_frames(15)
