extends TestCase
## The law courts by night, played with the controls: a stand-in that creeps from cover to cover must be able to photograph the register
## unseen, and one that simply walks up to it must not.

const TICKS := 120
const SAVE := "user://test_closed_session.save"
const STEP := 12  # ticks between two decisions
## Where she can kneel, from outside the door to the chair behind the bench: x and z from the front of the plot.
const ROUTE: Array[Vector2] = [Vector2(2.6, 16.4), Vector2(5.2, 22.25), Vector2(4.6, 26.25), Vector2(2.6, 27.62), Vector2(6.5, 32.1), Vector2(3.2, 33.75), Vector2(1.2, 33.8)]
## Corners on the way to each of them.
const VIA: Array[Array] = [[], [Vector2(0.8, 17.2), Vector2(0.9, 18.6), Vector2(2.6, 22.4)], [Vector2(0.8, 23.8), Vector2(0.8, 26.2)], [Vector2(0.7, 26.3), Vector2(0.7, 27.6)],
	[Vector2(4.6, 27.6), Vector2(4.6, 30.7), Vector2(5.1, 31.35), Vector2(6.4, 31.4)], [Vector2(6.4, 33.3), Vector2(5.8, 34.1), Vector2(4.6, 34.1)], []]
const PACE := 1.6

var _world: PortMaren


func _start() -> Game:
	PortMaren.alone = false
	_world = load("res://scenes/port_maren.tscn").instantiate()
	_world.game.director.save_path = SAVE
	add_child(_world)
	_world.game.population.max_cars = 0
	_world.game.population.max_people = 0
	_world.game.profile.finished.assign(Story.ORDER)
	_world.load_around(Vector3(SkelmarMap.MIDDLE.x, 0, SkelmarMap.MIDDLE.y))
	PortMaren.alone = true
	await physics_frames(20)
	return _world.game


func _stop() -> void:
	for action: String in ["move_forward", "interact", "crouch", "jump"]:
		Input.action_release(action)


## Seconds taken, or -1 if she was seen or never got there.
func _sneak(game: Game, seed_value: int, careful: bool) -> float:
	var director := game.director
	var courts: Transform3D = game.places[&"law_courts"]
	director._rng.seed = seed_value
	game.prepare_ground.call(courts.origin)
	game.player.place(courts * Transform3D(Basis(Vector3.UP, PI), Vector3(ROUTE[0].x, StoryTwo.LAW + 0.1, ROUTE[0].y)))
	director.start(&"closed_session")
	director.mission.begin(1)
	await physics_frames(10)
	var ines := game.player
	ines.crouching = careful
	var ticks := 0
	if not careful:
		ticks = await _walk(game, courts, [Vector2(0.4, 17.0), Vector2(0.4, 30.3), Vector2(1.4, 32.4)], TICKS * 40)
	var at_cover := 0
	while careful and director.mission and director.mission.index == 1 and not director.seen and ticks < TICKS * 170:
		if at_cover == ROUTE.size() - 1:
			Input.action_press("interact")
			await physics_frames(STEP)
			ticks += STEP
		elif _is_safe(director, courts, _legs(at_cover, at_cover + 1)):
			at_cover += 1
			ticks += await _walk(game, courts, _legs(at_cover - 1, at_cover).slice(1), TICKS * 14)
		elif at_cover > 0 and not _is_safe(director, courts, [ROUTE[at_cover], ROUTE[at_cover] + Vector2(0.01, 0)]) and _is_safe(director, courts, _legs(at_cover, at_cover - 1)):
			at_cover -= 1
			ticks += await _walk(game, courts, _legs(at_cover + 1, at_cover).slice(1), TICKS * 14)
		else:
			await physics_frames(STEP)
			ticks += STEP
	var done := director.mission != null and director.mission.index == 2 and not director.seen
	if not done:
		var at := courts.affine_inverse() * ines.global_position
		print("stand-in %d, %s: stopped at %s near cover %s, seen %s" % [seed_value, "careful" if careful else "careless", at.snappedf(0.1), at_cover, director.seen])
		for man: Sentry in director.guards:
			var where := courts.affine_inverse() * man.global_position
			var look := courts.basis.inverse() * -man.global_basis.z
			if careful: print("    man at (%.1f, %.1f) looking (%.1f, %.1f), pause %.1f, notice %.2f" % [where.x, where.z, look.x, look.z, man._pause, man.notice])
	_stop()
	director.abandon()
	ines.health.heal(100.0)
	await physics_frames(5)
	return ticks / float(TICKS) if done else -1.0


## The way between two neighbouring covers, both ends included.
func _legs(from: int, to: int) -> Array[Vector2]:
	var out: Array[Vector2] = [ROUTE[mini(from, to)]]
	out.append_array(VIA[maxi(from, to)])
	out.append(ROUTE[maxi(from, to)])
	if to < from:
		out.reverse()
	return out


## Walks her along some points with the controls. Returns the ticks it took.
func _walk(game: Game, courts: Transform3D, points: Array[Vector2], most: int) -> int:
	var ines := game.player
	var ticks := 0
	var stuck := 0
	for goal in points:
		while ticks < most and not game.director.seen:
			var here := courts.affine_inverse() * ines.global_position
			var flat := goal - Vector2(here.x, here.z)
			if flat.length() < 0.3:
				break
			var way := courts.basis * Vector3(flat.x, 0, flat.y)
			ines.rig.yaw = atan2(-way.x, -way.z)
			Input.action_press("move_forward")
			var before := ines.global_position
			await physics_frames(6)
			ticks += 6
			stuck = stuck + 1 if ines.global_position.distance_to(before) < 0.02 else 0
			if stuck > 5:  # the step up to the bench
				stuck = 0
				Input.action_press("jump")
				await physics_frames(3)
				Input.action_release("jump")
	Input.action_release("move_forward")
	await physics_frames(6)
	if points[0] != Vector2(0.4, 17.0):  # climbing makes her stand
		ines.crouching = true
	return ticks


## Whether nobody on watch would see her on this way if she set off now, going by where the men will be by then.
func _is_safe(director: MissionDirector, courts: Transform3D, points: Array[Vector2]) -> bool:
	var space := _world.get_world_3d().direct_space_state
	var time := 0.0
	var leg := 0
	var along := 0.0
	while leg < points.size() - 1 or time < 1.5:
		var spot := points[-1]
		if leg < points.size() - 1:
			var long := points[leg].distance_to(points[leg + 1])
			spot = points[leg].lerp(points[leg + 1], clampf(along / long, 0.0, 1.0))
			along += PACE * 0.3
			if along >= long:
				along = 0.0
				leg += 1
		var raised := 0.6 if spot.y > 32.9 and absf(spot.x) < 5.2 else 0.0
		var head := courts * Vector3(spot.x, StoryTwo.LAW + raised + 1.0, spot.y)
		for man: Sentry in director.guards:
			if man.watch != Sentry.Watch.ROUNDS:
				return false
			for early: float in [0.0, 1.4]:  # his pauses are not known
				var then := _foresee(man, time - early if time > early else time)
				var eyes := then.origin + Vector3.UP * 1.65
				var to := head - eyes
				if to.length() < 2.2:
					return false
				if to.length() < Sentry.SIGHT_RANGE and Vector3(then.basis.z.x, 0, then.basis.z.z).angle_to(-Vector3(to.x, 0, to.z)) < Sentry.HALF_CONE + (0.7 if then.basis.x.is_zero_approx() else 0.25):
					if space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, head, 1)).is_empty():
						return false
		time += 0.3
	return true


## Where a man on his rounds will be after some seconds, if he pauses for the usual time.
func _foresee(man: Sentry, seconds: float) -> Transform3D:
	var at := man.global_position
	var facing := -man.global_basis.z
	var stop := man._stop
	var standing := false
	var left := seconds - maxf(man._pause, 0.0)
	while left > 0.0:
		var way := man.rounds[stop] - at
		way.y = 0.0
		var takes := way.length() / Sentry.STROLL
		if way.length() > 0.1:
			facing = way.normalized()
		if takes > left:
			at += facing * Sentry.STROLL * left
			break
		at = Vector3(man.rounds[stop].x, at.y, man.rounds[stop].z)
		left -= takes + 2.4
		standing = left < 0.0
		stop = (stop + 1) % man.rounds.size()
	var out := Transform3D(Basis.looking_at(facing, Vector3.UP), at)
	if standing or seconds < man._pause:
		out.basis.x = Vector3.ZERO  # a sign for the caller: he stands and looks round
	return out


func test_the_register_can_be_reached_unseen() -> void:
	var game := await _start()
	var good := 0
	var times: Array[float] = []
	for i in 4:
		var took := await _sneak(game, 10 + i, true)
		if took > 0.0:
			good += 1
			times.append(took)
	print("careful: %d of 4 unseen, %s s" % [good, times])
	check(good >= 3, "a careful stand-in got through %d times of 4" % good)
	var walked := 0
	for i in 2:
		if await _sneak(game, 20 + i, false) > 0.0:
			walked += 1
	check(walked == 0, "nobody minds her walking up to the bench")
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)
