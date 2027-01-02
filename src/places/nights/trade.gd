class_name Trade
extends RefCounted
## The rules of owning one business, without its room, so that a stand-in can play them. TownBook keeps the page:
## {bought, till, open: hours of trade since she last emptied the till, stock: days of it, staff, today: [day, hours],
## next: hours until something is to be decided, ask: which, waits: hours it has waited, asked: how many, on: what lasts}.
## Trade goes on only while the shop is open and Ines up and about. Businesses stretches the opening hours to the sixteen that make a day here;
## the till holds three such days without a visit.

const DAY := 16.0  # hours that make a day of trade
const MOST := 3.0  # days until the till is full, and everybody waits for her
const TURNOVER := 0.058  # of the price, on an ordinary day
const GOODS := 0.018  # what an ordinary day uses up
const CLEAN := 0.030  # what an ordinary day should leave, by which decisions are priced
const NORMAL := 2.5  # days of stock
const FULL := 4.0
const SHORT := 0.75
const ALONE := 0.6  # trade without anybody to help
const FEW := 0.75  # with short stock
const NOTHING := 0.4  # with none
const PLENTY := 1.03  # with well-filled shelves
const UNDECIDED := 0.9  # after a day in which nobody could be asked
const EVERY := 2.5  # days from one decision to the next
const HAND := 1.06  # after she has worked there herself

var place: StringName
var what: Dictionary
var book: TownBook
var profile: Profile


static func of(profile_: Profile, which: StringName) -> Trade:
	var made := Trade.new()
	made.place = which
	made.what = Trades.ALL[which]
	made.profile = profile_
	made.book = TownBook.of(profile_)
	return made


static func hers(profile_: Profile) -> Array[StringName]:
	var out: Array[StringName] = []
	for which: StringName in Trades.ALL:
		if TownBook.of(profile_).business(which).has("bought"):
			out.append(which)
	return out


func page() -> Dictionary:
	return book.business(place)


func is_hers() -> bool:
	return page().has("bought")


func is_offered() -> bool:
	return not is_hers() and book.rank(what.who) >= TownBook.CLOSE


func buy() -> bool:
	if not is_offered() or not profile.spend(what.price):
		return false
	page().merge({"bought": profile.day, "visit": profile.day, "till": 0.0, "open": 0.0, "stock": NORMAL, "staff": &"", "next": EVERY * DAY * 0.5, "ask": -1}, true)
	return true


# ---- the till --------------------------------------------------------------------------------------------------------

func till() -> int:
	return floori(page().get("till", 0.0))


func is_full() -> bool:
	return page().get("open", 0.0) >= MOST * DAY - 0.01


func days_away() -> int:
	return maxi(profile.day - int(page().get("visit", profile.day)), 0)


## Empties the till into her pocket. That is what counts as a visit.
func collect() -> int:
	var sum := till()
	profile.earn(sum)
	page().till = page().get("till", 0.0) - sum
	page().open = 0.0
	page().visit = profile.day
	return sum


# ---- stock -----------------------------------------------------------------------------------------------------------

func stock() -> float:
	return page().get("stock", 0.0)


func level() -> StringName:
	return &"none" if stock() <= 0.0 else &"short" if stock() < SHORT else &"full" if stock() > NORMAL + 0.05 else &"normal"


func cost_to(days: float) -> int:
	return ceili(maxf(days - stock(), 0.0) * GOODS * what.price)


func order(days: float) -> bool:
	if cost_to(days) <= 0 or not profile.spend(cost_to(days)):
		return false
	page().stock = days
	return true


# ---- who works there -------------------------------------------------------------------------------------------------

func staff() -> StringName:
	var who := StringName(page().get("staff", &""))
	return who if what.staff.has(who) else &""


func wage(who: StringName) -> int:
	return roundi(what.staff[who].wage * what.price)


## The first day is paid in advance. Whoever was there before goes without a word.
func hire(who: StringName) -> bool:
	if who == staff() or not profile.spend(wage(who)):
		return false
	page().staff = who
	return true


## How much trade somebody brings now: 1 is an ordinary day.
func _draw_of(who: StringName, wet: bool) -> float:
	if who == &"":
		return ALONE
	var one: Dictionary = what.staff[who]
	match one.quirk:
		&"watched": return one.draw if page().get("open", 0.0) < 1.5 * DAY else 0.92
		&"off": return 0.7 if profile.day % 7 == one.day else one.draw
		&"rain": return 1.18 if wet else 0.98
		&"filled": return one.draw if stock() >= SHORT else 0.9
	return one.draw


func _by_stock(who: StringName) -> float:
	var out: float = {&"none": NOTHING, &"short": FEW, &"normal": 1.0, &"full": PLENTY}[level()]
	if out < 1.0 and who != &"" and what.staff[who].quirk == &"copes":
		out = (1.0 + out) * 0.5
	return out


# ---- something to decide ---------------------------------------------------------------------------------------------

## What waits for an answer, or an empty dictionary.
func question() -> Dictionary:
	var which: int = page().get("ask", -1)
	return what.asks[which % what.asks.size()] if which >= 0 else {}


func price_of(answer: Dictionary) -> int:
	return roundi(answer.get("cost", 0.0) * CLEAN * what.price)


func lasts(answer: Dictionary) -> float:
	return answer.get("days", 0) * (1.5 if staff() != &"" and what.staff[staff()].quirk == &"lasts" else 1.0)


## What an answer will do, all of it.
func told(answer: Dictionary) -> String:
	var out: Array[String] = []
	var cost := price_of(answer)
	if cost != 0:
		out.append("%s %s" % ["Costs" if cost > 0 else "Brings", UiStyle.grouped(absi(cost))])
	if answer.has("stock"):
		out.append("%s more days of stock" % _number(answer.stock) if answer.stock != 1.0 else "a day more of stock")
	var changes: Array[String] = []
	for kind: Array in [["draw", "trade"], ["uses", "stock used"]]:
		if answer.has(kind[0]):
			changes.append("%s %+d%%" % [kind[1], roundi((answer[kind[0]] - 1.0) * 100.0)])
	if not changes.is_empty():
		out.append("%s for %s days" % [", ".join(changes), _number(lasts(answer))])
	if answer.has("warm"):
		out.append("%s %s" % [Townsfolk.ALL[what.who].name.get_slice(" ", 0), "will like it" if answer.warm > 0 else "will not like it"])
	if answer.has("sway"):
		out.append("the street %s" % ("approves" if answer.sway > 0 else "minds"))
	var line := ", ".join(out) if not out.is_empty() else "everything stays as it is"
	return line.left(1).to_upper() + line.substr(1)


static func _number(days: float) -> String:
	return str(int(days)) if is_equal_approx(days, roundf(days)) else "%.1f" % days


## Settles what waits. Friendship and the street are for whoever asks. Returns the answer, or nothing if she cannot pay.
func answer(number: int) -> Dictionary:
	var given: Dictionary = question().answers[number]
	var cost := price_of(given)
	if cost > 0 and not profile.spend(cost):
		return {}
	profile.earn(-cost)
	page().stock = minf(stock() + given.get("stock", 0.0), FULL + 1.0)
	if given.has("days"):
		_put_on({"draw": given.get("draw", 1.0), "uses": given.get("uses", 1.0), "left": lasts(given) * DAY, "words": question().title})
	page().ask = -1
	page().waits = 0.0
	page().next = EVERY * DAY
	return given


## What lasts for a while: {draw, uses, left: hours of trade, words}.
func going_on() -> Array:
	return page().get("on", [])


func _put_on(one: Dictionary) -> void:
	var on: Array = going_on().filter(func(other: Dictionary) -> bool: return other.words != one.words)
	on.append(one)
	page().on = on


## She has worked there herself, and people talk about it for a day.
func lend_a_hand() -> void:
	_put_on({"draw": HAND, "uses": 1.0, "left": DAY, "words": "You lent a hand"})


# ---- as time goes by -------------------------------------------------------------------------------------------------

## Share of an ordinary day's trade that comes in now.
func pace(wet := false) -> float:
	var out := _draw_of(staff(), wet) * _by_stock(staff())
	for one: Dictionary in going_on():
		out *= one.draw
	return out * (UNDECIDED if page().get("waits", 0.0) > DAY else 1.0)


func _thirst() -> float:
	var out: float = what.staff[staff()].get("uses", 1.0) if staff() != &"" else 1.0
	for one: Dictionary in going_on():
		out *= one.uses
	return out


## What a day like this one leaves, stock and wages paid.
func clean(wet := false) -> int:
	var goods := 0.0 if stock() <= 0.0 else GOODS * _thirst()
	return roundi(what.price * (pace(wet) * (TURNOVER - goods) - (what.staff[staff()].wage if staff() != &"" else 0.0)))


## So many hours of trade go by.
func work(hours: float, wet := false) -> void:
	if not is_hers():
		return
	var today: Array = page().get("today", [-1, 0.0])
	if today[0] != profile.day:
		today = [profile.day, 0.0]
	var left := minf(minf(hours, DAY - today[1]), MOST * DAY - page().get("open", 0.0))
	while left > 0.0001:
		var step := minf(left, 0.5)
		left -= step
		today[1] += step
		_go_on(step, wet)
	page().today = today


func _go_on(hours: float, wet: bool) -> void:
	var kept := page()
	var days := hours / DAY
	var now := pace(wet)
	var pay: float = what.staff[staff()].wage if staff() != &"" else 0.0
	kept.till = maxf(kept.till + (now * TURNOVER - pay) * what.price * days, 0.0)
	kept.stock = maxf(stock() - now * _thirst() * days - maxf(stock() - NORMAL, 0.0) * what.spoils * days, 0.0)
	kept.open = kept.open + hours
	for one: Dictionary in going_on():
		one.left -= hours
	kept.on = going_on().filter(func(one: Dictionary) -> bool: return one.left > 0.0)
	if kept.get("ask", -1) >= 0:
		kept.waits = kept.get("waits", 0.0) + hours
		return
	kept.next = kept.get("next", EVERY * DAY) - hours
	if kept.next <= 0.0:
		kept.ask = kept.get("asked", 0)
		kept.asked = kept.ask + 1
