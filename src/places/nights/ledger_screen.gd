class_name LedgerScreen
extends SheetScreen
## The books of a business: the till, the stock, who works there and what is to be decided. Before that, the offer itself.

const WIDTH := 840.0

var business: Businesses

var _trade: Trade
var _said := ""


func _init() -> void:
	super()
	set_width(WIDTH)
	hides_hud = false
	_shade.color = Color(UiStyle.DEEP, 0.2)
	hints = [[&"ui_accept", "Choose"], [&"ui_cancel", "Back"]]


func _host() -> String:
	return Townsfolk.ALL[_trade.what.who].name


func _first_name() -> String:
	return _host().get_slice(" ", 0)


# ---- the offer -------------------------------------------------------------------------------------------------------

func show_offer(place: StringName) -> void:
	_trade = business.trade(place)
	open()
	var name := Places.title(place)
	page("Buy %s?" % name, _host())
	words(_trade.what.offer, 26, UiStyle.INK)
	gap(8)
	words("%s stays, and goes on serving. You see to the stock, choose who helps, and decide what nobody else wants to decide." % _first_name(), 23)
	words("Run well, it leaves about %s marks a day, and it earns only from %s to %s, while you are up and about. The till holds three days of that." % [UiStyle.grouped(roundi(Trade.CLEAN * _trade.what.price)), Doors.clock(Shopkeepers.HOURS[place].x), Doors.clock(Shopkeepers.HOURS[place].y)], 23)
	words("Nobody buys it back. You have %s marks." % UiStyle.grouped(business.game.profile.money), 23, UiStyle.BUFF)
	gap(14)
	button("Not today", leave, 28).grab_focus()
	button("Pay %s marks, and it is yours" % UiStyle.grouped(_trade.what.price), _buy, 28)


func _buy() -> void:
	if not business.buy(_trade.place):
		AudioDirector.play_ui(&"ui_error")
		return
	_said = _trade.what.sold
	_show()


# ---- the ledger ------------------------------------------------------------------------------------------------------

func show_ledger(place: StringName) -> void:
	_trade = business.trade(place)
	_said = ""
	open()
	_show()


func _show(from := "") -> void:
	page(Places.title(_trade.place), "Your ledger")
	if _said != "":
		words("%s: %s" % [_first_name(), _said], 24, UiStyle.INK)
		_said = ""
	column.add_child(Gauges.new(_trade))
	var rows: Dictionary[String, Button] = {}
	var sum := _trade.till()
	rows["till"] = _row("Empty the till", _since(), "%s marks" % UiStyle.grouped(sum), sum > 0, _collect)
	if not _trade.question().is_empty():
		rows["ask"] = _row("%s asks: %s" % [_first_name(), _trade.question().title], "Trade slows down once this has waited for a day.", "Decide", true, _show_question)
	section("Stock: %s" % _trade.what.goods)
	for step: Array in [["normal", Trade.NORMAL, "Order what is usual", "Lasts about two days and a half."], ["full", Trade.FULL, "Fill the shelves",
			"Lasts four days, and full shelves sell a little better." if _trade.what.spoils == 0.0 else "Lasts nearly four days. What lies too long is thrown away."]]:
		var cost := _trade.cost_to(step[1])
		rows[step[0]] = _row(step[2], step[3], "%s marks" % UiStyle.grouped(cost) if cost > 0 else "Enough there", cost > 0 and cost <= business.game.profile.money, _order.bind(step[1], step[0]))
	section("Who helps")
	var who := _trade.staff()
	rows["staff"] = _row(_trade.what.staff[who].name if who != &"" else "Nobody yet", _trade.what.staff[who].good if who != &"" else "%s does everything alone, and much is left undone." % _first_name(),
		"Choose" if who == &"" else "%s a day" % UiStyle.grouped(_trade.wage(who)), true, _show_staff)
	for one: Dictionary in _trade.going_on():
		words("%s: %s. %d hours more" % [one.words, _effect(one), ceili(one.left)], 22, UiStyle.TEAL)
	gap(4)
	words("As things are, a day leaves about %s marks, goods and wages paid. You have %s." % [UiStyle.grouped(_trade.clean(business.is_wet())), UiStyle.grouped(business.game.profile.money)], 22)
	button("Close the ledger", leave, 25)
	(rows[from] if rows.has(from) else rows["ask"] if rows.has("ask") else rows["till"]).grab_focus()


static func _effect(one: Dictionary) -> String:
	var out: Array[String] = []
	if one.draw != 1.0:
		out.append("trade %+d%%" % roundi((one.draw - 1.0) * 100.0))
	if one.uses != 1.0:
		out.append("stock used %+d%%" % roundi((one.uses - 1.0) * 100.0))
	return ", ".join(out)


func _since() -> String:
	var days := _trade.days_away()
	var when: String = "You were here today." if days == 0 else "You were here yesterday." if days == 1 else "You were last here %d days ago." % days
	return when + (" It is full, and nothing more goes in." if _trade.is_full() else " It fills in three days.")


func _row(title: String, detail: String, right: String, live: bool, act: Callable) -> ShopRow:
	var row := ShopRow.new()
	row.entry = {"id": &"", "title": title, "detail": detail, "price": 0, "state": &"owned" if live else &"none", "why": right}
	row.pressed.connect(func() -> void:
		AudioDirector.play_ui(&"ui_confirm" if live else &"ui_error")
		if live:
			act.call())
	column.add_child(row)
	return row


func _collect() -> void:
	var sum := business.collect(_trade.place)
	_said = "%s marks. I counted them twice, and then once more for pleasure." % UiStyle.grouped(sum)
	_show("till")


func _order(days: float, from: String) -> void:
	if _trade.order(days):
		AudioDirector.play_ui(&"ui_spend")
	_show(from)


# ---- who works there -------------------------------------------------------------------------------------------------

func _show_staff() -> void:
	page("Who helps", Places.title(_trade.place), _show.bind("staff"))
	words("One of them can be here. The first day is paid when they begin, the others come out of the till.", 23)
	var first: Button
	for who: StringName in _trade.what.staff:
		var one: Dictionary = _trade.what.staff[who]
		var here := who == _trade.staff()
		var able := business.game.profile.money >= _trade.wage(who)
		var row := _row(one.name, one.good, "Works here" if here else "%s a day" % UiStyle.grouped(_trade.wage(who)), here or able, _show.bind("staff") if here else _hire.bind(who))
		words(one.but, 21, UiStyle.BUFF)
		gap(6)
		if first == null or here:
			first = row
	button("Back", go_back, 25)
	first.grab_focus()


func _hire(who: StringName) -> void:
	if _trade.hire(who):
		AudioDirector.play_ui(&"ui_spend")
		_said = "%s? Good. I have cleared a hook for the coat." % _trade.what.staff[who].name
	_show("staff")


# ---- something to decide ---------------------------------------------------------------------------------------------

func _show_question() -> void:
	var question := _trade.question()
	page(question.title, _host(), _show.bind("ask"))
	words(question.text, 26, UiStyle.INK)
	gap(10)
	var first: Button
	for i: int in question.answers.size():
		var given: Dictionary = question.answers[i]
		var row := _row(given.say, _trade.told(given), "", _trade.price_of(given) <= business.game.profile.money, _answer.bind(i))
		first = first if first else row
	gap(8)
	button("Think about it", go_back, 25)
	first.grab_focus()


func _answer(number: int) -> void:
	var given := business.answer(_trade.place, number)
	if not given.is_empty():
		_said = given.then
	_show("till")


## The till by days and the shelves by what is left on them.
class Gauges extends Control:
	var _trade: Trade

	func _init(trade: Trade) -> void:
		_trade = trade
		custom_minimum_size.y = 96

	func _draw() -> void:
		var half := size.x * 0.5 - 45.0
		_bar(20.0, half, "Till", float(_trade.page().get("open", 0.0)) / (Trade.MOST * Trade.DAY), [1.0 / 3.0, 2.0 / 3.0], "Full" if _trade.is_full() else "Day %d of 3" % (floori(_trade.page().get("open", 0.0) / Trade.DAY) + 1), UiStyle.BUFF)
		_bar(size.x * 0.5 + 25.0, half, "Stock", _trade.stock() / Trade.FULL, [Trade.SHORT / Trade.FULL, Trade.NORMAL / Trade.FULL],
			{&"none": "Nothing left", &"short": "Short", &"normal": "Normal", &"full": "Full"}[_trade.level()], UiStyle.RUST if _trade.level() in [&"none", &"short"] else UiStyle.TEAL)

	func _bar(x: float, wide: float, name: String, share: float, marks: Array, state: String, tint: Color) -> void:
		UiStyle.write(self, UiStyle.label(), Vector2(x, 34), name, 20, UiStyle.DIM)
		UiStyle.write(self, UiStyle.body(), Vector2(x + wide, 34), state, 21, tint, 1.0)
		draw_rect(Rect2(x, 48, wide, 14), Color(UiStyle.INK, 0.12))
		draw_rect(Rect2(x, 48, wide * clampf(share, 0.0, 1.0), 14), tint)
		for at: float in marks:
			draw_line(Vector2(x + wide * at, 44), Vector2(x + wide * at, 68), Color(UiStyle.INK, 0.55), 2.0)
