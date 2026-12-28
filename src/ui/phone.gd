class_name Phone
extends SheetScreen
## Ines's handset: messages, contacts, notes on the job in hand, work on offer, and the camera.
##
## Side jobs are read from `game.jobs.offers` each time. Other work can be offered by putting dictionaries in `jobs`:
##   id: StringName, title: String, summary: String, pay: int, start: Callable
##   at: Vector3 (optional) lets her set a course there; ready: Callable -> bool (optional) greys a job out while it returns false.

signal wants_camera

const SIZE := Vector2(540, 880)

var jobs: Array[Dictionary] = []
var game: Game

var _case := Control.new()


func _init() -> void:
	super()
	_shade.color = Color(UiStyle.DEEP, 0.18)
	var glass := StyleBoxFlat.new()
	glass.bg_color = Color(0.028, 0.082, 0.096)
	glass.set_corner_radius_all(22)
	glass.content_margin_left = 26
	glass.content_margin_right = 26
	glass.content_margin_top = 66
	glass.content_margin_bottom = 26
	_sheet.add_theme_stylebox_override("panel", glass)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_sheet.custom_minimum_size = SIZE
	_sheet.offset_left = -SIZE.x - 120
	_sheet.offset_right = -120
	_sheet.offset_top = -SIZE.y * 0.5 - 16
	_sheet.offset_bottom = SIZE.y * 0.5 - 16
	_case.set_anchors_preset(Control.PRESET_FULL_RECT)
	_case.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_case.draw.connect(_draw_case)
	root.add_child(_case)
	root.move_child(_case, 1)
	var strip := Control.new()
	strip.set_anchors_preset(Control.PRESET_FULL_RECT)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.draw.connect(_draw_strip.bind(strip))
	root.add_child(strip)
	column.add_theme_constant_override("separation", 6)
	hints = [[&"ui_accept", "Select"], [&"ui_cancel", "Back"]]


func open() -> void:
	super()
	show_home()


func _unhandled_input(event: InputEvent) -> void:
	if is_front() and event.is_action_pressed("phone") and not event.is_action_pressed("ui_up"):
		get_viewport().set_input_as_handled()
		leave()
	else:
		super(event)


## A rubber-cased handset with a wrist cord, made to be dropped on a deck.
func _draw_case() -> void:
	var glass := Rect2(_sheet.position, _sheet.size)
	var shell := StyleBoxFlat.new()
	shell.bg_color = Color(0.05, 0.055, 0.058)
	shell.set_corner_radius_all(40)
	shell.border_color = Color(0.13, 0.145, 0.15)
	shell.set_border_width_all(3)
	shell.shadow_color = Color(0, 0, 0, 0.45)
	shell.shadow_size = 26
	_case.draw_style_box(shell, glass.grow(22))
	var bumper := StyleBoxFlat.new()
	bumper.bg_color = Color(0.72, 0.33, 0.18)
	bumper.set_corner_radius_all(9)
	for corner: Vector2 in [glass.position + Vector2(-30, 60), glass.position + Vector2(glass.size.x + 18, 60), glass.position + Vector2(-30, glass.size.y - 200), glass.position + Vector2(glass.size.x + 18, glass.size.y - 200)]:
		_case.draw_style_box(bumper, Rect2(corner, Vector2(12, 140)))
	var ring := Vector2(glass.end.x - 60, glass.position.y - 34)
	var cord := PackedVector2Array()
	for i in 33:
		var t := i / 32.0
		cord.append(ring + Vector2(sin(t * PI) * 86.0 + t * 70.0, -t * 250.0 + sin(t * PI * 2.0) * 16.0))
	_case.draw_polyline(cord, Color(0.03, 0.06, 0.065), 11.0, true)
	_case.draw_polyline(cord, Color(0.2, 0.46, 0.45), 6.0, true)
	_case.draw_circle(ring, 13.0, Color(0.5, 0.53, 0.54), false, 5.0, true)


func _draw_strip(on: Control) -> void:
	var at := _sheet.position + Vector2(28, 42)
	UiStyle.write(on, UiStyle.figures(), at, UiStyle.clock(game.profile.hour), 24, UiStyle.INK)
	UiStyle.write(on, UiStyle.figures(), at + Vector2(_sheet.size.x - 56, 0), "Tide " + Tide.describe(game.profile.hour), 22, UiStyle.DIM, 1.0)


func _list_row(title: String, detail: String, right: String, action: Callable, live := true) -> ShopRow:
	var row := ShopRow.new()
	row.entry = {"id": &"", "title": title, "detail": detail, "price": 0, "state": &"owned" if live else &"none", "why": right}
	row.pressed.connect(func() -> void:
		AudioDirector.play_ui(&"ui_confirm")
		action.call())
	column.add_child(row)
	return row


func show_home() -> void:
	page("Handset")
	var fresh := Messages.unread(game.profile).size()
	_list_row("Messages", "%d conversations" % _talked_to().size(), "%d new" % fresh if fresh > 0 else "", show_messages).grab_focus()
	_list_row("Contacts", "%d numbers" % Messages.contacts(game.profile.finished).size(), "", show_contacts)
	var mission := game.director.mission
	_list_row("Notes", mission.title if mission else "Nothing in hand", "", show_notes)
	_list_row("Work", "%d on offer" % _offers().size(), "", show_jobs)
	_list_row("Races", "%d of %d won" % [game.races.known().filter(game.races.is_won).size(), game.races.known().size()], "", show_races)
	if game.letters.count() > 0:
		_list_row("Old letters", "%d of %d found" % [game.letters.count(), LettersText.ALL.size()], "", show_letters)
	if not game.masts.found().is_empty():
		_list_row("Skelmar Long Wave", "%d of %d masts work" % [game.masts.count(), game.masts.all.size()], "", show_masts)
	var stored := game.profile.garage.size()
	_list_row(CarShop.title_of(game.profile.garage), "%d at %s" % [stored, CarDelivery.WORKS] if stored > 0 else "None at the garage", "", show_cars)
	_list_row("Special cars", "%s, %d marks a call" % [CarDelivery.HIRE, CarDelivery.CALL_PRICE], "", show_specials)
	var book := game.town.book
	var carried := 0
	for item: StringName in book.bag():
		carried += book.has(item)
	_list_row("Bag", "%d things in it" % carried if carried != 1 else "One thing in it", "", show_bag)
	_list_row("People", "%d who know you" % Townsfolk.ALL.keys().filter(func(who: StringName) -> bool: return book.rank(who) >= TownBook.KNOWN).size(), "", show_people)
	_list_row("Homes", _homes_line(), "", show_homes)
	_list_row("Camera", "Stop the world and look at it", "", func() -> void: wants_camera.emit())
	gap(2)
	var tide := TidePlot.new()
	tide.custom_minimum_size = Vector2(0, 198)
	tide.hour = game.profile.hour
	column.add_child(tide)


# ---- where she lives -------------------------------------------------------------------------------------------------

func _homes_line() -> String:
	var rules := game.town.life.homes
	var hers := Interiors.HOMES.filter(func(home: StringName) -> bool: return rules.is_hers(home))
	if hers.is_empty():
		return "Homes to let at Dovecote Rentals"
	var owed := 0
	for home: StringName in hers:
		owed += rules.owed(home)
	return "%d marks of rent are due" % owed if owed > 0 else ", ".join(hers.map(func(home: StringName) -> String: return Places.title(home)))


func show_homes() -> void:
	page("Homes", "", show_home)
	var rules := game.town.life.homes
	var first: Button
	for home: StringName in ([&"safehouse"] as Array[StringName]) + Interiors.HOMES + ([&"dovecote"] as Array[StringName]):
		if not game.places.has(home):
			continue
		var detail := ""
		match rules.how(home) if Interiors.HOMES.has(home) else home:
			&"safehouse": detail = "Always open. A bed, a shower, your trunk"
			&"dovecote": detail = "Lets and sells. Open 9:00 to 18:00"
			&"own": detail = "Yours. A night there helps for %d hours" % roundi(rules.rest(home))
			&"rent":
				var days := rules.days_left(home)
				detail = "Locked. %d marks at Dovecote's open it" % rules.owed(home) if rules.is_locked(home) else "%d marks are due" % rules.owed(home) if rules.owed(home) > 0 else \
					"%d marks tomorrow" % rules.rent(home) if days == 1 else "%d marks in %d days" % [rules.rent(home), days]
			_: detail = "%d a week, or %s for good" % [rules.rent(home), UiStyle.grouped(Homes.PRICES[home])] if Homes.RENTS.has(home) else "For sale, %s marks" % UiStyle.grouped(Homes.PRICES[home])
		var row := _list_row(Places.title(home), detail, "Set a course", func() -> void:
			game.interface.set_waypoint(game.places[home].origin)
			leave())
		first = first if first else row
	gap(8)
	var back := button("Back", go_back, 25)
	(first if first else back).grab_focus()


# ---- her bag, and those who know her ---------------------------------------------------------------------------------

func show_bag(said := "") -> void:
	page("Bag", "", show_home)
	var book := game.town.book
	if said != "":
		words(said, 24, UiStyle.INK)
	var first: Button
	for item: StringName in book.bag():
		var food := Goods.is_food(item)
		var hungry := game.player.health.current < game.player.health.maximum - 0.5
		var row := _list_row("%s%s" % [Goods.title(item), " x%d" % book.has(item) if book.has(item) > 1 else ""], Goods.ALL[item].detail if Goods.ALL.has(item) else "",
			("Eat" if hungry else "Not hungry") if food else "", func() -> void:
				if food:
					show_bag(game.town.eat_from_bag(item)), not food or hungry)
		first = first if first else row
	if first == null:
		words("Empty, apart from a spanner that is always in it.", 24)
	var lasting := []
	for feeling: Array in [[&"warm", "Warm inside: small wounds close further"], [&"light", "Light on your feet: you run faster"], [&"new_face", "A new look: searches end sooner"], [&"tipsy", "A drink in you: the hand wanders"],
			[&"rested", "Rested: small wounds close a little further"], [&"fresh", "Fresh from the shower: a visit counts double"]]:
		if book.feels(feeling[0]):
			lasting.append("%s, %d h more" % [feeling[1], ceili(book.hours_left(feeling[0]))])
	for outfit in book.known_looks():
		lasting.append("The constables know your outfit: %s. Greywater's can wash that out" % Wardrobe.OUTFITS[outfit].title.to_lower())
	if not lasting.is_empty():
		gap(8)
		for line: String in lasting:
			words(line, 22, UiStyle.TEAL)
	gap(8)
	var back := button("Back", go_back, 25)
	(first if first else back).grab_focus()


func show_people() -> void:
	page("People", "", show_home)
	var book := game.town.book
	var first: Button
	for who: StringName in Townsfolk.ALL:
		var place: StringName = Townsfolk.ALL[who].place
		if not game.places.has(place):
			continue
		var row := _list_row(Townsfolk.ALL[who].name if book.warmth(who) > 0 else Places.title(place), Places.title(place) if book.warmth(who) > 0 else "Somebody works there. You have not met.",
			TownBook.RANKS[book.rank(who)][1] if book.warmth(who) > 0 else "", show_person.bind(who))
		first = first if first else row
	var known: Array[String] = []
	for district: Array in [[&"harbour", "The harbour"], [&"terraces", "the Terraces"], [&"exchange", "the Exchange"], [&"ashworks", "the Ashworks"], [&"northshore", "Northshore"]]:
		var stands := book.standing(district[0])
		if stands != 0:
			known.append("%s %s" % [district[1], "thinks well of you" if stands > 3 else "is warming to you" if stands > 0 else "is wary of you" if stands > -8 else "locks its doors"])
	if not known.is_empty():
		gap(8)
		words((", ".join(known)).capitalize().substr(0, 1) + (", ".join(known)).substr(1) + ".", 22, UiStyle.TEAL)
	if Record.owed(book) > 0:
		words("The constabulary has %d marks written against you." % Record.owed(book), 22, UiStyle.RUST)
	if first:
		first.grab_focus()


func show_person(who: StringName) -> void:
	var book := game.town.book
	var person: Dictionary = Townsfolk.ALL[who]
	var met := book.warmth(who) > 0
	page(person.name if met else Places.title(person.place), Places.title(person.place) if met else "", show_people)
	if met:
		words(person.about, 24, UiStyle.INK)
		column.add_child(HostScreen.Friendship.new(book.warmth(who)))
		for step in 2:
			words("%s: %s" % [TownBook.RANKS[step + 2][1], person.perk[step]], 22, UiStyle.TEAL if book.rank(who) >= step + 2 else UiStyle.DIM)
	if Shopkeepers.HOURS.has(person.place):
		var hours: Vector2 = Shopkeepers.HOURS[person.place]
		words("Open %s to %s" % [Doors.clock(hours.x), Doors.clock(hours.y)], 22)
	if book.rank(who) >= TownBook.FRIEND and AfterHours.PLAN.has(who):
		words("After work: %s" % (game.town.part(Evenings) as Evenings).told(who), 22, UiStyle.TEAL)
	gap(12)
	button("Set a course there", func() -> void:
		game.interface.set_waypoint(game.places[person.place].origin)
		leave(), 28).grab_focus()
	button("Back", go_back, 25)


# ---- races -----------------------------------------------------------------------------------------------------------

func show_races() -> void:
	page("Races", "", show_home)
	var first: Button
	for id in game.races.known():
		var note: Dictionary = game.profile.races.get(id, {})
		var row := _list_row(Races.course(id).title, "Not driven yet" if note.is_empty() else "Best %s, %s place" % [Races.time_text(note.best), Races.PLACES[note.place - 1]],
			"Won" if note.get("place", 9) == 1 else "", show_race.bind(id))
		first = first if first else row
	first.grab_focus()


func show_race(id: StringName) -> void:
	var race := Races.course(id)
	page(race.title, "By boat" if race.get("boat", false) else "Street race", show_races)
	words(race.about, 24, UiStyle.INK)
	var line := game.races.line_of(id)
	words("%s, %d rivals" % [UiStyle.distance(line.length), race.rivals.size()], 23)
	words("Fee %s marks. Prizes %s" % [UiStyle.grouped(race.fee), ", ".join([1, 2, 3].map(func(place: int) -> String: return UiStyle.grouped(game.races.prize(id, place))))], 23, UiStyle.BUFF)
	if game.races.wins(id) < race.get("needs", 0):
		words("Win %d other races first." % race.needs, 23)
	gap(12)
	button("Set a course to the start", func() -> void:
		game.interface.set_waypoint(line.start.origin)
		leave(), 28).grab_focus()
	button("Back", go_back, 25)


# ---- letters ---------------------------------------------------------------------------------------------------------

## Those she has found, to read again, and where the round book says the others are.
func show_letters() -> void:
	page("Old letters", "%d of %d" % [game.letters.count(), LettersText.ALL.size()], show_home)
	var first: Button
	for i in LettersText.ALL.size():
		var letter := LettersText.ALL[i]
		var row: Button
		if game.profile.letters.has(i):
			row = _list_row(LettersText.subject(i), "%s to %s" % [letter.from.get_slice(",", 0), letter.to.get_slice(",", 0)], "Read", func() -> void: game.interface.letter.read(i))
		else:
			row = _list_row("No. %d" % (i + 1), letter.hint, "", func() -> void: pass, false)
		first = first if first else row
	first.grab_focus()


# ---- the radio masts -------------------------------------------------------------------------------------------------

func show_masts() -> void:
	page("Skelmar Long Wave", "%d of %d on the air" % [game.masts.count(), game.masts.all.size()], show_home)
	var first: Button
	var next := game.masts.next()
	for i in AudioDirector.programmes(Masts.STATION).size():
		var programme: Dictionary = AudioDirector.programmes(Masts.STATION)[i]
		var row: Button
		if AudioDirector.is_on_air(programme):
			row = _list_row(programme.title, programme.by, "On air", show_programme.bind(i))
		elif programme.has("mast"):
			row = _list_row("Mast %d" % (i + 1), MastsText.HINTS[i].get_slice(".", 0), "Nearest" if i == next else "", show_silent.bind(i))
		else:
			row = _list_row("One more", "It needs all of them.", "", func() -> void: pass, false)
		first = first if first else row
	first.grab_focus()


func show_programme(i: int) -> void:
	var programme: Dictionary = AudioDirector.programmes(Masts.STATION)[i]
	page(programme.title, programme.by, show_masts)
	for line: String in programme.lines:
		words(line, 24, UiStyle.INK)
	words("%s. %d:%02d" % [Masts.title(i) if programme.has("mast") else "From all the masts at once", int(programme.seconds) / 60, int(programme.seconds) % 60], 23)
	gap(12)
	button("Back", go_back, 25).grab_focus()


func show_silent(i: int) -> void:
	page("Mast %d" % (i + 1), "Silent", show_masts)
	words(MastsText.HINTS[i], 24, UiStyle.INK)
	gap(12)
	var known := game.masts.found().filter(func(row: Array) -> bool: return row[0] == i)
	if not known.is_empty():
		button("Set a course there", func() -> void:
			game.interface.set_waypoint(known[0][1])
			leave(), 28)
	button("Back", go_back, 25).grab_focus()


# ---- cars ------------------------------------------------------------------------------------------------------------

## Cars in the garage, any of which can be driven to her.
func show_cars() -> void:
	page(CarShop.title_of(game.profile.garage), CarDelivery.WORKS, show_home)
	var first: Button
	if game.profile.garage.is_empty():
		words("No cars in the bays. Leave one at the garage, and they will drive it to you when you ring.", 23)
	else:
		var why := game.delivery.refusal()
		words(why if why != "" else "A mechanic will drive it to the road nearest you, for %d marks." % CarDelivery.PRICE, 23, UiStyle.BUFF if why != "" else UiStyle.DIM)
		gap(4)
		for kept in game.profile.garage:
			var away: bool = kept.get("out", false)
			var row := ShopRow.new()
			row.entry = {"id": &"", "title": CarSpec.named(kept.type).display_name, "detail": CarShop.condition(kept), "price": CarDelivery.PRICE,
				"state": &"buy" if why == "" and not away else &"none", "why": "Out" if away else ""}
			row.pressed.connect(_order.bind(kept, row))
			if kept.get("wreck", false):
				row.entry.merge({"detail": "A write-off. They can build it up again.", "price": CarDelivery.rebuild_price(kept), "state": &"buy", "why": ""}, true)
				row.affordable = row.entry.price <= game.profile.money
			column.add_child(row)
			first = first if first else row
	gap(8)
	var back := button("Back", go_back, 25)
	(first if first else back).grab_focus()


func _order(kept: Dictionary, row: ShopRow) -> void:
	if row.entry.state == &"none":
		AudioDirector.play_ui(&"ui_error")
		return
	if kept.get("wreck", false):
		var refused := game.delivery.have_rebuilt(kept)
		AudioDirector.play_ui(&"ui_spend" if refused == "" else &"ui_error")
		if refused == "":
			show_cars()
		return
	await leave()
	var why := game.delivery.order(kept)
	AudioDirector.play_ui(&"ui_spend" if why == "" else &"ui_error")
	game.hud.note(CarDelivery.WORKS, why if why != "" else "Your %s is on its way" % CarSpec.named(kept.type).display_name)


# ---- the hire firm ---------------------------------------------------------------------------------------------------

const SPECIALS := {
	&"supercar": "Nothing on wheels is quicker.",
	&"rocket_truck": "Sixty tonnes and a rocket.",
}


## The two that nobody can buy, keep or meet in the street.
func show_specials() -> void:
	page("Special cars", CarDelivery.HIRE, show_home)
	var why := game.delivery.refusal(CarDelivery.CALL_PRICE)
	words(why if why != "" else "They bring it to the road nearest you. Every call costs %d marks. Leave it anywhere when you are done." % CarDelivery.CALL_PRICE, 23, UiStyle.BUFF if why != "" else UiStyle.DIM)
	gap(4)
	var first: Button
	for type in CarSpec.ON_CALL:
		var away := game.delivery.hired(type) != null
		var row := ShopRow.new()
		row.entry = {"id": type, "title": CarSpec.named(type).display_name, "detail": SPECIALS[type], "price": CarDelivery.CALL_PRICE,
			"state": &"buy" if why == "" and not away else &"none", "why": "Out" if away else ""}
		row.pressed.connect(_call_out.bind(type, row))
		column.add_child(row)
		first = first if first else row
	gap(4)
	words("On the truck, hold %s for the rocket." % UiStyle.cap_text(&"rocket"), 23)
	gap(8)
	button("Back", go_back, 25)
	first.grab_focus()


func _call_out(type: StringName, row: ShopRow) -> void:
	if row.entry.state == &"none":
		AudioDirector.play_ui(&"ui_error")
		return
	await leave()
	var why := game.delivery.call_out(type)
	AudioDirector.play_ui(&"ui_spend" if why == "" else &"ui_error")
	game.hud.note(CarDelivery.HIRE, why if why != "" else "Your %s is on its way" % CarSpec.named(type).display_name)


# ---- messages --------------------------------------------------------------------------------------------------------

func _talked_to() -> Array[StringName]:
	var out: Array[StringName] = []
	for entry in Messages.received(game.profile.finished):
		out.erase(entry.with)
		out.push_front(entry.with)  # the latest first
	return out


func show_messages() -> void:
	page("Messages", "", show_home)
	var unread := Messages.unread(game.profile)
	var first: Button
	for id in _talked_to():
		var lines := Messages.received(game.profile.finished).filter(func(entry: Dictionary) -> bool: return entry.with == id)
		var count := unread.filter(func(entry: Dictionary) -> bool: return entry.with == id).size()
		var last: String = lines[-1].lines[-1][1]
		var row := _list_row(Messages.CONTACTS[id].name, last if last.length() < 41 else last.left(39).strip_edges() + "...", "%d new" % count if count > 0 else "", show_thread.bind(id))
		first = first if first else row
	first.grab_focus()


func show_thread(id: StringName) -> void:
	page(Messages.CONTACTS[id].name, "", show_messages)
	for entry in Messages.received(game.profile.finished):
		if entry.with != id:
			continue
		if entry.after != &"":
			var when := words("After %s" % Story.jobs[entry.after].title, 20)
			when.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for line: Array in entry.lines:
			column.add_child(Bubble.of(line[0], line[1]))
		if not game.profile.read.has(entry.id):
			game.profile.read.append(entry.id)
	gap(4)
	button("Ring %s" % Messages.CONTACTS[id].name, _ring.bind(id), 25).grab_focus()


func show_contacts() -> void:
	page("Contacts", "", show_home)
	var first: Button
	for id in Messages.contacts(game.profile.finished):
		var row := _list_row(Messages.CONTACTS[id].name, Messages.CONTACTS[id].about, "Ring", _ring.bind(id))
		first = first if first else row
	first.grab_focus()


func _ring(id: StringName) -> void:
	AudioDirector.play_ui(&"ui_phone")
	var line := Messages.call_line(id, game.profile.finished)
	var answer := game.director.mission.ring(id) if game.director.mission else ""
	leave()
	if answer == "done":
		return  # what they say belongs to the job
	if answer != "":
		line = "%s: %s" % [Messages.CONTACTS[id].name, answer]
	Events.message.emit(line, 6.0)


# ---- work ------------------------------------------------------------------------------------------------------------

## Notes on the job in hand: what is done, and what comes next.
func show_notes() -> void:
	page("Notes", "", show_home)
	var mission := game.director.mission
	if mission == null:
		words("No job in hand. Look under Work.", 23)
	else:
		words(mission.title, 27, UiStyle.INK)
		for i in mini(mission.index + 1, mission.steps.size()):
			var done := i < mission.index
			words(("Done   " if done else "Now   ") + mission.steps[i].goal, 23, UiStyle.DIM if done else UiStyle.INK)
		gap(8)
		words("Pays %s marks" % UiStyle.grouped(mission.reward) if game.town.drive == null else "%s marks earned so far" % UiStyle.grouped(game.town.drive.earned), 23, UiStyle.BUFF)
	gap(8)
	var back := button("Back", go_back, 25)
	if mission:
		button("Give up this job", show_give_up, 25)
	back.grab_focus()


func show_give_up() -> void:
	page("Give it up?", game.director.mission.title, show_notes)
	words("The shift ends here. What you have earned so far is yours." if game.town.drive else "The job ends here and pays nothing. You can take it again from the start." if Story.jobs.has(game.director.mission.id) else "The job ends here and pays nothing.", 23)
	gap(8)
	var keep := button("Keep at it", show_notes, 25)
	button("Give up", func() -> void:
		game.director.abandon()
		leave(), 25)
	keep.grab_focus()


## Story work first, then side jobs as they are offered now.
func _offers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var story := game.director.offered()
	if story != &"":
		var source := Story.jobs[story]
		out.append({"id": story, "title": source.title, "pay": source.reward, "story": true,
			"summary": "%s. Starts at %s." % [source.steps[0].goal, Places.title(source.start)],
			"at": game.places[source.start].origin if game.places.has(source.start) else Vector3.INF})
	out.append_array(game.jobs.offers)
	out.append_array(jobs)
	return out


func show_jobs() -> void:
	page("Work", "", show_home)
	var first: Button
	if game.director.mission:
		words("Finish the job in hand first.", 23)
	for job in _offers():
		var live: bool = game.director.mission == null and (not job.has("ready") or job.ready.call())
		var row := _list_row(job.title, "Story" if job.get("story", false) else "Side job", UiStyle.grouped(job.pay), show_job.bind(job), live)
		first = first if first else row
	var known := Careers.KINDS.filter(func(kind: StringName) -> bool: return Careers.done(game.town.book, kind) > 0)
	var trades := _list_row("Shifts and grades", "%d of %d kinds of work tried" % [known.size(), Careers.KINDS.size()], "", show_trades)
	first = first if first else trades
	_list_row("Your businesses", _businesses_line(), "", show_businesses)
	if game.town.book.count(&"market_seen") > 0:
		_list_row("Prices over the water", "Six goods, and what they cost on either side", "", show_market)
	var stories: SideStories = game.town.part(SideStories)
	_list_row("Side stories", "%d of %d told to the end" % [stories.finished(), Quests.ALL.size()], "", show_stories)
	_list_row("What the houses remember", "%d of %d found" % [Pasts.known(game.town.book), Pasts.ALL.size()], "", show_pasts)
	if not game.profile.finished.is_empty():
		var again := _list_row("Finished jobs", "Play one again for a quarter of the pay", str(game.profile.finished.size()), show_finished, game.director.mission == null)
		first = first if first else again
	if first == null:
		words("Nothing going. Try again when the tide turns.", 23)
		first = button("Back", go_back, 25)
	first.grab_focus()


## The price board, and where her crates are.
func show_market() -> void:
	page("Prices", "By the crate, both sides", show_jobs)
	var table := MarketScreen.PriceTable.new()
	table.day = game.profile.day
	table.narrow = true
	column.add_child(table)
	for one in Market.news(game.profile.day, 1):
		words(one[3], 22, UiStyle.INK)
	words(Market.check_words(game.profile.day), 22)
	var hall := game.town.part(MarketHall) as MarketHall
	var rules := hall.freight()
	var first: Button
	for load_id: int in rules.loads():
		var at := hall.where(load_id)
		var row := _list_row(MarketScreen.crates(rules.count(load_id)).capitalize(), ", ".join(rules.goods(load_id).map(func(good: StringName) -> String: return Market.GOODS[good].title)),
			"Set a course" if at.is_finite() else "In your garage", func() -> void:
				if at.is_finite():
					game.interface.set_waypoint(at)
					leave())
		first = first if first else row
	for side in Market.SIDES:
		var hours: Vector2 = Shopkeepers.HOURS[Market.PLACES[side]]
		_list_row(MarketHall.TRADERS[side][0], "%s, %s to %s" % [Places.title(Market.PLACES[side]), Doors.clock(hours.x), Doors.clock(hours.y)], "Set a course", func() -> void:
			game.interface.set_waypoint(game.places[Market.PLACES[side]].origin)
			leave(), game.places.has(Market.PLACES[side]))
	var back := button("Back", go_back, 25)
	(first if first else back).grab_focus()


## Work with grades, and where to ask for it. Choosing one sets a course there.
func show_trades() -> void:
	page("Shifts and grades", "", show_jobs)
	var book := game.town.book
	var first: Button
	for kind in Careers.KINDS:
		var trade: Dictionary = Careers.ALL[kind]
		if not game.places.has(trade.place):
			continue
		var done := Careers.done(book, kind)
		var next := Careers.to_next(book, kind)
		var detail := "Ask at %s" % Places.title(trade.place) if done == 0 else "%s. %d done%s" % [Careers.title(book, kind), done, ", %d more to the next grade" % next if next > 0 else ""]
		var row := _list_row(trade.title, detail, "x %.1f" % Careers.rate(book, kind), func() -> void:
			game.interface.set_waypoint(game.places[trade.place].origin)
			leave())
		first = first if first else row
	(first if first else button("Back", go_back, 25)).grab_focus()


## The small stories of the town: those she is in the middle of, and those that are over.
func show_stories() -> void:
	page("Side stories", "", show_jobs)
	var book := game.town.book
	var first: Button
	for id: StringName in Quests.ALL:
		if not Quests.is_begun(book, id):
			continue
		var step := Quests.next(book, id)
		var row := _list_row(Quests.ALL[id].title, step.goal, "%d of %d" % [Quests.step_of(book, id), Quests.ALL[id].steps.size()], func() -> void:
			if game.places.has(Quests.place_of(step)):
				game.interface.set_waypoint(game.places[Quests.place_of(step)].origin)
			leave())
		first = first if first else row
	for id: StringName in Quests.ALL:
		if Quests.is_done(book, id):
			var row := _list_row(Quests.ALL[id].title, Quests.ALL[id].done, "Told", show_stories, false)
			first = first if first else row
	if first == null:
		words("People tell you more once they know you. And some things only wait to be looked at.", 23)
		first = button("Back", go_back, 25)
	first.grab_focus()


func show_pasts() -> void:
	page("What the houses remember", "%d of %d" % [Pasts.known(game.town.book), Pasts.ALL.size()], show_jobs)
	var first: Button
	for place: StringName in Pasts.ALL:
		var known := Pasts.knows(game.town.book, place)
		var row := _list_row(Pasts.ALL[place].title if known else Places.title(place), Pasts.ALL[place].text if known else "Something here is older than the paint", "", func() -> void:
			if game.places.has(place):
				game.interface.set_waypoint(game.places[place].origin)
			leave())
		first = first if first else row
	first.grab_focus()


func _businesses_line() -> String:
	var owned := Trade.hers(game.profile)
	if owned.is_empty():
		return "None yet"
	var sum := 0
	for place in owned:
		sum += Trade.of(game.profile, place).till()
	return "%s marks wait in %s" % [UiStyle.grouped(sum), "the till" if owned.size() == 1 else "%d tills" % owned.size()]


## What she owns and how it stands, and who might sell. Choosing one sets a course there.
func show_businesses() -> void:
	page("Your businesses", "", show_jobs)
	var owned := Trade.hers(game.profile)
	var first: Button
	for place: StringName in owned + Trades.ALL.keys().filter(func(one: StringName) -> bool: return not one in owned):
		if not game.places.has(place):
			continue
		var trade := Trade.of(game.profile, place)
		var host: String = (Townsfolk.ALL[trade.what.who].name as String).get_slice(" ", 0) if game.town.book.warmth(trade.what.who) > 0 else "Whoever works there"
		var days := trade.days_away()
		var detail := "%s. Stock %s%s" % ["Here today" if days == 0 else "Yesterday" if days == 1 else "%d days ago" % days, {&"none": "gone"}.get(trade.level(), trade.level()), ". A decision waits" if not trade.question().is_empty() else ""] \
			if trade.is_hers() else "%s would sell to you" % host if trade.is_offered() else "%s sells to a close friend only" % host
		var row := _list_row(Places.title(place), detail, ("Full, %s" if trade.is_full() else "%s") % UiStyle.grouped(trade.till()) if trade.is_hers() else "For %s" % UiStyle.grouped(trade.what.price), func() -> void:
			game.interface.set_waypoint(game.places[place].origin)
			leave(), trade.is_hers() or trade.is_offered())
		first = first if first else row
	gap(6)
	words("A till fills only while you are up and about, and stops after three days without you." if not owned.is_empty() else "Somebody who trusts you might sell one day.", 22)
	var back := button("Back", go_back, 25)
	(first if first else back).grab_focus()


## Story jobs already done, to play again. Her money, cars and place in the story stay as they are.
func show_finished() -> void:
	page("Finished jobs", "", show_jobs)
	var first: Button
	for id in Story.whole:
		if not game.profile.finished.has(id):
			continue
		var source := Story.jobs[id]
		var pay := int(source.reward * MissionDirector.REPLAY_SHARE)
		var job := {"id": id, "title": source.title, "pay": pay, "again": true, "start": game.director.replay.bind(id),
			"summary": "%s. You keep everything you have, and the story stays where it is." % source.steps[0].goal}
		var row := _list_row(source.title, "Play again", UiStyle.grouped(pay), show_job.bind(job), game.director.mission == null)
		first = first if first else row
	first.grab_focus()


func show_job(job: Dictionary) -> void:
	var again: bool = job.get("again", false)
	page(job.title, "Finished job" if again else ("Story" if job.get("story", false) else "Side job"), show_finished if again else show_jobs)
	words(job.summary, 24, UiStyle.INK)
	words("Pays %s marks" % UiStyle.grouped(job.pay), 24, UiStyle.BUFF)
	gap(12)
	var first: Button
	if job.has("start") and game.director.mission == null and (not job.has("ready") or job.ready.call()):
		first = button("Play again" if again else "Take the job", _take.bind(job), 28)
	if job.get("at", Vector3.INF).is_finite():
		var course := button("Set a course there", func() -> void:
			game.interface.set_waypoint(job.at)
			leave(), 28)
		first = first if first else course
	var back := button("Back", go_back, 25)
	(first if first else back).grab_focus()


func _take(job: Dictionary) -> void:
	await leave()
	job.start.call()
