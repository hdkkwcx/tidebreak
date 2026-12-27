class_name MarketScreen
extends SheetScreen
## A trader's counter: what there is, what she has in the boot and what it brings. And the price board, which is the same everywhere.

const LOTS: Array[int] = [1, 4, 8]
const HELLO := {
	Market.SKELMAR: ["'Coffee, or crates? The coffee is better. The crates pay.'", "'Back again. I have wiped the slate for you.'", "'You look like somebody with a boot.'"],
	Market.MAREN: ["'Freight. If it fits a form I can take it. If it does not, I have another form.'", "'Everything on this desk is going somewhere. Except me.'", "'Sign nowhere, please. I get enough signatures.'"],
}

var market: MarketHall
var _side := Market.SKELMAR
var _said := ""


func _init() -> void:
	super()
	set_width(820)
	hides_hud = false
	_shade.color = Color(UiStyle.DEEP, 0.2)


func show_counter(side: StringName) -> void:
	_side = side
	var visits := market.town.book.add(&"market_seen")
	_said = HELLO[side][(visits - 1) % HELLO[side].size()]
	open()
	_counter()


func _day() -> int:
	return market.game.profile.day


func _over() -> String:
	return MarketHall.TRADERS[_side][1]


func _line(title: String, detail: String, right: String, act: Callable, live := true) -> ShopRow:
	var row := ShopRow.new()
	row.entry = {"id": &"", "title": title, "detail": detail, "price": 0, "state": &"owned" if live else &"none", "why": right}
	row.pressed.connect(func() -> void:
		if live:
			act.call()
		else:
			AudioDirector.play_ui(&"ui_error"))
	column.add_child(row)
	return row


static func arrow(good: StringName, side: StringName, day: int) -> String:
	var change := Market.price(good, side, day) - Market.price(good, side, day - 1)
	return "rising" if change > 1 else "falling" if change < -1 else "steady"


static func crates(count: int) -> String:
	return "one crate" if count == 1 else "%d crates" % count


func _counter(at := 0) -> void:
	page(MarketHall.TRADERS[_side][0], _over())
	words(_said, 24, UiStyle.INK)
	var car := market.car_at(_side)
	var rules := market.freight()
	var load_id := MarketHall.load_of(car)
	if car:
		words("%s outside: %d of %d crates in the boot." % [car.spec.display_name, rules.count(load_id), Market.boot(car.spec.id)], 23, UiStyle.TEAL)
	else:
		words("Crates go into a car, and there is none of yours outside. Come with one. A van holds most of what a market wants in a day.", 23, UiStyle.RUST)
	var rows: Array[Button] = []
	section("To buy")
	for good in Market.sold_at(_side):
		var can := rules.can_buy(load_id, car.spec.id, good, _side) if car else 0
		rows.append(_line(Market.GOODS[good].title, Market.GOODS[good].detail, "%d, %s" % [Market.price(good, _side, _day()), arrow(good, _side, _day())], _how_many.bind(good, true, rows.size()), can > 0))
	if car and rules.has(load_id):
		section("In the boot")
		for good in rules.goods(load_id):
			var old := rules.age(load_id, good)
			var detail := "Packed today" if old == 0 else "On the road for a day, and it shows" if old == 1 else "On the road for %d days, and it shows" % old
			var sold := rules.sold_today(good, _side)
			if sold > 0:
				detail = "You have sold %s here today. The price has noticed" % crates(sold)
			rows.append(_line("%s x%d" % [Market.GOODS[good].title, rules.count(load_id, good)], detail, "%d for one" % rules.worth(load_id, good, _side, 1), _how_many.bind(good, false, rows.size())))
	section("To ask")
	rows.append(_line("Where is it dear?", "The board shows both sides of the water.", "", _board.bind(_counter)))
	rows.append(_line("Any advice?", "She sees more lorries than anybody." if _side == Market.SKELMAR else "He reads every waybill, for the company.", "", _advise.bind(rows.size())))
	gap(6)
	button("Leave", leave, 25)
	var focus: Button = rows[clampi(at, 0, rows.size() - 1)]
	focus.grab_focus()


func _advise(at: int) -> void:
	var good := Market.tip(_side, _day())
	_said = "'%s. If I had a boot and a free day, that is what I would have in it tomorrow. And %s.'" % [Market.GOODS[good].title, "no lamp oil on a day they look" if Market.checks(_day() + 1) != Vector2.ZERO else "tomorrow nobody looks into boots"]
	_counter(at)


func _how_many(good: StringName, buying: bool, at: int) -> void:
	var rules := market.freight()
	var car := market.car_at(_side)
	if car == null:
		_counter(at)
		return
	var load_id := MarketHall.load_of(car)
	page(Market.GOODS[good].title, "Buy" if buying else "Sell", _counter.bind(at))
	var most := rules.can_buy(load_id, car.spec.id, good, _side) if buying else rules.count(load_id, good)
	if buying:
		words("%d a crate. Over the water the list says %d today, and a buyer pays nine tenths of that, less for every crate after the first." % [Market.price(good, _side, _day()), Market.price(good, Market.across(_side), _day())], 24, UiStyle.INK)
		if Market.GOODS[good].has("unstamped"):
			words(Market.check_words(_day()) + " This would interest them.", 23, UiStyle.RUST if Market.checks(_day()) != Vector2.ZERO else UiStyle.DIM)
	else:
		words("The first brings %d. Each one after it brings a little less, until tomorrow." % rules.worth(load_id, good, _side, 1), 24, UiStyle.INK)
	gap(6)
	var first: Button
	for count: int in LOTS.filter(func(one: int) -> bool: return one < most) + [most]:
		var sum := count * Market.price(good, _side, _day()) if buying else rules.worth(load_id, good, _side, count)
		var row := _line(("As many as you can, %d" % count if buying else "All of them, %d" % count) if count == most and most > 1 else crates(count).capitalize(), "", UiStyle.grouped(sum), _deal.bind(good, count, buying, at))
		first = first if first else row
	gap(6)
	button("Back", go_back, 25)
	first.grab_focus()


func _deal(good: StringName, count: int, buying: bool, at: int) -> void:
	var title: String = (Market.GOODS[good].title as String).to_lower()
	if buying:
		var done := market.buy(_side, good, count)
		AudioDirector.play_ui(&"ui_spend" if done else &"ui_error")
		_said = "%s of %s, in the boot. 'Mind the corners. Theirs, not yours.'" % [crates(count).capitalize(), title] if done else "'That will not go in, or not for that money.'"
	else:
		var sum := market.sell(_side, good, count)
		AudioDirector.play_ui(&"ui_money" if sum > 0 else &"ui_error")
		_said = "%s marks for %s of %s. 'I shall tell people it was my idea.'" % [UiStyle.grouped(sum), crates(count), title]
	_counter(at)


# ---- the price board -------------------------------------------------------------------------------------------------

func show_board() -> void:
	market.town.book.add(&"market_seen")
	open()
	_board(Callable())


func _board(back: Callable) -> void:
	page("Prices today", "By the crate, both sides of the water", back)
	var table := PriceTable.new()
	table.day = _day()
	column.add_child(table)
	gap(4)
	section("What people say")
	var said := Market.news(_day())
	for one in said:
		words(one[3], 24, UiStyle.INK)
	if said.is_empty():
		words(Market.QUIET, 24, UiStyle.INK)
	section("At the toll gate")
	words(Market.check_words(_day()) + ("" if Market.checks(_day()) == Vector2.ZERO else " Only goods without a stamp worry them."), 24, UiStyle.INK)
	gap(10)
	button("Back" if back.is_valid() else "Leave", go_back, 25).grab_focus()


## Six goods and two prices each, with what they did since yesterday.
class PriceTable extends Control:
	const HEAD := 44.0
	const LINE := 58.0

	var day := 0
	var narrow := false


	func _init() -> void:
		custom_minimum_size.y = HEAD + LINE * Market.GOODS.size() + 6.0


	func _draw() -> void:
		var ends := [size.x - (168.0 if narrow else 250.0), size.x - 26.0]
		for i in 2:
			UiStyle.write(self, UiStyle.label(), Vector2(ends[i], 30), ["Skelmar", "Port Maren"][i], 19, UiStyle.TEAL, 1.0)
		var y := HEAD
		for good: StringName in Market.GOODS:
			draw_line(Vector2(0, y), Vector2(size.x, y), UiStyle.RULE, 1.0)
			UiStyle.write(self, UiStyle.strong(), Vector2(4, y + 37), Market.GOODS[good].title, 22 if narrow else 26, UiStyle.INK)
			for i in 2:
				var side := Market.SIDES[i]
				var cost := Market.price(good, side, day)
				var cheap: bool = Market.GOODS[good].home == side
				UiStyle.write(self, UiStyle.figures(), Vector2(ends[i], y + 38), str(cost), 28, UiStyle.BUFF if not cheap else UiStyle.INK, 1.0)
				_arrow(Vector2(ends[i] + 14, y + 29), cost - Market.price(good, side, day - 1))
			y += LINE
		draw_line(Vector2(0, y), Vector2(size.x, y), UiStyle.RULE, 1.0)


	func _arrow(at: Vector2, change: int) -> void:
		if absi(change) < 2:
			draw_line(at + Vector2(-5, 0), at + Vector2(6, 0), UiStyle.DIM, 2.0)
			return
		var up := -1.0 if change > 0 else 1.0
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, 7 * up), at + Vector2(7, -5 * up), at + Vector2(-7, -5 * up)]), UiStyle.TEAL if change > 0 else UiStyle.RUST)
