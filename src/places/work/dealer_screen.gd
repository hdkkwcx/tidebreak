class_name DealerScreen
extends SheetScreen
## Papers at Copperline Motors: one car with its price and what is wrong with it, next week's cars, or a car to hand in.

var dealer: CarDealer


func _init() -> void:
	super()
	set_width(760)
	hides_hud = false
	_shade.color = Color(UiStyle.DEEP, 0.2)
	hints = [[&"ui_accept", "Choose"], [&"ui_cancel", "Leave"]]


func show_offer(offer: Dictionary, back := Callable()) -> void:
	open()
	var spec := CarSpec.named(offer.type)
	page(spec.display_name, "New" if offer.new else "Used", back)
	var price := dealer.price(offer)
	if offer.new:
		words("Nothing is the matter with it. It smells of glue and rubber.", 25, UiStyle.INK)
	elif dealer.has_looked(offer):
		for fault in CarStock.faults(offer):
			words(fault, 25, UiStyle.INK)
		words("Putting that right at Coldwell: about %s marks. New it costs %s." % [UiStyle.grouped(CarStock.to_mend(offer)), UiStyle.grouped(spec.price)], 23)
	else:
		words("Something is the matter with every used car. This one has %d. Lift the bonnet before you pay." % CarStock.faults(offer).size() if CarStock.faults(offer).size() > 1 else "Something is the matter with every used car. Lift the bonnet before you pay.", 25, UiStyle.INK)
	gap(4)
	words("It comes with papers: you can trade it in here for up to half of what you paid, and have it built up again after a wreck for a tenth.", 23)
	var full := dealer.bays_full()
	var bays := dealer.game.profile.garage.size()
	words("Your four bays at Coldwell are full, and whatever has papers needs one. Trade one in, or take one out for good, and then come back." if full else "%d of %d bays at Coldwell are taken. This %s gets the next." % [bays, CarShop.ROOM, spec.noun()], 23, UiStyle.BUFF if full else UiStyle.DIM)
	gap(8)
	var why := dealer.refusal(offer)
	var buy := ShopRow.new()
	buy.entry = {"id": &"", "title": "Buy it", "detail": why if why != "" else "They put it at the kerb outside.", "price": price, "state": &"buy" if why == "" else &"none", "why": UiStyle.grouped(price)}
	buy.pressed.connect(_do.bind(why, dealer.buy.bind(offer)))
	column.add_child(buy)
	if not dealer.is_ahead(offer):
		var why_not := dealer.why_no_try(offer)
		var tried := ShopRow.new()
		tried.entry = {"id": &"", "title": "Try it out", "detail": why_not if why_not != "" else "Nothing to pay down. Knocks are charged for.", "price": 0, "state": &"owned" if why_not == "" else &"none", "why": "Three minutes" if why_not == "" else ""}
		tried.pressed.connect(_do.bind(why_not, dealer.try_out.bind(offer)))
		column.add_child(tried)
	gap(6)
	button("Back" if back.is_valid() else "Leave", go_back, 25).grab_focus()
	if why == "":
		buy.grab_focus()


## For a close friend only. A car of next week can be had now.
func show_next() -> void:
	open()
	page("Next week", "First sight")
	words("Lotte turns the list round so that you can read it.", 25, UiStyle.INK)
	gap(6)
	var first: Button
	for offer in dealer.stock(1):
		var row := _car_row(offer)
		row.pressed.connect(func() -> void:
			AudioDirector.play_ui(&"ui_confirm" if row.entry.state != &"none" else &"ui_error")
			if row.entry.state != &"none":
				show_offer(offer, show_next))
		first = first if first else row
	gap(6)
	button("Leave", go_back, 25)
	first.grab_focus()


func _car_row(offer: Dictionary) -> ShopRow:
	var row := ShopRow.new()
	var sold := dealer.is_sold(offer)
	row.entry = {"id": &"", "title": CarSpec.named(offer.type).display_name, "detail": "New" if offer.new else "Used, %s wrong with it" % CarStock.count_words(offer), "price": 0, "state": &"none" if sold else &"owned", "why": "Sold" if sold else UiStyle.grouped(dealer.price(offer))}
	column.add_child(row)
	return row


func show_trade(kept: Dictionary) -> void:
	open()
	var worth := CarStock.worth(kept)
	var spec := CarSpec.named(kept.type)
	ask("Hand in the %s?" % spec.display_name, ("%s. You paid %s marks for it. She gives you %s and it is hers." % [CarShop.condition(kept), UiStyle.grouped(kept.paid), UiStyle.grouped(worth)]) if worth > 0
		else "She has what is left of it fetched, and gives you nothing. Your bay is free again.", "Hand it in for %s marks" % UiStyle.grouped(worth) if worth > 0 else "Let her take it away", "Keep it", func() -> void:
			leave()
			dealer.trade(kept), leave)


func _do(why: String, what: Callable) -> void:
	if why != "":
		AudioDirector.play_ui(&"ui_error")
		return
	leave()
	what.call()
