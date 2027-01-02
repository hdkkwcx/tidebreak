extends TestCase
## Twenty days of a stand-in who works, races, breaks in, trades and owns a shop, by the real rules of each. What she earns is
## printed by source. Nothing that can be done again and again may bring more than twice as much a minute as the races do.

const DAYS := 20
const DRIVE := 1.25  # minutes from one place to the next, in traffic
const TWICE := 2.0
const AWAKE := 32.0  # minutes a day, sixteen hours
const METRES := {&"quay_dash": 1798, &"exchange_blocks": 1888, &"high_road": 1190, &"ashworks_ring": 1632, &"long_way": 4883, &"skerries": 2607, &"old_runway": 3447, &"seven_bridges": 2270,
	&"low_water": 3712, &"night_timetable": 3735, &"graveyard_shift": 1934, &"both_shores": 5629, &"cold_side": 3519}

var _marks := {}
var _minutes := {}


func _note(source: String, marks: float, minutes: float) -> void:
	_marks[source] = _marks.get(source, 0.0) + marks
	_minutes[source] = _minutes.get(source, 0.0) + minutes


func _rate(source: String) -> float:
	return _marks[source] / _minutes[source]


func test_twenty_days() -> void:
	_marks.clear()
	_minutes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20
	_race()
	for place: StringName in [&"noodles", &"bar"]:
		_serve(place, rng)
	_drive_for_pay()
	_break_in(rng)
	_play_cards(rng)
	_play_darts()
	_trade()
	_own()
	var races := _rate("races")
	var sum := 0.0
	for source: String in _marks:
		sum += _marks[source]
		print("     %-22s %7d marks in %4d minutes, %4d a minute" % [source, _marks[source], _minutes[source], _rate(source)])
	print("     together %d marks in %d days" % [sum, DAYS])
	for source: String in _marks:
		check(_minutes[source] > 0.0 and _rate(source) <= races * TWICE, "%s: %.0f a minute, the races bring %.0f" % [source, _rate(source), races])
	for source in ["noodle bar", "Pilot's Rest", "cab", "parcels", "fire engine"]:  # honest work is worth doing
		check(_rate(source) > races * 0.25, "%s: only %.0f a minute, the races bring %.0f" % [source, _rate(source), races])


## Two races a day by turns, won three times in four. A first win pays whole, any after it half.
func _race() -> void:
	var ids: Array = Races.RACES.keys() + SkelmarRaces.RACES.keys()
	var won := {}
	for i in DAYS * 2:
		var id: StringName = ids[i % ids.size()]
		var race := Races.course(id)
		check(METRES.has(id), "%s has no length here" % id)
		var place := 1 if i % 4 != 3 else 2
		var prize: float = race.prizes[place - 1] * (Races.HALVED if won.has(id) else 1.0)
		if place == 1:
			won[id] = true
		_note("races", prize - race.fee, METRES.get(id, 3000) * race.laps / 24.0 / 60.0 + DRIVE)


## Serves whoever has waited longest, and needs a moment for each thing she does.
func _serve(place: StringName, rng: RandomNumberGenerator) -> void:
	for day in DAYS:
		var shift := ShiftRound.start(place, 6, day)
		shift.rng.seed = rng.randi()
		var busy := 0.0
		while not shift.is_over():
			shift.step(0.1)
			busy -= 0.1
			if busy > 0.0:
				continue
			busy = 2.5 if _next_thing(shift) else 0.0
		_note({&"noodles": "noodle bar", &"bar": "Pilot's Rest"}[place], shift.earned, ShiftRound.LENGTH / 60.0 + DRIVE)


func _next_thing(shift: ShiftRound) -> bool:
	var order: Array = range(shift.guests.size()).filter(func(i: int) -> bool: return shift.guests[i].state != ShiftRound.State.IDLE)
	order.sort_custom(func(a: int, b: int) -> bool: return shift.guests[a].patience < shift.guests[b].patience)
	for i: int in order:
		if shift.guests[i].state == ShiftRound.State.CALLING:
			shift.take_order(i)
			return true
	for i: int in order:
		var held := shift.tray.duplicate()
		var all := true
		for item: StringName in shift.guests[i].wants:
			if held.has(item):
				held.erase(item)
			else:
				all = false
		if all:
			shift.serve(i)
			return true
	for i: int in order:
		var held := shift.tray.duplicate()
		for item: StringName in shift.guests[i].wants:
			if held.has(item):
				held.erase(item)
			elif shift.pick(item):
				return true
	if shift.tray.size() == ShiftRound.TRAY:
		shift.empty_tray()
		return true
	return false


## One shift of each a day. Fares and parcels are paid by the clock, so what counts is how much slower than planned she is.
func _drive_for_pay() -> void:
	const SLOWER := 1.15
	for day in DAYS:
		var rate: float = ShiftRound.grade(day)[2]
		var planned := 8.0
		_note("cab", planned * CabShift.A_MINUTE * (CabShift.METER + CabShift.TIP * 0.8) * rate * CabShift.FRIENDS + CabShift.CLEAN, planned * SLOWER + CabShift.FARES * 0.35 + DRIVE)
		_note("parcels", planned * ParcelRound.RATE * 0.86 * 0.95 * rate, planned * SLOWER + DRIVE)
		for call in FireShift.CALLS:
			var kind: StringName = FireShift.KINDS[(day + call) % FireShift.KINDS.size()]
			_note("fire engine", (FireShift.BASE[kind] + 600.0 * FireShift.A_METRE) * rate, 600.0 / FireShift.DRIVES / 60.0 + 0.9)
		_note("fire engine", FireShift.HOME_PAY * rate, 1.4 + DRIVE)


## Every till as often as it fills up again, and Vesper's cases and safe. Penrose takes five things a day.
func _break_in(rng: RandomNumberGenerator) -> void:
	var goods: Array[StringName] = []
	var share: float = Desks.SHARES[TownBook.FRIEND]
	var next := {}
	for day in DAYS:
		for place: StringName in Burglary.TILLS:
			if day < next.get(place, 0):
				continue
			next[place] = day + ceili(Burglary.REFILL / 24.0)
			var caught := rng.randf() < 0.1  # then she pays at the desk, and gets nothing
			var lock: float = 0.35 + 0.2 * Burglary.LOCKS[place]
			_note("burglary", -Record.FINES[&"burglary"] if caught else Burglary.TILLS[place][4] + 5, DRIVE + lock + 0.5)
		if day >= next.get(&"cases", 0):
			next[&"cases"] = day + ceili(Burglary.REFILL / 24.0)
			for case: Array in Burglary.CASE_LOOT:
				goods.append_array(case)
			_note("burglary", 0.0, DRIVE + 3.5)
		if day >= next.get(&"safe", 0):
			next[&"safe"] = day + ceili(Burglary.SAFE_REFILL / 24.0)
			goods.append(&"hot_stones")
			_note("burglary", Burglary.SAFE_CASH, 1.0)
		if not goods.is_empty():
			var sum := 0
			for i in mini(goods.size(), Desks.MOST_A_DAY):
				sum += roundi(Goods.ALL[goods.pop_back()].worth * share)
			_note("burglary", sum, DRIVE + 0.4)


## Somebody who watches the others, twenty hands a night at the highest stake that the house allows.
func _play_cards(rng: RandomNumberGenerator) -> void:
	var table := SlackTide.new()
	table.rng.seed = rng.randi()
	var stake: int = SlackTide.STAKES[-1]
	for day in DAYS:
		var won := 0
		var hands := 0
		while hands < 20 and won < SlackTide.MOST:
			table.deal(stake)
			table.change(table.best_change(0))
			var limit := 3.0
			for i in 3:
				limit += (1.0 if table.tells[i] else 0.0) - (1.0 if table.raised[i + 1] else 0.0)
			table.bet(&"leave" if table.gap(0) < 0 or table.gap(0) > limit + 1.5 else &"raise" if table.gap(0) <= maxf(1.0, limit - 1.0) else &"stay")
			won += table.won - table.paid[0]
			hands += 1
		_note("Slack Tide", won, hands * 0.4 + DRIVE)


## Two wins a day against each of the three, one game in three lost.
func _play_darts() -> void:
	for day in DAYS:
		for rival: StringName in Darts.RIVALS:
			_note("darts", Darts.RIVALS[rival].stake * (Darts.MOST_WINS - 1), Darts.MOST_WINS * 1.5 * 1.5)


## Three legs a day with a van, the boot filled with whatever the boards say brings most.
func _trade() -> void:
	var profile := Profile.new()
	profile.money = 100000
	var freight := Freight.of(profile)
	for day in DAYS:
		profile.day = day
		for leg in 3:
			var side: StringName = Market.SIDES[leg % 2]
			var other := Market.across(side)
			var before := profile.money
			var load_id := 0
			for crate in Market.boot(&"van"):
				var best := &""
				var most := 2
				for good in Market.sold_at(side):
					if Market.GOODS[good].has("unstamped") and Market.checks(day) != Vector2.ZERO:
						continue
					var gain := Market.pays(good, other, day, day, freight.sold_today(good, other) + (freight.count(load_id, good) if load_id else 0)) - Market.price(good, side, day)
					if gain > most:
						most = gain
						best = good
				if best == &"":
					break
				load_id = freight.buy(load_id, &"van", best, side, 1)
			for good in (freight.goods(load_id) if load_id else [] as Array[StringName]):
				freight.sell(load_id, good, other, freight.count(load_id, good))
			_note("trade", profile.money - before - BridgeGates.TOLL, 5050.0 / 15.0 / 60.0 + 0.6)


## All four shops, kept plainly. They earn while she is up and does other things, so their minutes are the whole day.
## What they cost is not in the sum: it takes a month to come back.
func _own() -> void:
	var profile := Profile.new()
	profile.money = 1000000
	var shops: Array[Trade] = []
	var price := 0
	for place: StringName in Trades.ALL:
		TownBook.of(profile).grow(Trades.ALL[place].who, 40)
		var shop := Trade.of(profile, place)
		check(shop.buy(), "%s cannot be bought" % place)
		shop.hire(shop.what.staff.keys()[0])
		price += shop.what.price
		shops.append(shop)
	var before := profile.money
	for day in DAYS:
		for shop in shops:
			for hour in 16:
				shop.work(1.0, day % 3 == 0)
			if day % 2 == 1:
				shop.collect()
				shop.order(Trade.NORMAL)
		profile.day += 1
	var earned := profile.money - before
	_note("four businesses", earned, DAYS * AWAKE)
	check(earned < price, "all four shops are paid for in %d days" % DAYS)


## Things that can be done once, against the best paid job of the story on either island.
func test_what_can_be_done_once() -> void:
	var best := 0
	for id: StringName in Story.jobs:
		best = maxi(best, Story.jobs[id].reward)
	check(BankJob.STACKS * BankJob.EACH <= best, "the bank gives %d marks, the story at most %d" % [BankJob.STACKS * BankJob.EACH, best])
	for id: StringName in Quests.ALL:
		check(Quests.ALL[id].marks <= best / 10, "%s pays %d marks" % [id, Quests.ALL[id].marks])
