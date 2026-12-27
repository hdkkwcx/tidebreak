extends SkelmarCase
## Harrier & Lowe by night, over its four visits: what each of them asks for, a stand-in that creeps in with the controls and gets away
## unseen with all of it, one that is careless and is not, and what comes afterwards.

const PACE := 6  # ticks between two decisions

var _job: BankJob


func _start() -> void:
	await _open(16.1)
	_job = _world.game.town.part(BankJob)
	_at(16.1, 1)


func _here() -> Vector3:
	return _job._door.affine_inverse() * _world.game.player.global_position


func _until(done: Callable, most := 6000) -> bool:
	for i in most:
		if done.call():
			return true
		await physics_frames(1)
	return false


## Walks her along some points, measured from the front of the plot, with the controls. True if she gets there.
func _walk(points: Array, low := true) -> bool:
	var ines := _world.game.player
	ines.crouching = low
	for goal: Vector2 in points:
		var there := false
		for i in 260:
			var here := _here()
			var flat := goal - Vector2(here.x, here.z)
			if flat.length() < 0.3:
				there = true
				break
			var way := _job._door.basis * Vector3(flat.x, 0, flat.y)
			ines.rig.yaw = atan2(-way.x, -way.z)
			Input.action_press("move_forward")
			await physics_frames(PACE)
		if not there:
			Input.action_release("move_forward")
			print("    stuck at %s on the way to %s" % [_here().snappedf(0.1), goal])
			return false
	Input.action_release("move_forward")
	await physics_frames(PACE)
	return true


## Uses what lies before her, without being put there first.
func _press(words: String) -> bool:
	await physics_frames(3)
	if _job.visit and _job.visit.seen:
		return false  # her hands are full
	var found := _world.game.town.fixtures.found()
	var said: Array = found.words.call() if found else []
	if said.size() < 2 or not (said[1] as String).begins_with(words):
		check(false, "'%s' wanted at %s, there is %s" % [words, _here().snappedf(0.1), said])
		return false
	_world.game.town.fixtures.use()
	return true


func _to_the_yard() -> void:
	await _away()  # whoever worked late goes home only once she is not about
	var at := _job.at(-6.25, 30.0, 0.4)
	_world.load_around(at)
	_world.game.prepare_ground.call(at)
	_world.game.player.place(Transform3D(_job._door.basis.rotated(Vector3.UP, 0.0), at))
	await physics_frames(40)


func _away() -> void:
	_world.load_around(_job.at(-6.25, 75.0))
	_world.game.player.place(Transform3D(Basis.IDENTITY, _job.at(-6.25, 75.0, 1.0)))
	await physics_frames(60)


## Turns the dial like somebody who listens.
func _turn_dial() -> bool:
	var work := _world.game.town.work
	if not await _until(func() -> bool: return work.visible and work.kind == &"dial", 60):
		return false
	for i in 9000:
		if not work.visible or work.dial.is_open():
			break
		var left := work.dial.ahead()
		work.advance(1.0 / 60.0, false, 0.0 if left == 0 else work.dial.way() * (1.0 if left > 6 else 0.35))
		if i % 3 == 0:
			await physics_frames(1)
	return await _until(func() -> bool: return _job.visit == null or _job.visit.opened or not _world.game.town.is_busy(), 900) and _job.visit != null and _job.visit.opened


func _man_in_the_hall() -> Vector3:
	var man: Sentry = _job.guards[0]
	return _job._door.affine_inverse() * man.global_position


## The night of the fourth visit. careful: she waits until the man in the hall has looked in behind the counter, and keeps low.
func _night(seed_value: int, careful: bool, waits := careful, at_tea := careful) -> bool:
	var game := _world.game
	var book := game.town.book
	book.add(&"bank_plan", BankJob.WAY - _job.plan())
	book.forget(&"bank_rest")
	book.forget(&"shut_bank")
	game.heat.clear()
	_job.rng.seed = seed_value
	_at(_job.tea() + 0.05 if at_tea else fposmod(_job.tea() + 3.0, 24.0), 2)
	await _to_the_yard()
	if not await _walk([Vector2(-6.25, 26.4)], false) or not await _press("Use the key"):
		return false
	await _until(func() -> bool: return _job._back.open > 0.95, 300)
	if not await _walk([Vector2(-6.25, 24.0), Vector2(-6.25, 19.2)], careful):
		return false
	check(_job.visit != null and _job.visit.fuse < 0.0, "the alarm runs although its wire is cut")
	check(_job.guards.size() == (1 if at_tea else 2), "%d men %s" % [_job.guards.size(), "at the hour of the tea" if at_tea else "outside it"])
	var began := Engine.get_physics_frames()
	if waits:  # he turns away from the counter
		await _until(func() -> bool: return _job.guards[0]._stop >= 5 or _job.guards[0]._stop == 0, 12000)
	if not await _walk([Vector2(-6.25, 16.9), Vector2(-4.9, 16.5), Vector2(-0.45, 16.9)], careful):
		return false
	if not _job.visit.seen:
		if not await _press("Listen"):
			return false
		if not await _turn_dial():
			print("    the dial: at %d, seen %s" % [_job.visit.dial.at if _job.visit and _job.visit.dial else -1, _job.visit and _job.visit.seen])
			return false
	if waits:  # shut again until he has been round once more, with her behind it or not
		await _until(func() -> bool: return _job.guards[0]._stop >= 5 or _job.guards[0]._stop <= 1, 12000)
	await _until(func() -> bool: return not _job.vault.is_moving(), 1200)
	if not await _walk([Vector2(-0.05, 17.5), Vector2(0.0, 19.6), Vector2(0.0, 21.0)], careful):
		return false
	for i in BankJob.STACKS:
		if not await _walk([Vector2(_job._stack_x(i), 21.7)], careful) or not await _press("Take the notes"):
			return false
		await _until(func() -> bool: return not game.town.is_busy(), 900)
	if not await _walk([Vector2(0.0, 21.0), Vector2(0.0, 19.4), Vector2(0.0, 17.4), Vector2(-0.8, 16.7), Vector2(-4.9, 16.5), Vector2(-6.25, 16.9), Vector2(-6.25, 19.4), Vector2(-6.25, 23.8), Vector2(-6.25, 27.0)], careful):
		return false
	print("    in and out in %d s, seen: %s" % [(Engine.get_physics_frames() - began) / 120, _job.visit.seen])
	return not _job.visit.seen


func test_four_visits() -> void:
	await _start()
	var game := _world.game
	var town := game.town
	var book := town.book
	game.profile.money = 1000
	BankBook.of(game.profile).pay_in(700)
	check(_job.rows(&"penrose").is_empty(), "Penrose tells a stranger")
	book.grow(&"penrose", 5)
	check(_job.rows(&"penrose").size() == 1, "Penrose knows nothing")
	# One: an afternoon on the sofa.
	await _enter(&"bank")
	_at(11.0, 1)
	await _use(&"bank", "Sit down and watch")
	await physics_frames(20)
	check(_job.plan() == 0, "the night men come at eleven in the morning")
	_at(15.5, 1)
	game.player.leave_seat() if game.player.has_method("leave_seat") else game.player.wake()
	await physics_frames(20)
	await _use(&"bank", "Sit down and watch")
	await _until(func() -> bool: return _job.plan() == BankJob.WATCHED, 2000)
	check(_job.plan() == BankJob.WATCHED and _job.tea() >= 0.0, "nothing learnt")
	# Two: not the same day, and with hands off while the porter looks.
	await physics_frames(60)
	check(_find(&"bank", "Too many eyes") != null, "the drawer on the same day")
	_at(11.0, 2)
	await _enter(&"bank")
	for caught: bool in [true, false]:
		await _use(&"bank", "Try the drawer")
		await _until(func() -> bool: return town.work.visible, 60)
		for i in 9000:
			if not town.work.visible or town.work.pins.is_open():
				break
			if caught:
				Input.action_press("interact")
			elif not _job._looks:
				town.work.advance(1.0 / 60.0, not town.work.pins.catches(), 0.0)
			if caught or i % 3 == 0 or _job._looks:
				await physics_frames(1)
		Input.action_release("interact")
		await _until(func() -> bool: return not town.is_busy(), 600)
		await physics_frames(10)
		check(_job.plan() == (BankJob.WATCHED if caught else BankJob.KEY), "%s: the plan stands at %d" % ["caught" if caught else "careful", _job.plan()])
		if caught:
			check(_here().z < 4.5 and book.feels(&"bank_rest"), "she may stay")
			book.forget(&"bank_rest")
			await _enter(&"bank")
	check(book.has(&"bank_key") == 1 and town.book.seize() == 0, "no key")
	# Three: the alarm and the bolts.
	_at(12.0, 4)
	await _to_the_yard()
	await _walk([Vector2(-6.25, 26.4)], false)
	var by_day := town.fixtures.found()
	check(by_day != null and by_day.words.call()[0] == &"", "the yard door opens at noon")
	_at(23.0, 4)
	_world.keepers._physics_process(1.0)
	await physics_frames(40)
	for cuts_right: bool in [false, true]:
		_at(23.0, 4 if not cuts_right else 6)
		await _to_the_yard()
		await _walk([Vector2(-6.25, 26.4)], false)
		await _press("Use the key")
		await _until(func() -> bool: return _job._back.open > 0.95, 300)
		await _walk([Vector2(-6.25, 24.0), Vector2(-6.1, 21.6)], false)
		check(_job.visit != null and _job.visit.fuse > 25.0, "the alarm does not run")
		await _press("Open the alarm box")
		await _until(func() -> bool: return town.work.visible, 60)
		await physics_frames(5)
		var right := town.work.box.right
		town.work._choice = right if cuts_right else (right + 1) % town.work.box.wires.size()
		town.work._armed = true
		var event := InputEventAction.new()
		event.action = &"interact"
		event.pressed = true
		town.work._unhandled_input(event)
		await _until(func() -> bool: return not town.is_busy(), 600)
		check(_job.visit.rang != cuts_right, "the bell: %s" % _job.visit.rang)
		if cuts_right:
			check(_find(&"bank", "Listen") == null, "the round door on the third visit")
			await _walk([Vector2(-6.25, 19.0)], false)
			await _press("Draw the bolts")
			await _until(func() -> bool: return not town.is_busy(), 900)
			check(_job.plan() == BankJob.WAY, "the bolts are shut")
			check(game.heat.level == 0, "somebody has seen her")
		await _away()
		check(_job.visit == null and _job.guards.is_empty(), "the visit goes on")
		if not cuts_right:
			check(book.count(&"bank_seen") == 1, "nobody noticed the bell")
			book.add(&"bank_seen", -1)
			game.heat.clear()
			book.forget(&"bank_rest")
	check(_job.rows(&"penrose").size() == 1 and (_job._hear() as String).begins_with("Everything is open"), "Penrose is behind")
	# Four, on the same night: not yet.
	await _to_the_yard()
	await _walk([Vector2(-6.25, 26.4)], false)
	var soon := town.fixtures.found()
	check(soon != null and soon.words.call()[0] == &"", "a fourth visit on the third night")
	# A careless one is seen, and the constables take back what she carries.
	var money := game.profile.money
	var walked := await _night(31, false)
	check(not walked and _job.visit != null and _job.visit.seen, "nobody minds her walking up to the round door")
	check(game.heat.level >= 4, "seen, it is level %d" % game.heat.level)
	book.add(&"bank_carried", 7000)
	game._on_arrested()
	await physics_frames(30)
	check(_job.visit == null and book.count(&"bank_carried") == 0 and _job.plan() == BankJob.KEY and book.count(&"bank_robbed") == 0, "after the arrest: %s" % [book._page(&"counts")])
	check(not town.jail.is_held() and game.map.interior_at(game.player.global_position) != &"police_station" and game.heat.level == 0, "a cell on Skelmar")
	check(game.profile.money == money - money / 10, "%d of %d after the arrest" % [game.profile.money, money])
	check(BankBook.of(game.profile).balance() == 700, "her account pays for it")
	await _close()


func test_a_careful_night() -> void:
	await _start()
	var game := _world.game
	var book := game.town.book
	book.put(&"bank_key")
	book.add(&"bank_plan", BankJob.WAY)
	book.add(&"bank_tea", 2)
	BankBook.of(game.profile).pay_in(100)
	var good := 0
	const NIGHTS := 4
	for i in NIGHTS:
		var unseen := await _night(40 + i, true)
		if unseen:
			good += 1
		elif _job.visit:
			for man in _job.guards:
				print("    man at %s, notice %.2f, stop %d" % [(_job._door.affine_inverse() * man.global_position).snappedf(0.1), man.notice, man._stop])
		if i < NIGHTS - 1:
			for one in 3:
				await physics_frames(1)
			book.add(&"bank_carried", -book.count(&"bank_carried"))
			_job.leave()
			book.add(&"bank_seen", -book.count(&"bank_seen"))
	print("the round door: %d of %d nights unseen" % [good, NIGHTS])
	check(good >= NIGHTS - 1, "a careful stand-in gets away %d times of %d" % [good, NIGHTS])
	# The last night counts.
	if _job.visit == null or _job.visit.seen:
		await _close()
		return
	var money := game.profile.money
	check(book.count(&"bank_carried") == 14000, "%d in the jacket" % book.count(&"bank_carried"))
	await physics_frames(60)
	check(game.profile.money == money, "paid while she is still there")
	await _away()
	check(game.profile.money == money + 14000 and _job.is_done(), "%d after the bank" % (game.profile.money - money))
	check(game.town.is_closed(&"bank") and book.hours_left(&"shut_bank") > 160.0, "the bank opens the next day")
	check(game.town._headline().contains("Harrier & Lowe") and book.count(&"bank_seen") == 0, "the paper: %s" % game.town._headline())
	check(BankBook.of(game.profile).balance() == 100 and (game.town.part(Bank) as Bank).book_says_no() == "", "her account suffers")
	check(Record.owed(book) == 0, "she owes %d for what nobody saw" % Record.owed(book))
	# A game saved behind the round door does not keep her there.
	var room := _job.at(0.0, 20.5, MerceryHouses.VAULT_FLOOR + 0.1)
	_world.load_around(room)
	game.player.place(Transform3D(_job._door.basis, room))
	await physics_frames(60)
	check(_job.vault.open == 0.0 and _here().z > 20.0, "the round door stands open")
	await _walk([Vector2(0.0, 19.4)], false)
	await _press("Push the round door open")
	check(await _until(func() -> bool: return _job.vault.open == 1.0, 1200), "it does not move")
	check(await _walk([Vector2(0.0, 17.2), Vector2(-3.0, 16.5)], false), "she cannot get out")
	# Shut for a week, with nobody in it, and never again.
	_at(11.0, game.profile.day + 1)
	await _enter(&"bank")
	await physics_frames(120)  # until the doors have shut behind her
	check(not _world.keepers.is_open(&"bank") and game.town.doors.is_locked(&"bank"), "the day after: keeper %s, locked %s" % [_world.keepers.is_open(&"bank"), game.town.doors.is_locked(&"bank")])
	check(game.town.is_deserted(_job.at(3.0, 14.0)) and not game.town.is_deserted(_job.at(3.0, -4.0)), "who is there")
	_at(23.6, game.profile.day + 9)
	await _to_the_yard()
	await _walk([Vector2(-6.25, 26.4)], false)
	check(_find(&"bank", "Take the notes") == null and _job.rows(&"penrose").is_empty() and not _job.is_dark(), "there is a second time")
	check(_job._stacks.all(func(pile: MeshInstance3D) -> bool: return not pile.visible), "the notes are back")
	_at(11.0, 14 + 1)
	await _enter(&"bank")
	check(_world.keepers.is_open(&"bank"), "it never opens again")
	await _close()



## What was learnt on the first visit matters, and so does patience: kneeling alone is not enough.
func test_a_hasty_night() -> void:
	await _start()
	var book := _world.game.town.book
	book.put(&"bank_key")
	book.add(&"bank_tea", 2)
	for mode: Array in [["she never waits for the man in the hall", false, true], ["she comes when both men are about", true, false]]:
		check(not await _night(70, true, mode[1], mode[2]), "%s, and gets away with it" % mode[0])
		book.add(&"bank_carried", -book.count(&"bank_carried"))
		_job.leave()
		_world.game.player.health.heal(100.0)
	await _close()
