class_name Businesses
extends TownPart
## Shops of Port Maren that can be hers. Trades says which, Trade has the rules, and this counts the hours in which the shop
## is open and Ines awake, opens the ledger in the talk with whoever serves there, and lets her in by night with a key of her own.

const LEAP := 0.05  # hours in one look at the clock: more than that, and she has slept, waited or been locked up
const WET: Array[StringName] = [&"rain", &"storm"]

var screen := LedgerScreen.new()

var _clock := -1.0
var _wait := 0.0


func _ready() -> void:
	screen.business = self
	add_child(screen)
	screen.closed.connect(town._save)


func trade(place: StringName) -> Trade:
	return Trade.of(game.profile, place)


func is_hers(place: StringName) -> bool:
	return Trades.ALL.has(place) and trade(place).is_hers()


func is_wet() -> bool:
	return game.profile.weather in WET


# ---- in the talk -----------------------------------------------------------------------------------------------------

func rows(who: StringName) -> Array:
	var place := Trades.of_host(who)
	if place == &"" or town.book.rank(who) < TownBook.FRIEND:
		return []
	var one := trade(place)
	var name := Places.title(place)
	if one.is_hers():
		var detail := "Stock %s. %s" % [_level(one), "Something is to be decided." if not one.question().is_empty() else "All quiet."]
		return [Town._row("The ledger", detail, "%s in the till" % UiStyle.grouped(one.till()), _open.bind(place, true))]
	var price: String = UiStyle.grouped(one.what.price)
	if not one.is_offered():
		return [Town._row("Buy %s" % name, "%s marks, but not to anybody. To a close friend, perhaps." % price, "Not yet", Callable(), false)]
	return [Town._row("Ask about buying %s" % name, "For good, with everything in it. %s stays." % (Townsfolk.ALL[who].name as String).get_slice(" ", 0), price, _open.bind(place, false), game.profile.money >= one.what.price)]


static func _level(one: Trade) -> String:
	return {&"none": "gone", &"short": "short", &"normal": "normal", &"full": "full"}[one.level()]


func _open(place: StringName, ledger: bool) -> String:
	_turn_to.call_deferred(place, ledger)
	return ""


func _turn_to(place: StringName, ledger: bool) -> void:
	await town.talk_over()
	if game.player.health.dead or game.heat.level > 0:
		return
	if ledger:
		screen.show_ledger(place)
	else:
		screen.show_offer(place)


func buy(place: StringName) -> bool:
	if not trade(place).buy():
		return false
	AudioDirector.play_ui(&"ui_spend")
	town.warm(Trades.ALL[place].who, 4, &"sold")
	game.hud.announce.call_deferred("It is yours", Places.title(place), "The ledger is in the talk with %s" % Townsfolk.ALL[Trades.ALL[place].who].name)
	return true


func collect(place: StringName) -> int:
	var sum := trade(place).collect()
	if sum > 0:
		AudioDirector.play_ui(&"ui_money")
	return sum


func answer(place: StringName, number: int) -> Dictionary:
	var given := trade(place).answer(number)
	if given.is_empty():
		return given
	AudioDirector.play_ui(&"ui_spend" if given.get("cost", 0.0) != 0.0 else &"ui_confirm")
	if given.has("warm"):
		town.warm(Trades.ALL[place].who, given.warm)
	if given.has("sway"):
		town.sway_here(given.sway)
	return given


## She has done a shift there, folded a basket or mended a machine.
func lend_a_hand(place: StringName) -> void:
	if is_hers(place):
		trade(place).lend_a_hand()


# ---- after hours, with a key -----------------------------------------------------------------------------------------

func till_words(place: StringName) -> Array:
	var sum := trade(place).till()
	return [&"interact", "Empty your own till"] if sum > 0 else [&"", "Your till is empty"]


## Nobody can rob herself. Whoever sees it sees an owner.
func empty_till(place: StringName) -> void:
	game.player.act(&"Interact", 0.9)
	var sum := collect(place)
	Events.message.emit("%s marks. It feels like stealing. It is bookkeeping." % UiStyle.grouped(sum) if town.book.add(&"own_till") == 1 else "%s marks, out of your own till." % UiStyle.grouped(sum), 4.0)
	town._save()


# ---- as time goes by -------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	var now := town.book.now()
	var hours := now - _clock
	_clock = now
	if hours <= 0.0 or hours > LEAP or game.player.health.dead or town.jail.is_held():
		return
	var owned := Trade.hers(game.profile)
	for place in owned:
		if not town.is_closed(place) and Shopkeepers.keeps_open(place, game.profile.hour):
			trade(place).work(hours * share(place), is_wet())
	if not owned.is_empty() and may_speak():
		_remind(owned)


## A day of trade is reckoned as sixteen hours, and comes in while the door is open: in fewer hours, but more in each.
static func share(place: StringName) -> float:
	return Trade.DAY / minf(Shopkeepers.hours_open(place), Trade.DAY)


## Never in the middle of something else.
func may_speak() -> bool:
	return game.director.mission == null and game.heat.level == 0 and not town.is_busy() and town.drive == null and game.races.way_ahead().is_empty()


func _remind(owned: Array[StringName]) -> void:
	var full: Array = owned.filter(func(place: StringName) -> bool: return trade(place).is_full())
	var asked: Array = owned.filter(func(place: StringName) -> bool: return not trade(place).question().is_empty())
	if full.is_empty() and asked.is_empty() or not town.book.once_today(&"till_note"):
		return
	var lines: Array[String] = []
	if not full.is_empty():
		lines.append("The till is full at %s." % " and ".join(full.map(Places.title)))
	if not asked.is_empty():
		lines.append("%s would like you to decide something." % " and ".join(asked.map(func(place: StringName) -> String: return (Townsfolk.ALL[Trades.ALL[place].who].name as String).get_slice(" ", 0))))
	game.hud.note("Your business" if owned.size() == 1 else "Your businesses", " ".join(lines))
