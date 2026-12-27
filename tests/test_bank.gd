extends SkelmarCase
## Harrier & Lowe by day: an account out of reach of fines, one loan at a time, a box, and no way to make money by going round between them.


func _rules(money := 1000) -> BankBook:
	var profile := Profile.new()
	profile.money = money
	return BankBook.of(profile)


func _wealth(bank: BankBook) -> int:
	return bank.profile.money + bank.balance() - bank.owed()


func test_interest_counts_waking_hours_and_has_a_cap() -> void:
	var bank := _rules(50000)
	check(bank.pay_in(4000) and bank.profile.money == 46000 and bank.balance() == 4000, "paying in")
	for i in 240:
		bank.wake(0.1)
	check(bank.balance() == 4040, "a day brings %d" % (bank.balance() - 4000))
	bank.pay_in(40000)
	var before := bank.balance()
	for i in 240:
		bank.wake(0.1)
	check(absi(bank.balance() - before - 100) <= 1, "a fortune brings %d a day" % (bank.balance() - before))
	check(not bank.pay_in(99999) and not bank.draw(99999) and not bank.draw(-5) and not bank.pay_in(-5), "sums that are not there")
	check(bank.draw(1000), "she cannot draw")


## Only the purse pays for arrests, fines and the hospital.
func test_a_loan_runs_five_weeks() -> void:
	var bank := _rules(0)
	check(not bank.borrow(777) and bank.borrow(5000) and not bank.borrow(1000), "one loan of a known size")
	check(bank.profile.money == 5000 and bank.owed() == 5500, "%d for %d" % [bank.profile.money, bank.owed()])
	bank.pay_in(3000)
	bank.wake(24.0)
	check(bank.balance() == 3000, "interest on borrowed money")
	for week in 5:
		check(bank.collect().is_empty(), "collected before it is due")
		bank.profile.day += 7
		if week == 4:
			bank.profile.earn(500)
		var said := bank.collect()
		check(said.size() == 1 and said[0][0] == (&"clear" if week == 4 else &"paid"), "week %d: %s" % [week, said])
	check(bank.owed() == 0 and bank.loan().is_empty() and bank.profile.money + bank.balance() == 0, "left: %d and %d" % [bank.profile.money, bank.balance()])


func test_what_happens_to_those_who_do_not_pay() -> void:
	var bank := _rules(0)
	bank.borrow(1000)
	bank.profile.spend(1000)
	bank.profile.day += 7
	check(bank.collect()[0][0] == &"short" and bank.late() == 220 + BankBook.LATE and not bank.is_frozen(), "first week: %s" % [bank.loan()])
	bank.profile.day += 7
	check(bank.collect()[0][0] == &"frozen" and bank.is_frozen(), "second week: %s" % [bank.loan()])
	bank.book.put(&"token")
	check(not bank.stow(&"token", true), "the box opens")
	bank.profile.earn(500)
	check(bank.collect() == [[&"taken", 300]] and bank.profile.money == BankBook.LEAVES, "she has %d left" % bank.profile.money)
	check(bank.collect().is_empty(), "it takes twice")
	bank.profile.earn(5000)
	bank.collect()
	check(bank.late() == 0 and not bank.is_frozen(), "it never ends: %s" % [bank.loan()])
	# A year of not paying has an end as well.
	var worst := _rules(0)
	worst.borrow(10000)
	worst.profile.spend(10000)
	worst.profile.day += 365
	worst.collect()
	check(worst.owed() == 11000 + BankBook.MOST_LATE * BankBook.LATE, "owed after a year: %d" % worst.owed())
	# Paid beforehand counts for the weeks to come.
	var early := _rules(3000)
	early.borrow(1000)
	early.repay(440)
	early.profile.spend(early.profile.money)
	early.profile.day += 14
	check(early.collect().is_empty() and early.owed() == 660 and early.missed() == 0, "two weeks beforehand: %s" % [early.loan()])


## Many lives of borrowing, paying in, drawing, sleeping and paying back at random: what she has less what she owes grows by
## the interest of waking hours and by nothing else.
func test_there_is_no_going_round() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var most := 0.0
	for life in 60:
		var bank := _rules(rng.randi_range(0, 3000))
		var start := _wealth(bank)
		var awake := 0.0
		for i in 400:
			var before := _wealth(bank)
			match rng.randi_range(0, 6):
				0: bank.pay_in(rng.randi_range(1, maxi(bank.profile.money, 1)))
				1: bank.draw(rng.randi_range(1, maxi(bank.balance(), 1)))
				2: life % 2 == 1 and bank.borrow(BankBook.LOANS[rng.randi_range(0, 3)])  # every other one never owes anything
				3: bank.repay(rng.randi_range(1, maxi(bank.owed(), 1)))
				4:  # sleeps
					bank.profile.day += rng.randi_range(0, 2)
					bank.collect()
				5: bank.rent_box()
				6:
					var hours := rng.randf_range(0.0, 3.0)
					var grown := bank.grown()
					bank.wake(hours)
					awake += hours
					check(bank.grown() == grown or bank.owed() == 0, "interest while she owes")
					before += bank.grown() - grown
			check(_wealth(bank) <= before, "money out of nothing: %d, then %d" % [before, _wealth(bank)])
		check(_wealth(bank) - start <= ceili(awake / 24.0 * 100.0), "%d in %.0f hours" % [_wealth(bank) - start, awake])
		most = maxf(most, (_wealth(bank) - start) / maxf(awake / 24.0, 0.01))
	print("the best life at the bank: %.1f marks a waking day" % most)


func test_a_day_at_the_bank() -> void:
	await _open(11.0)
	_at(11.0, 1)
	var game := _world.game
	var town := game.town
	var part := town.part(Bank) as Bank
	var bank := part.rules()
	game.profile.money = 3000
	town.book.add(&"bank_plan", -town.book.count(&"bank_plan"))
	var door := await _enter(&"bank")
	check(_world.keepers.is_open(&"bank") and _world.keepers.keepers[&"bank"].model != null, "nobody at the counter at eleven")
	check(not town.doors.is_locked(&"bank"), "locked at eleven")
	for one in _fixtures(&"bank"):
		var stands := _is_free(one.at + (Vector3.UP * 0.36 if (door.affine_inverse() * one.at).z > 14.0 and absf((door.affine_inverse() * one.at).x) < 2.6 else Vector3.ZERO))
		check(stands == "", "%s stands at %s" % [stands, (door.affine_inverse() * one.at).snappedf(0.1)])
	await _use(&"bank", "Speak to Miss Lowe")
	check(town.host.visible and town.host.who == &"lowe" and town._rows().size() >= 3, "she has nothing to say")
	await town.host.leave()
	# Hours awake count, a night does not.
	bank.pay_in(2400)
	var from := town.book.now()
	part._last = from
	for i in 48:
		part.pass_hours(from + 0.25 * (i + 1))
	check(bank.balance() == 2412, "twelve hours bring %d" % (bank.balance() - 2400))
	part.pass_hours(from + 12.0 + 9.0)
	check(bank.balance() == 2412, "she earns in her sleep")
	# Arrests and the hospital look into the purse only.
	game.profile.money = 100
	game._recover({&"skelmar_hospital": ""})
	await physics_frames(5)
	check(bank.balance() == 2412, "the hospital has been at the account")
	game.profile.money = 3000
	# The screens.
	for page: StringName in [&"account", &"loan"]:
		part.screen.show_page(page)
		check(part.screen.visible and part.screen.column.get_child_count() > 3, "%s is empty" % page)
	part.screen._ask(1000)
	await part.screen.leave()
	check(bank.owed() == 0, "a loan for asking")
	part._rent_box()
	town.book.put(&"token")
	part.screen.show_page(&"box")
	part.screen._stow(&"token", true, 0)
	check(bank.box().get(&"token", 0) == 1 and town.book.has(&"token") == 0, "the box stays empty")
	await part.screen.leave()
	town.book.seize()
	check(bank.box().get(&"token", 0) == 1, "the constables have been at the box")
	# All of it lasts, and an old save knows nothing of it.
	bank.borrow(2500)
	game.profile.position = game.player.global_position
	check(game.profile.save(_path()) == OK, "cannot save")
	var again := BankBook.of(Profile.restore(_path()))
	check(again.balance() == bank.balance() and again.owed() == bank.owed() and again.box() == bank.box(), "the bank forgets")
	var old := _rules()
	check(old.balance() == 0 and old.owed() == 0 and old.collect().is_empty() and not old.has_box(), "an old save has an account")
	# After hours.
	_at(20.0, 1)
	game.player.place(door * Transform3D(Basis.IDENTITY, Vector3(0, 0.3, -30)))
	await physics_frames(90)
	check(town.doors.is_locked(&"bank"), "open at eight in the evening")
	await _close()
