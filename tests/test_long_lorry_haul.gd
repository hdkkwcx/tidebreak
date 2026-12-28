extends SkelmarCase
## A long haul in a trailer of her own: the same pay and the same way, kept when she quits. The goods lorry goes as before, see test_long_haul.

const TICKS := 120


func _pair_at(at: Transform3D) -> Tractor:
	var tractor := Car.create(&"tractor") as Tractor
	var trailer := Car.create(&"trailer") as Trailer
	tractor.transform = at.translated(Vector3.UP * 0.1)
	trailer.transform = tractor.transform.translated_local(Vector3(0, 0, 6.0))
	_world.game.add_child(tractor)
	_world.game.add_child(trailer)
	tractor.couple(trailer, true)
	return tractor


func _take(game: Game) -> Dictionary:
	game.jobs.refresh()
	var offer: Dictionary = game.jobs.offers.filter(func(one: Dictionary) -> bool: return one.id == &"haul")[0]
	(offer.start as Callable).call()
	await physics_frames(TICKS)
	return offer


func test_the_load_goes_in_her_trailer() -> void:
	await _open(11.0)
	_world.lorries.stopped = true
	var game := _world.game
	var front: Transform3D = game.places[&"container_depot"]
	_world.load_around(front.origin)
	game.player.place(front * Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 6)))
	await physics_frames(TICKS)
	var offer := await _take(game)
	var waiting := game.jobs._target
	check(waiting != null and waiting.spec.id == &"lorry", "no goods lorry waits any more")
	var tractor := _pair_at(front * Transform3D(Basis.IDENTITY, Vector3(15, 0, 22)))
	var trailer := tractor.trailer
	game.player.leave_car()
	game.player.enter_car(tractor)
	await physics_frames(20)
	check(game.director.mission.index == 1, "her trailer is not loaded, step %d" % game.director.mission.index)
	check(game.jobs._target == tractor and waiting in game.population.cars, "the goods lorry still counts")
	check(game.director.mission.reward == offer.pay, "it pays %d, not %d" % [game.director.mission.reward, offer.pay])

	# Kept: the job as it is written down is taken up again with a trailer.
	trailer.health *= 0.8
	await physics_frames(3)
	game.jobs.note()
	var job: Dictionary = str_to_var(var_to_str(game.profile.job))
	check(absf(float(job.steps[1].trailer) - 0.8) < 0.01 and job.target.type == &"tractor", "it is written down as %s" % job.steps[1])

	# Without the trailer nothing is delivered; with it, it is.
	var goal: Vector3 = game.director.mission.current().at
	var before := game.profile.money
	tractor.uncouple()
	await physics_frames(TICKS * 2)
	_world.load_around(goal)
	tractor.global_transform = Transform3D(Basis.IDENTITY, goal + Vector3.UP * 0.6)
	tractor.linear_velocity = Vector3.ZERO
	await physics_frames(TICKS)
	check(game.director.mission != null and game.profile.money == before, "a tractor alone is paid for")
	check(is_instance_valid(trailer), "the load is cleared away")
	trailer.global_transform = Transform3D(Basis.IDENTITY, goal + Vector3(0, 0.4, 5.6))
	tractor.global_transform = Transform3D(Basis.IDENTITY, goal + Vector3.UP * 0.3)
	tractor.couple(trailer, true)
	await physics_frames(TICKS)
	check(game.director.mission == null, "not delivered")
	var paid := game.profile.money - before
	check(paid > offer.pay * 0.7 and paid < offer.pay * 0.9, "a fifth broken, %d of %d paid" % [paid, offer.pay])
	check(is_instance_valid(tractor) and not tractor.is_queued_for_deletion() and tractor.trailer == trailer, "her own lorry is taken from her")

	game.player.leave_car()
	trailer.queue_free()
	tractor.queue_free()
	await physics_frames(5)
	_world.load_around((job.target.at as Transform3D).origin)
	check(game.jobs.resume(job), "it cannot be taken up again")
	await physics_frames(TICKS)
	var again := game.jobs._target as Tractor
	check(again != null and again.trailer != null and again.trailer == game.jobs._trailer, "it comes back without its trailer")
	if again and again.trailer:
		check(absf(again.trailer.health / again.trailer.spec.health - 0.8) < 0.03, "the trailer comes back mended: %.2f" % (again.trailer.health / again.trailer.spec.health))
		check(game.director.mission != null and game.director.mission.index == 1, "it begins again from the start")
	await _close()
