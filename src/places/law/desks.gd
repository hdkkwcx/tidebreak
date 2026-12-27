class_name Desks
extends RefCounted
## What Vesper, Penrose and Sergeant Tamm have to offer, as rows for HostScreen.

const JEWELS := {&"pin": 160, &"comb": 230, &"signet": 320}
const CURIOS := {&"music_box": 90, &"barometer": 140}
const WIRES := [3, 60]  # how many, and for how much
const TOOTH := 60
const CLOCK_PAY := 80
const SHARES := [0.4, 0.48, 0.58, 0.7]  # of what a thing is worth, by friendship
const MOST_A_DAY := 5

var town: Town
var game: Game


func rows(who: StringName) -> Array:
	match who:
		&"vesper": return _vesper()
		&"penrose": return _penrose()
		&"tamm": return _held() if town.jail.is_held() else _tamm()
	return []


func _buy(item: StringName, price: int, said: String) -> String:
	if not game.profile.spend(price):
		return "Not today, then."
	town.book.put(item)
	AudioDirector.play_ui(&"ui_spend")
	return said


# ---- Vesper ----------------------------------------------------------------------------------------------------------

func jewel_price(item: StringName) -> int:
	var off: float = [1.0, 1.0, 0.9, 0.8][town.book.rank(&"vesper")]
	return town.dearer(&"vesper", roundi(JEWELS[item] * off))


func _vesper() -> Array:
	var out: Array = []
	for item: StringName in JEWELS:
		var price := jewel_price(item)
		out.append(Town._row(Goods.title(item), Goods.ALL[item].detail, str(price), _buy.bind(item, price, "A good choice. Somebody will be very pleased, or very suspicious."), game.profile.money >= price))
	if town.book.has(&"music_box") > 0:
		out.append(Town._row("Have the music box mended", "She would have to cut a new tooth for the comb. The twelfth note.", str(TOOTH), _mend_box, game.profile.money >= TOOTH))
	out.append(Town._row("Regulate a clock", "By ear, on the bench. Three stops, like a safe.", "Done for today" if town.book.done_today(&"clock") else "Pays %d" % CLOCK_PAY, _regulate, not town.book.done_today(&"clock")))
	return out


func _mend_box() -> String:
	if town.book.has(&"music_box") == 0 or not game.profile.spend(TOOTH):
		return "Bring me the box and I bring you the note."
	town.book.take(&"music_box")
	town.book.put(&"music_box_whole")
	AudioDirector.play_ui(&"ui_notify")
	return "There. Eleven notes were waiting for that one. Do you hear it? It was a lullaby all along."


func _regulate() -> String:
	_on_the_bench.call_deferred()
	return ""


func _on_the_bench() -> void:
	await town.talk_over()
	town.work.warning = func() -> String: return ""
	if not await town.at_work(func() -> void: town.work.turn("A carriage clock, running late", SafeDial.make(town.burglary.rng)), &"Interact"):
		return
	if town.book.once_today(&"clock"):
		game.profile.earn(CLOCK_PAY)
		AudioDirector.play_ui(&"ui_money")
		town.warm(&"vesper", 2)
		Events.message.emit("Vesper: To the second. I shall not ask where you learnt to listen like that.", 4.0)


# ---- Penrose ---------------------------------------------------------------------------------------------------------

func share() -> float:
	return SHARES[town.book.rank(&"penrose")]


func _penrose() -> Array:
	var book := town.book
	var out: Array = []
	var sold := book.times_today(&"fenced")
	for item: StringName in book.bag():
		if Goods.is_stolen(item):
			var sum := roundi(Goods.ALL[item].worth * share())
			out.append(Town._row("Show the %s" % Goods.title(item).to_lower(), "He puts his hand over it before you have finished.", "Not again today" if sold >= MOST_A_DAY else "Gives %d" % sum, _fence.bind(item, sum), sold < MOST_A_DAY))
	var wires := town.dearer(&"penrose", WIRES[1])
	out.append(Town._row("Bent wires, %d of them" % WIRES[0], "For locks that have lost their owner. You have %d." % book.has(&"pick"), str(wires), func() -> String:
		if not game.profile.spend(wires):
			return "On credit I sell only advice."
		book.put(&"pick", WIRES[0])
		AudioDirector.play_ui(&"ui_spend")
		return "Curtain hooks, madam. That is what I sold you. Lift gently, and let go when it goes pale.", game.profile.money >= wires))
	for item: StringName in CURIOS:
		var price := town.dearer(&"penrose", CURIOS[item])
		out.append(Town._row(Goods.title(item), Goods.ALL[item].detail, str(price), _buy.bind(item, price, "It has been waiting for you. It told everyone else it was sold."), game.profile.money >= price))
	return out


func _fence(item: StringName, sum: int) -> String:
	var book := town.book
	if book.times_today(&"fenced") >= MOST_A_DAY or not book.take(item):
		return "No more today. Even dust needs time to settle."
	book.mark_today(&"fenced")
	book.add(&"fenced")
	game.profile.earn(sum)
	AudioDirector.play_ui(&"ui_money")
	town.warm(&"penrose", 1, &"fence")
	return ["From an aunt, I take it. You have so many aunts.", "I never saw it. I paid for not seeing it.", "Lovely. By Friday it will have been in my family for generations."][book.count(&"fenced") % 3]


# ---- Tamm ------------------------------------------------------------------------------------------------------------

func fine() -> int:
	return roundi(Record.owed(town.book) * (0.75 if town.book.rank(&"tamm") >= TownBook.FRIEND else 1.0))


func _tamm() -> Array:
	var book := town.book
	var out: Array = []
	var owed := fine()
	var lines := Record.lines(book)
	if owed > 0:
		out.append(Town._row("Pay what is written there", ". ".join(lines) + ".", str(owed), _settle, game.profile.money >= owed))
	else:
		out.append(Town._row("Ask what is written there", "The book lies open. He turns it round for you.", "Nothing owed", func() -> String:
			return "Nothing. A clean page. Do you know how rare that is on this street?" if lines.is_empty() else "All paid. The pencil marks stay, though: %s." % ", ".join(lines).to_lower()))
	out.append(Town._row("Ask after Lind", "Sergeant Lind, who does not take the Trust's money.", "", _lind))
	for item: StringName in book.bag():
		if Goods.is_stolen(item):
			out.append(Town._row("Hand in the %s" % Goods.title(item).to_lower(), "'I found it in the street.' It takes some of what you owe with it.", "", _hand_in.bind(item)))
	if book.count(&"umbrella") == 0:
		out.append(Town._row("Ask about an umbrella", "A heron for a handle. It has stood there since spring.", "", func() -> String:
			book.add(&"umbrella")
			book.put(&"umbrella")
			AudioDirector.play_ui(&"cloth")
			return "Yours? No. But you are the first who knew about the heron. Take it, it depresses the hats."))
	return out


func _settle() -> String:
	if not game.profile.spend(fine()):
		return "Come back with the rest."
	Record.settle(town.book)
	AudioDirector.play_ui(&"ui_spend")
	town.sway_here(2)
	town.warm(&"tamm", 2, &"paid")
	return "Paid at the desk, of your own free will. I am going to frame this one."


func _hand_in(item: StringName) -> String:
	var book := town.book
	if not book.take(item):
		return "Hand in what?"
	book.add(&"owed", -mini(Record.owed(book), roundi(Goods.ALL[item].worth * 0.6)))
	town.warm(&"vesper", 2)
	town.warm(&"tamm", 1, &"handed")
	town.sway_here(1)
	return "In the street. Of course. I shall write 'in the street', and Vesper will send you something nice at new year."


func _lind() -> String:
	var done := game.profile.finished
	if done.has(&"tidebreak"):
		return "They made Lind an inspector and sent the Trust's lawyers a bill for the chair. Writes to me from Skelmar. Two lines a month. For Lind that is a novel."
	if done.has(&"lee_shore"):
		return "Came in here last week, put a parcel in the safe and asked me not to be curious. So I am not. It is about this big, and from the lighthouse."
	if done.has(&"slack_water"):
		return "Out. Lind is always out on the nights that matter. If you see something at the quay, say it to Lind and to nobody else in this building."
	return "Sergeant Lind works nights and speaks to people who fix boats. That is all I know, and I know everything."


## The same desk, seen from the cell.
func _held() -> Array:
	var sum := town.jail.bail()
	var out: Array = [
		Town._row("Pay bail", ". ".join(Record.lines(town.book)) + "." if not Record.lines(town.book).is_empty() else "Disturbing the peace, he supposes.", str(sum), town.jail.pay_bail, game.profile.money >= sum),
		Town._row("Wait for morning", "Ten hours on the bench. Half of what you owe is struck off.", "", func() -> String:
			_wait.call_deferred()
			return ""),
	]
	if town.book.rank(&"tamm") >= TownBook.CLOSE:
		var used := town.book.feels(&"favour")
		out.append(Town._row("Ask him to look the other way", "Once a week, for a close friend.", "Not again this week" if used else "", town.jail.look_away, not used))
	return out


func _wait() -> void:
	await town.talk_over()
	town.jail.wait_it_out()
