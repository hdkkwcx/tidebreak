class_name Town
extends Node
## The rooms of the town as places to spend time in: who is there to talk to, what can be used, and what it leaves behind.
## Rooms are described by Interiors, people by Townsfolk, memory by TownBook. This joins them to the game.

const HOSTS := {&"suvi": &"noodles", &"pim": &"arcade", &"cass": &"barber", &"halina": &"bar", &"vesper": &"vesper", &"penrose": &"penrose", &"tamm": &"police_station", &"ansel": &"dovecote", &"wenna": &"laundry",
	&"rafe": &"cab_office", &"coyle": &"fire_house", &"lotte": &"car_dealer",
	&"nadia": &"cinema", &"joss": &"vinyl", &"maud": &"books", &"isaura": &"basalt",
	&"lowe": &"bank"}
const PLAY := 2  # marks a go
const MENDING := 45
const PENNY := 5
const PRIZES := {  # what a shelf of tickets buys
	&"token": 30, &"postcard": 45, &"tin_ferry": 70, &"glass_float": 110, &"sundry": 400,
}
## Machines Pim cannot get to run, one a day: [x, z, looking at x, z], in room space.
const BROKEN := [[-9.0, 3.72, -10.5, 3.72], [-9.0, 7.08, -10.5, 7.08], [9.0, 4.84, 10.5, 4.84], [-9.0, 9.32, -10.5, 9.32], [9.0, 7.08, 10.5, 7.08]]
const VIGOUR := 1.08
const EASE := 1.6
const DAYLIGHT := 0.5  # what the sky adds to the walls of a room
const MOONLIGHT := 0.1
const ACROSS := Interiors.REAL_LAMP.x + Interiors.REAL_LAMP.y  # metres from which a room has no real lamp left
const NIGHT_LIGHT := 0.24
const NO_LAMP := Vector2(-1.0, 0.5)  # instead of Interiors.REAL_LAMP: the paint shows the first lamp's light as well

var game: Game
var fixtures := Fixtures.new()
var doors := Doors.new()
var host := HostScreen.new()
var arcade := ArcadeScreen.new()
var darts := DartsScreen.new()
var piano := PianoScreen.new()
var work := FineWork.new()  # locks, dials, wires and clocks
var burglary := Burglary.new()
var curios := Curios.new()
var jail := Jail.new()
var desks := Desks.new()
var life := HomeLife.new()
var laundry := Laundry.new()
var shift: Shift
var drive: DriveShift  # a shift behind the wheel, see begin_drive()
## Rooms the jobs of chapters two and three play in. As long as a job names one of them, nothing of the town's can be used there.
const STORY_ROOMS: Array[StringName] = [&"law_courts", &"library", &"grand_hotel", &"market_hall", &"meridian_house", &"fire_station", &"bank"]

## What each newer place does, by class. A part is reached with part(CabOffice).
var parts: Array[TownPart] = [CabOffice.new(), FireHouse.new(), CarDealer.new(), ParcelDesk.new(),
	Cinema.new(), RecordShop.new(), BookShop.new(), BasaltRoom.new(), Businesses.new(), Evenings.new(),
	Bank.new(), BankJob.new(), Courts.new(), MarketHall.new(), Library.new(), Guests.new(), Brigade.new(), PortHouses.new(),
	SideStories.new(), Happenings.new(), Closeness.new()]
var book: TownBook:
	get: return TownBook.of(game.profile)

## Set by the world: whether a place is served now, whether its hours are over, and those who are only there.
var is_open := func(_place: StringName) -> bool: return false
var is_shut := func(_place: StringName) -> bool: return false
var company := func(_place: StringName) -> Array: return []
var set_hour := func(_hour: float) -> void: pass
var call_in := func(_place: StringName) -> void: pass  # brings someone to a counter at once
var daylight := func() -> float: return 0.0  # 1 by day
var shines_in := func(_out: Vector3) -> bool: return true  # whether the sun can reach through a front that looks this way
var keeper := func(_place: StringName) -> Pedestrian: return null

var unlit := &""  # a room whose lamps have failed

var _busy := false
var _wait := 0.0
var _hunted := false
var _bowl: MeshInstance3D
var _notice: Label3D  # on the machine out of order
var _news := 0
var _startled := false
var _late: Array[Dictionary] = []  # rooms of an island that was there before the town was


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	fixtures.game = game
	add_child(fixtures)
	doors.game = game
	doors.is_shut = func(place: StringName) -> bool: return life.homes.is_locked(place) if Interiors.HOMES.has(place) else is_shut.call(place) or place == &"basalt" and not (part(BasaltRoom) as BasaltRoom).is_welcome()
	add_child(doors)
	for screen: Screen in [host, arcade, darts, piano, work]:
		add_child(screen)
	desks.town = self
	desks.game = game
	laundry.town = self
	laundry.game = game
	for part: Node in [burglary, curios, jail, life] + parts:
		part.town = self
		part.game = game
		add_child(part)
	game.heat.reported.connect(_on_reported)
	game.heat.patience = func(at: Vector3) -> float: return clampf(1.0 + book.standing(_district(at)) * 0.03, 0.4, 1.3) * (Laundry.SOONER if _is_described() else 1.0)
	game.player.health.hurt.connect(func(_info: DamageInfo) -> void:
		_startled = true
		if work.visible:
			work.stop())
	host.rows = _rows
	arcade.finished.connect(_on_game_over)
	arcade.may_go_again = _pay_to_play
	darts.finished.connect(_on_darts)
	piano.learnt.connect(_on_song)
	piano.played.connect(_on_played)
	for screen: Screen in [host, arcade, darts, piano]:
		screen.closed.connect(_save)
	game.counters.others[&"town"] = fixtures
	game.heat.level_changed.connect(_on_heat)
	var rooms: Variant = game.map.get("interiors") if game.map else null
	if rooms is Dictionary:
		_fit(rooms)
	for island in _late:
		welcome(island)
	_late.clear()


## True while a shift or a meal has her hands, so that nothing else is offered.
func is_busy() -> bool:
	return _busy or shift != null or parts.any(func(one: TownPart) -> bool: return one.is_busy())


func part(which: Script) -> TownPart:
	for one in parts:
		if one.get_script() == which:
			return one
	return null


func _save() -> void:
	for one in parts:
		one.note()
	if game.director.mission == null and game.heat.level == 0:
		game.interface.save_game()


# ---- what there is to use --------------------------------------------------------------------------------------------

func _fit(rooms: Dictionary) -> void:
	for place: StringName in CityMaterials.NAMED:
		if not rooms.has(place):
			continue
		var door: Transform3D = rooms[place].door
		if Shopkeepers.HOURS.has(place):
			var spec := Interiors.spec_of(place)
			var bays := maxi(roundi((rooms[place].size.x + Interiors.WALL * 2.0) / spec.bay), 1)
			var gate := Interiors.has_gate(place)
			var wide: float = (2.6 if gate else 1.2) * (rooms[place].size.x + Interiors.WALL * 2.0) / bays / 3.0
			doors.hang(place, door * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.16)), wide, (2.42 if gate else 2.75 * 0.83) * spec.rise / FacadeKit.H, Building.DOORS[hash(place) % 5], Shopkeepers.HOURS[place])
			fixtures.add(&"", door * Vector3(0, 0, -0.7), door * Vector3(0, 0, 1.0), burglary.door_words.bind(place), burglary.pick_door.bind(place), 1.6)
	burglary.fit(rooms)
	curios.fit(rooms)
	jail.fit(rooms)
	life.fit(rooms)
	laundry.fit(rooms)
	for one in parts:
		one.fit(rooms)
	for part: Node in [doors, burglary, curios, jail] + parts:
		Interiors.light_up(part)
	for who: Array in [[&"vesper", [0.0, 6.35, 0.0, 8.3], "Talk to Odile Vesper"], [&"penrose", [-3.6, 6.2, -3.6, 8.2], "Talk to Penrose"]]:
		if rooms.has(who[0]):
			_spot(who[0], who[1], _served.bind(who[0], who[2]), _talk.bind(who[0]), 1.2)
	if rooms.has(&"noodles"):
		_spot(&"noodles", [2.0, 5.75, 2.0, 7.9], _served.bind(&"noodles", "Order from Suvi"), _talk.bind(&"suvi"), 1.1)
		for x: float in [0.6, 3.4, 4.6]:
			_spot(&"noodles", [x, 5.2, x, 6.4], _always.bind("Take a stool"), _sit_and_order.bind(Vector3(x, 0.33, 5.85)))
		for x: float in [3.0, 4.3]:
			_spot(&"noodles", [x, 2.15, x, 0.8], _always.bind("Sit by the window"), _sit.bind(&"noodles", Vector3(x, 0.33, 1.55), 0.0))
		_spot(&"noodles", [5.7, 3.9, 6.6, 3.9], _always.bind("Look at the three ships"), _look_at_ships)
	if rooms.has(&"arcade"):
		_spot(&"arcade", [5.5, 10.75, 5.5, 12.9], _served.bind(&"arcade", "Talk to Pim"), _talk.bind(&"pim"), 1.1)
		_spot(&"arcade", [-2.8, 9.2, -2.8, 10.4], _play_words.bind(&"skerry", "Skerry"), _play.bind(&"skerry"), 0.95)
		_spot(&"arcade", [-0.7, 9.2, -0.7, 10.4], _play_words.bind(&"deadweight", "Deadweight"), _play.bind(&"deadweight"), 0.95)
		_spot(&"arcade", [6.4, 6.65, 6.4, 7.8], _penny_words, _push_a_coin)
		for i in BROKEN.size():
			_spot(&"arcade", BROKEN[i], _mend_words.bind(i), _mend)
	if rooms.has(&"barber"):
		_spot(&"barber", [0.0, 5.6, 0.0, 7.4], _served.bind(&"barber", "Talk to Cass"), _talk.bind(&"cass"), 1.1)
		for z: float in [2.1, 5.8]:
			var chair := _spot(&"barber", [2.75, z, 3.6, z], _chair_words, _take_the_chair.bind(Vector3(3.6, 0.06, z)))
			chair.hunted = true
		_spot(&"barber", [-4.05, 3.0, -5.0, 3.0], _always.bind("Sit down with the paper"), _read_paper.bind(Vector3(-4.95, 0.0, 3.0)))
	if rooms.has(&"bar"):
		_spot(&"bar", [5.05, 6.2, 3.2, 8.4], _served.bind(&"bar", "Talk to Halina"), _talk.bind(&"halina"))
		for x: float in [0.2, 3.4, 4.4]:
			_spot(&"bar", [x, 5.8, x, 7.0], _always.bind("Take a stool"), _sit.bind(&"bar", Vector3(x, 0.33, 6.45), 180.0, _served.bind(&"bar", "Talk to Halina"), _talk.bind(&"halina")), 0.5)
		_spot(&"bar", [-5.0, 8.85, -4.2, 9.9], _always.bind("Sit down at the piano"), _sit_at_piano)
		_spot(&"bar", [-2.2, 7.3, -2.7, 10.5], _served.bind(&"bar", "Throw a game of darts"), _talk.bind(&"halina", true))


## An island has joined, and its rooms with it. The world says so once for each; parts that want them have fit_later().
func welcome(rooms: Dictionary) -> void:
	if not fixtures.is_inside_tree():
		_late.append(rooms)
		return
	for one in parts:
		one.fit_later(rooms)
		Interiors.light_up(one)


## Whether a job in hand plays in this room, in whichever of its steps. The story comes first there, with its own button, guards and people.
func is_story_room(place: StringName) -> bool:
	var job := game.director.mission
	return place in STORY_ROOMS and job != null and job.steps.any(func(step: Dictionary) -> bool: return step.get("place", &"") == place or step.get("room", &"") == place)


## at: [x, z, looking at x, z] in the room's own space.
func _spot(place: StringName, at: Array, words: Callable, use: Callable, reach := 0.9) -> Fixtures.Fixture:
	var door: Transform3D = game.map.interiors[place].door
	return fixtures.add(place, door * Vector3(at[0], 0, at[1]), door * Vector3(at[2], 0, at[3]), words, use, reach)


func _always(words: String) -> Array:
	return [] if is_busy() else [&"interact", words]


func _served(place: StringName, words: String) -> Array:
	return [&"interact", words] if not is_busy() and is_open.call(place) else []


func _seat(place: StringName, at: Vector3, turn: float) -> Transform3D:
	return (game.map.interiors[place].door as Transform3D) * Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at)


## With words and use, there is also something to do while she sits there.
func _sit(place: StringName, at: Vector3, turn: float, words := Callable(), use := Callable(), hunted := false) -> void:
	game.player.take_seat(_seat(place, at, turn))
	fixtures.seated = Fixtures.make(place, at, at, words, use) if words.is_valid() else null
	if fixtures.seated:
		fixtures.seated.hunted = hunted
	AudioDirector.play_ui(&"cloth")


# ---- talking ---------------------------------------------------------------------------------------------------------

func _talk(who: StringName, about_darts := false) -> void:
	if book.feels(StringName("cross_" + who)):
		AudioDirector.play_ui(&"ui_error")
		Events.message.emit("%s: Not you. I saw who came through my door at night. Come back when I have forgotten it." % Townsfolk.ALL[who].name, 4.0)
		return
	var closer := book.grow(who, 2 if book.feels(&"fresh") else 1, &"visit")
	var line := "Well? The board is free. Who do you want to lose to?" if about_darts else Townsfolk.line(who, book)
	if closer:
		_tell_closer(who)
	host.book = book
	host.show_host(who, line)


func _tell_closer(who: StringName) -> void:
	var step := book.rank(who)
	game.hud.note(Townsfolk.ALL[who].name, "%s now%s" % [TownBook.RANKS[step][1], ". " + Townsfolk.ALL[who].perk[step - 2] if step >= 2 else ""])
	AudioDirector.play_ui(&"ui_notify")


func warm(who: StringName, by: int, reason := &"") -> void:
	if book.grow(who, by, reason):
		_tell_closer(who)


static func _row(title: String, detail: String, right: String, act: Callable, live := true) -> Dictionary:
	return {"title": title, "detail": detail, "right": right, "live": live, "act": act}


func _rows() -> Array:
	var who := host.who
	var place: StringName = HOSTS[who]
	var out: Array = desks.rows(who)
	if jail.is_held():
		return out
	out.append_array(laundry.rows_elsewhere(who))
	match who:
		&"ansel": out.append_array(life.rows())
		&"wenna": out.append_array(laundry.rows())
		&"suvi":
			for id: StringName in NoodleBar.DISHES:
				var dish: Dictionary = NoodleBar.DISHES[id]
				var price := dearer(&"noodles", NoodleBar.price(id, book))
				var why := NoodleBar.refusal(id, book)
				out.append(_row(dish.title, dish.detail, why if why != "" else ("On the house" if price == 0 else str(price)), _order.bind(id), why == "" and price <= game.profile.money))
		&"pim":
			out.append(_row("%d tickets" % book.count(&"tickets"), "Won at Skerry and Deadweight. The shelf takes nothing else.", "", func() -> String: return "Tickets, not marks. That is the whole point of a shelf.", false))
			for id: StringName in PRIZES:
				if id == &"sundry" and game.profile.wardrobe.has(id):
					continue
				var title: String = Wardrobe.OUTFITS[id].title if id == &"sundry" else Goods.title(id)
				var detail: String = Wardrobe.OUTFITS[id].detail if id == &"sundry" else Goods.ALL[id].detail
				out.append(_row(title, detail, "%d tickets" % PRIZES[id], _take_prize.bind(id), book.count(&"tickets") >= PRIZES[id]))
		&"cass":
			out.append(_row("Sit in the chair", "Seven cuts and eight colours. A new look throws off anybody with a description.", "", func() -> String:
				_take_the_chair.call_deferred(Vector3(3.6, 0.06, 5.8))
				return ""))
		&"halina":
			var price := drink_price(Counters.DRINK)
			out.append(_row("A drink", "It helps with a good deal. Not with darts.", "On the house" if price == 0 else str(price), func() -> String:
				game.counters.use.call_deferred(&"bar")
				return "", game.profile.money >= price))
			for id: StringName in Darts.RIVALS:
				var rival: Dictionary = Darts.RIVALS[id]
				var beaten := book.times_today(StringName("beat_" + id)) >= Darts.MOST_WINS
				out.append(_row("Darts against %s" % rival.name, rival.about, "Not again today" if beaten else "%d marks" % rival.stake, _start_darts.bind(id), not beaten and game.profile.money >= rival.stake))
	for one in parts:
		out.append_array(one.rows(who))
	if ShiftRound.JOBS.has(place):
		var worked := book.count(StringName("shifts_" + place))
		var idle := game.director.mission == null
		out.append(_row("Work a shift", "%s. Remember what they order, fetch it, bring it." % ShiftRound.grade(worked)[1], "Two and a half minutes" if idle else "You have a job in hand", _start_shift.bind(place), idle and not (company.call(place) as Array).is_empty()))
	for item: StringName in book.bag():
		if Goods.ALL.has(item) and not Goods.is_stolen(item) and not Goods.is_kept(item) and item != &"pick":
			out.append(_row("Give the %s" % Goods.title(item).to_lower(), Goods.ALL[item].detail, "One gift a day" if book.done_today(StringName(who + "_gift")) else "", _give.bind(who, item), not book.done_today(StringName(who + "_gift"))))
	return out


func _give(who: StringName, item: StringName) -> String:
	if not book.once_today(StringName(who + "_gift")) or not book.take(item):
		return "Keep it. You have been kind enough for one day."
	var liked := Townsfolk.likes(who, item)
	warm(who, 8 if item == &"music_box_whole" else 4 if liked else 1)
	AudioDirector.play_ui(&"cloth")
	if item == &"music_box_whole":
		return "Oh. I know this one. Somebody used to... Give me a moment, would you?"
	return Townsfolk.ALL[who].thanks if liked else "For me? That is kind. I shall find a place for it."


# ---- Third Bell Noodles ----------------------------------------------------------------------------------------------

func _sit_and_order(at: Vector3) -> void:
	_sit(&"noodles", at, 180.0, _served.bind(&"noodles", "Order from Suvi"), _talk.bind(&"suvi"))
	if is_open.call(&"noodles"):
		await get_tree().create_timer(0.7, false).timeout
		if game.player.is_seated():
			_talk(&"suvi")


func _order(id: StringName) -> String:
	var price := dearer(&"noodles", NoodleBar.price(id, book))
	if NoodleBar.refusal(id, book) != "" or not game.profile.spend(price):
		return "That one is %d, and you are short of it. The broth is cheaper, and honest." % price
	if price == 0:
		book.once_today(&"free_bowl")
	AudioDirector.play_ui(&"ui_spend")
	if id == &"bun":
		book.put(&"bun")
		return "In paper, so that it does not talk to your tools. Eat it before Thursday."
	_eat.call_deferred(id)
	return ""


## Three bells, then she eats. Someone on her feet eats at the counter.
func _eat(id: StringName) -> void:
	_busy = true
	var bells: Vector3 = (game.map.interiors[&"noodles"].door as Transform3D) * Vector3(2.0, 2.2, 6.6)
	for i in 3:
		await get_tree().create_timer(0.8, false).timeout
		AudioDirector.play_at(&"kitchen_bell", bells, 0.0, [1.12, 1.0, 0.8][i])
	var player := game.player
	if game.map.interior_at(player.global_position) == &"noodles":
		_serve_bowl(id)
		await get_tree().create_timer(2.6, false).timeout
	_busy = false
	if is_instance_valid(_bowl):
		_bowl.queue_free()
	if player.health.dead:
		return
	NoodleBar.eat(id, book, player.health)
	_feel()
	warm(&"suvi", 1, &"meal")
	Events.message.emit({&"broth": "Hot, salt and smoke. The cold goes out of your hands.", &"red": "It burns all the way down and then it is kind to you.", &"special": "You could run to the lighthouse and back. You might.", &"tea": "Your head is your own again."}[id], 4.0)


func _serve_bowl(id: StringName) -> void:
	var batch := MeshBatch.new()
	var pot := MeshBatch.tint(Color(0.86, 0.82, 0.72) if id != &"red" else Color(0.44, 0.12, 0.08), 11)
	batch.column(Transform3D.IDENTITY, 0.05, 0.105, 0.0, 0.08, 16, pot, true)
	batch.column(Transform3D.IDENTITY, 0.09, 0.092, 0.075, 0.084, 16, MeshBatch.tint({&"red": Color(0.62, 0.14, 0.05), &"tea": Color(0.66, 0.50, 0.18)}.get(id, Color(0.72, 0.52, 0.26)), 11), true)
	var mesh := ArrayMesh.new()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.3
	batch.add_to(mesh, paint)
	_bowl = MeshInstance3D.new()
	_bowl.mesh = mesh
	var door: Transform3D = game.map.interiors[&"noodles"].door
	var here := door.affine_inverse() * game.player.global_position
	_bowl.transform = door * Transform3D(Basis.IDENTITY, Vector3(clampf(here.x, -1.3, 6.2), 1.05, 6.44))
	add_child(_bowl)
	AudioDirector.play_at(&"bowl_down", _bowl.global_position)


func _look_at_ships() -> void:
	const SHIPS := ["The Low Marrick, 1902. Her bell cracked in the cold of '31 and rings a half tone flat. Suvi calls it the first bell.",
		"The Patience of Edda. She carried ice and, twice, a circus. Her bell came ashore in a crate of oranges.",
		"The Third Swell. Broken up at Keel Street, by Ines's own yard. Somebody signed the inside of the bell: T. V., 1979. Uncle Tomas never mentioned it."]
	Events.message.emit(SHIPS[book.add(&"ships") % 3 - 1], 7.0)


# ---- Sundry Arcade ---------------------------------------------------------------------------------------------------

func _play_words(_id: StringName, name: String) -> Array:
	if is_busy():
		return []
	if _plays_free():
		return [&"interact", "Play %s" % name]
	return [&"interact", "Play %s for %d marks" % [name, PLAY]] if game.profile.money >= PLAY else [&"", "%s takes %d marks" % [name, PLAY]]


func _plays_free() -> bool:
	return book.rank(&"pim") >= TownBook.FRIEND


func _pay_to_play() -> bool:
	if _plays_free():
		return true
	if not game.profile.spend(PLAY):
		return false
	AudioDirector.play_ui(&"coin")
	return true


func _play(id: StringName) -> void:
	if _pay_to_play():
		arcade.play(id, book.best(id))


func _on_game_over(id: StringName, score: int) -> void:
	var before := book.best(id)
	book.record(id, score)
	var won: int = ArcadeScreen.games[id].tickets(score) * (2 if book.rank(&"pim") >= TownBook.CLOSE else 1)
	book.add(&"tickets", won)
	warm(&"pim", 1, &"played")
	var bar: int = ArcadeScreen.games[id].TO_BEAT
	if score > bar and before <= bar:
		game.profile.earn(200)
		warm(&"pim", 4)
		game.hud.announce.call_deferred("Best on the machine", ArcadeScreen.games[id].TITLE.capitalize(), "Pim pays 200 marks and does not say a word")


func _take_prize(id: StringName) -> String:
	if book.count(&"tickets") < PRIZES[id]:
		return "Not enough on the spool yet."
	book.add(&"tickets", -PRIZES[id])
	AudioDirector.play_ui(&"ui_spend")
	if id == &"sundry":
		game.profile.wardrobe.append(id)
		return "My aunt's jacket. There are two in the world. Mira Voss keeps your things, so I sent it over."
	book.put(id)
	return "One %s. I dusted it myself. This year." % Goods.title(id).to_lower()


func _broken_today() -> int:
	return -1 if book.done_today(&"mended") else posmod(game.profile.day * 3 + 1, BROKEN.size())


func _mend_words(i: int) -> Array:
	return [&"interact", "Mend this machine for %d marks" % MENDING] if i == _broken_today() and not is_busy() and is_open.call(&"arcade") else []


func _mend() -> void:
	_busy = true
	game.player.act(&"Fixing_Kneeling", 4.6)
	for i in 4:
		AudioDirector.play_at([&"scrape_metal", &"door_locked", &"gear_shift", &"coin"][i], game.player.global_position + Vector3.UP * 0.5, -8.0)
		await get_tree().create_timer(1.15, false).timeout
	_busy = false
	if game.player.health.dead or not book.once_today(&"mended"):
		return
	book.add(&"mended_all")
	game.profile.earn(MENDING)
	AudioDirector.play_ui(&"ui_money")
	warm(&"pim", 2)
	sway_here(1)
	(part(Businesses) as Businesses).lend_a_hand(&"arcade")
	Events.message.emit(["Pim: A relay! I had the whole back off. I was in the wrong back.", "Pim: It runs? It has not run since spring. I had put a plant on it.", "Pim: You did not even swear at it. How?"][book.count(&"mended_all") % 3], 4.5)


func _penny_words() -> Array:
	if is_busy():
		return []
	return [&"interact", "Push a coin for %d marks" % PENNY] if game.profile.money >= PENNY else [&"", "The table takes %d marks" % PENNY]


## A table that keeps a tenth in the long run, and falls all at once now and then.
func _push_a_coin() -> void:
	game.profile.spend(PENNY)
	AudioDirector.play_ui(&"coin")
	var fall := penny_falls(randf())
	if fall > 0:
		game.profile.earn(fall)
		AudioDirector.play_ui(&"ui_money")
	Events.message.emit("%d marks come over the edge." % fall if fall > 0 else ["The heap leans, and stays.", "Two coins turn over and settle.", "It moves. It thinks better of it."][randi() % 3], 2.0)


static func penny_falls(roll: float) -> int:
	return 40 if roll < 0.03 else 15 if roll < 0.10 else 8 if roll < 0.36 else 0


# ---- Ostler Barbers --------------------------------------------------------------------------------------------------

## Also open to someone the constables are looking for, as long as none of them has just seen her go in.
func _chair_words() -> Array:
	if is_busy() or not is_open.call(&"barber") or game.heat.level > 0 and game.heat.unseen_for < 4.0:
		return []
	if game.player.is_seated():
		return [&"interact", "Look at the cuts"]
	return [&"interact", "Sit down, quickly" if game.heat.level > 0 else "Sit down for a cut"]


func _take_the_chair(at: Vector3) -> void:
	_sit(&"barber", at, 270.0, _chair_words, _look_at_cuts, true)
	await get_tree().create_timer(0.6, false).timeout
	if game.player.is_seated():
		_look_at_cuts()


func _look_at_cuts() -> void:
	var shop := BarberShop.new()
	shop.profile = game.profile
	shop.player = game.player
	shop.changed.connect(_on_cut)
	game.interface.shop_screen.show_shop(shop)


func _on_cut() -> void:
	AudioDirector.play_ui(&"scissors")
	game.heat.ease = EASE
	if game.heat.level > 0:
		game.heat.unseen_for += 6.0  # time goes by in the chair
	if game.heat.level > 0 or book.once_today(&"cut_said"):
		Events.message.emit("Cass: There. Whoever they were looking for just left.", 4.0)


func _read_paper(at: Vector3) -> void:
	_sit(&"barber", at, 270.0)
	Events.message.emit("The Maren Crossing: " + _headline(), 7.0)


## The town's paper, which writes about what she has done without knowing that it was her.
func _headline() -> String:
	var p := game.profile
	var out: Array[String] = ["Trust to widen the south quay. Pilots ask for whom.", "Fog on eleven days this month. The bureau calls it 'ordinary'.", "Lost: one brown dog, answers to Purser. Last seen boarding the noon ferry with confidence."]
	if p.letters.size() > 0:
		out.append("Somebody is opening the old letter boxes. %d so far. The post office denies knowing they existed." % p.letters.size())
	if p.races.values().any(func(run: Dictionary) -> bool: return run.get("place", 9) == 1):
		out.append("Residents complain about racing at night. 'And that one in front never even brakes,' says a reader.")
	if p.finished.size() >= 3:
		out.append("Break-in at the ferry terminal: nothing taken, says the Trust. Then why the new locks, says everyone else.")
	if p.finished.size() >= 8:
		out.append("Auditors at the Trust for a third day. The curtains on the top floor remain drawn.")
	if book.best(&"skerry") > Skerry.TO_BEAT:
		out.append("Record falls after nine years at the Sundry Arcade. The owner was not available, or was crying.")
	if book.count(&"shifts_noodles") + book.count(&"shifts_bar") >= 3:
		out.append("Eating out: 'The new one at the counter remembers everything,' writes our critic. 'It is unnerving.'")
	if book.count(&"arrests") > 0:
		out.append("Constabulary: a woman was booked again this week. The cell, says the sergeant, 'has her name on it, in pencil'.")
	if book.count(&"burglaries") > 0:
		out.append("Night burglary: 'They came in by the door and left by the door,' says the owner. 'It is the politeness that upsets me.'")
	if book.count(&"escapes") > 0:
		out.append("Constabulary denies that anybody has ever walked out of cell one. The cell, it adds, was being aired.")
	if book.count(&"bank_robbed") > 0:
		out.append("SKELMAR. Harrier & Lowe short by fourteen thousand. The door weighs six tons and was found politely shut. 'Whoever it was,' says Miss Lowe, 'wiped their feet.'" if book.count(&"bank_seen") == 0 else
			"SKELMAR. Woman sought after night at Harrier & Lowe. The night man describes her as 'quick'. Asked for more, he says 'very'.")
	if is_closed(&"bank") and book.count(&"bank_robbed") > 0:
		return out[-1]  # nobody talks of anything else that week
	_news += 1
	return out[(out.size() - _news) if _news <= out.size() else _news % out.size()]


# ---- the Pilot's Rest ------------------------------------------------------------------------------------------------

## A drink at Halina's: free once an evening for a close friend, and bad for the aim.
func drink_price(full: int) -> int:
	return 0 if book.rank(&"halina") >= TownBook.CLOSE and not book.done_today(&"free_drink") else full


func drank() -> void:
	if drink_price(1) == 0:
		book.once_today(&"free_drink")
	book.feel(&"tipsy", 2.5)
	warm(&"halina", 1, &"drink")


func _start_darts(rival: StringName) -> String:
	var stake: int = Darts.RIVALS[rival].stake
	if not game.profile.spend(stake):
		return "Not on credit. Not with that one."
	_open_darts.call_deferred(rival, stake)
	return ""


func _open_darts(rival: StringName, stake: int) -> void:
	for i in 6:  # the talk closes first
		await get_tree().physics_frame
	darts.play(rival, stake, Darts.sway(book.count(&"darts"), book.feels(&"tipsy")) * (Books.STEADY if Books.knows(book, &"hand") else 1.0))


func _on_darts(rival: StringName, won: bool) -> void:
	book.add(&"darts")
	if won:
		game.profile.earn(Darts.RIVALS[rival].stake * 2)
		book.mark_today(StringName("beat_" + rival))
		AudioDirector.play_ui(&"ui_money")
		if book.add(StringName("won_" + rival)) == 1:
			warm(&"halina", 2)
	Events.message.emit.call_deferred({
		&"nell": ["Nell: Fine. Best of a hundred.", "Nell: I was looking at the ferry. I was!"],
		&"dow": ["Dow: That is thirty marks and one lesson. I shall write it down.", "Dow: Come back when you can count."],
		&"wick": ["Wick: Hm. Somebody taught you. Or nobody did, which is worse.", "Wick: The board likes me. We are the same age."]}[rival][0 if won else 1], 4.0)


func _sit_at_piano() -> void:
	_sit(&"bar", Vector3(-4.2, 0.0, 9.52), 180.0, _always.bind("Play the piano"), _play_piano)
	await get_tree().create_timer(0.7, false).timeout
	if game.player.is_seated():
		_play_piano()


func _play_piano() -> void:
	piano.play(book.count(&"song") > 0)


func _on_song() -> void:
	book.add(&"song")
	warm(&"halina", 5)
	game.profile.earn(60)


## Whoever plays a while for a full room finds something in the glass on the lid.
func _on_played(notes: int) -> void:
	if notes >= 24 and is_open.call(&"bar") and book.once_today(&"glass"):
		game.profile.earn(12 + mini(notes / 4, 18))
		AudioDirector.play_ui(&"coin")
		Events.message.emit("Somebody has put coins in the glass on the lid.", 3.5)


# ---- shifts ----------------------------------------------------------------------------------------------------------

func _start_shift(place: StringName) -> String:
	begin_shift.call_deferred(place)
	return ""


func begin_shift(place: StringName) -> void:
	if shift:
		return
	shift = Shift.begin(place, game)
	shift.ended.connect(_on_shift_over)
	add_child(shift)
	Events.message.emit("%s: %s" % [Townsfolk.ALL[shift.round_.job.who].name, "Whoever lifts a hand, go and ask. They say it once." if book.count(StringName("shifts_" + place)) == 0 else "You know how it goes. Off with you."], 4.0)


func _on_shift_over(place: StringName, round_: ShiftRound, finished: bool) -> void:
	shift = null
	game.profile.earn(round_.earned)
	var who: StringName = round_.job.who
	if not finished:
		Events.message.emit("%s: Half a shift, half a thank you. %d marks." % [Townsfolk.ALL[who].name, round_.earned], 4.0)
		return
	var tally := StringName("shifts_" + place)
	var before := ShiftRound.grade(book.count(tally))
	var now := ShiftRound.grade(book.add(tally))
	game.hud.announce("%d served, %d gone away" % [round_.served, round_.lost], now[1] if now != before else "Shift done", "%s marks" % UiStyle.grouped(round_.earned))
	AudioDirector.play_ui(&"ui_mission_complete")
	warm(who, 2 if round_.lost <= 1 else 1)
	(part(Businesses) as Businesses).lend_a_hand(place)
	sway_here(1)
	_save()


## A shift behind the wheel. One at a time, and never beside another job.
func begin_drive(next: DriveShift) -> void:
	if drive or game.director.mission:
		next.free()
		return
	drive = next
	next.game = game
	next.ended.connect(_on_drive_over)
	add_child(next)


func _on_drive_over(done: DriveShift, finished: bool) -> void:
	drive = null
	if finished:
		var promoted := Careers.finish(book, done.kind)
		game.hud.announce(Careers.ALL[done.kind].title, Careers.title(book, done.kind) if promoted else "Shift done", "%s marks" % UiStyle.grouped(done.earned))
		AudioDirector.play_ui(&"ui_mission_complete")
		sway_here(1)
	else:
		var words := [done.why + "." if done.why != "" else "", "Half a shift. %d marks are yours all the same." % done.earned if done.earned > 0 else ""]
		Events.message.emit(" ".join(words).strip_edges(), 5.0)
	_save()


# ---- small helpers for the wrong side of the counter -----------------------------------------------------------------

## Opens fine work and waits until she is done with it. She stands or kneels there meanwhile, and the town goes on.
func at_work(start: Callable, clip: StringName) -> bool:
	if _busy:
		return false
	_busy = true
	game.player.occupied = true
	game.player.act(clip, 600.0)
	start.call()
	var done: bool = await work.finished
	game.player.occupied = false
	_busy = false
	if not game.player.health.dead:
		game.player.wake()
	return done


## Something that takes both hands for a few seconds. A blow interrupts it.
func hold(seconds: float, clip: StringName) -> bool:
	if _busy:
		return false
	_busy = true
	_startled = false
	game.player.occupied = true
	game.player.act(clip, seconds)
	var left := seconds
	while left > 0.0 and not _startled and not game.player.health.dead:
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
	game.player.occupied = false
	_busy = false
	if left > 0.0 and not game.player.health.dead:
		game.player.wake()
	return left <= 0.0


## Behind a dark curtain the clock goes on.
func pass_time(hours: float, meanwhile: Callable) -> void:
	_busy = true
	game.player.occupied = true
	await game.races.curtain(1.0)
	set_hour.call(fmod(game.profile.hour + hours, 24.0))
	meanwhile.call()
	for i in 30:
		await get_tree().physics_frame
	await game.races.curtain(0.0)
	game.player.occupied = false
	_busy = false


## An hour on a bunk nobody knows of. A search passes overhead.
func lie_low() -> void:
	await pass_time(1.0, func() -> void:
		if game.heat.level > 0:
			game.heat.clear()
			game.dispatch.stand_down()
		game.player.health.heal(25.0))


## By a way that is on no map, to a spot in another room.
func go_below(place: StringName, spot: Vector3) -> void:
	var door: Transform3D = game.map.interiors[place].door
	await pass_time(0.25, func() -> void:
		var at := door * (spot + Vector3.UP * 0.15)
		game.prepare_ground.call(at)
		game.player.place(Transform3D(door.basis, at))
		game.player.rig.yaw = game.player.rotation.y)


## Waits until the talk has closed, so that something else can open.
func talk_over() -> void:
	for i in 6:
		await get_tree().physics_frame


func host_of(place: StringName) -> StringName:
	return HOSTS.find_key(place) if HOSTS.find_key(place) else &""


## Shut for a reason of its own. The world asks this before it puts anyone behind the counter.
func is_closed(place: StringName) -> bool:
	return book.feels(StringName("shut_" + place))


## A room on Skelmar that is shut like that: those whose day is laid out there stay at home as well.
func is_deserted(at: Vector3) -> bool:
	return is_closed(&"bank") and game.map.interior_at(at) == &"bank"


func _district(at: Vector3) -> StringName:
	return game.map.district_at(at) if game.map else &""


func sway_here(by: int) -> void:
	book.sway(_district(game.player.global_position), by)


## A price as this district makes it for her: up to a fifth more where she is feared, a little less where she is liked.
func dearer(place: StringName, price: int) -> int:
	if price == 0 or not game.places.has(place):
		return price
	return maxi(roundi(price * clampf(1.0 - book.standing(_district(game.places[place].origin)) * 0.01, 0.92, 1.2) * (Books.ASKING if Books.knows(book, &"asking") else 1.0)), 1)


## Whatever is reported is written down at the desk and remembered in the street where it happened.
func _on_reported(kind: StringName) -> void:
	if game.director.mission == null:
		Record.add(book, kind)
		_note_look()
	book.sway(_district(game.heat.last_seen), -3 if kind == &"killing" else -1)


func _note_look() -> void:
	var worn := Wardrobe.worn(game.profile)
	if not book.knows_look(worn):
		game.hud.note("Constabulary", "They have written down: %s" % Wardrobe.OUTFITS[worn].title.to_lower())
	book.note_look(worn)


# ---- what lasts ------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	_feel()
	_hang_notice()
	_tend_lamps()
	_light_up_who_is_in()


func _feel() -> void:
	game.player.health.recovers_to = (0.8 if book.feels(&"warm") else 0.5) + (0.1 if book.feels(&"rested") else 0.0)
	game.player.vigour = VIGOUR if book.feels(&"light") else 1.0
	game.heat.ease = (EASE if book.feels(&"new_face") else 1.0) * (Record.HARDER if Record.is_known(book) else 1.0) * (Curios.HIDDEN if curios.is_hidden(game.player.global_position) or life.is_hidden(game.player.global_position) else 1.0) * (Laundry.KNOWN if _is_described() else 1.0)
	for one in parts:
		game.heat.ease *= one.ease_of_search()


## Dressed as the constables have it written down. In a job they have other things to go by.
func _is_described() -> bool:
	return game.director.mission == null and book.knows_look(Wardrobe.worn(game.profile))


## The lamps of the new rooms shine only on what is marked as standing indoors. Ines is, while she is there.
func _light_up_who_is_in() -> void:
	var room := game.map.interior_at(game.player.global_position) if game.map else &""
	if Interiors.has(room) and Interiors.spec_of(room).has("shadow_reach"):
		Interiors.light_up(game.player)
	if is_instance_valid(burglary.guard):
		Interiors.light_up(burglary.guard)
	for constable: Node in game.dispatch.constables:
		if is_instance_valid(constable):
			Interiors.light_up(constable)


func _is_dark(place: StringName) -> bool:
	return place == unlit or (not life.homes.is_hers(place) if Interiors.HOMES.has(place) else burglary.is_dark(place))


## A room that is shut keeps one night light's worth.
func _tend_lamps() -> void:
	var day: float = daylight.call()
	var camera := get_viewport().get_camera_3d()
	var eye := camera.global_position if camera else game.player.global_position
	var within := game.map.interior_at(eye) if game.map else &""  # from inside, the gloss on a floor would be missed
	for room: MeshInstance3D in get_tree().get_nodes_in_group(&"room_paint"):
		var paint: ShaderMaterial = room.material_override
		paint.set_shader_parameter("daylight", lerpf(MOONLIGHT, DAYLIGHT, day))
		var place: StringName = room.get_meta(&"room")
		var lit := _is_at(place, within) if place in Interiors.THRIFTY else place == within or eye.distance_to(room.to_global(room.get_meta(&"lamp"))) <= ACROSS
		var shader := Interiors.ROOM_PAINT if lit or day >= 0.02 and shines_in.call(room.global_basis * (room.get_meta(&"out") as Vector3)) else Interiors.ROOM_FAR
		if paint.shader != shader:
			paint.shader = shader
		if place in Interiors.THRIFTY:
			paint.set_shader_parameter("real_lamp", Interiors.REAL_LAMP if lit else NO_LAMP)
	for spot: SpotLight3D in get_tree().get_nodes_in_group(&"room_spots"):
		if spot.get_meta(&"room") in Interiors.THRIFTY:
			spot.visible = _is_at(spot.get_meta(&"room"), within)
	for fill: OmniLight3D in get_tree().get_nodes_in_group(&"room_fills"):  # seen from outside it stops at the front, or the street pays for it
		var reach: Vector2 = fill.get_meta(&"reach")
		fill.omni_range = reach.x if fill.get_meta(&"room") != within and eye.distance_to(fill.global_position) > ACROSS else reach.y
		if fill.get_meta(&"room") in Interiors.THRIFTY:  # it shines on people only, and at home there is only Ines
			fill.visible = _is_at(fill.get_meta(&"room"), within) or not Interiors.HOMES.has(fill.get_meta(&"room")) and not _is_dark(fill.get_meta(&"room"))
	for probe: ReflectionProbe in get_tree().get_nodes_in_group(&"room_probes"):
		probe.visible = probe.get_meta(&"room") == within or eye.distance_to(probe.global_position) < ACROSS
	for lamp in get_tree().get_nodes_in_group(&"room_lamps"):
		var bright: float = lamp.get_meta(&"full") * (NIGHT_LIGHT if _is_dark(lamp.get_meta(&"place")) else 1.0)
		if lamp is Light3D:
			lamp.light_energy = bright
		elif lamp is MeshInstance3D:
			((lamp as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("lamplight", bright)
		elif not is_equal_approx((lamp as ReflectionProbe).ambient_color_energy, bright):
			(lamp as ReflectionProbe).ambient_color_energy = bright


## Whether she or the camera is in a room, or she is about to step into it. Until then its real lamps are out: they would
## shine on people alone, and cost every point of the street they reach.
func _is_at(place: StringName, within: StringName) -> bool:
	if place == within:
		return true
	var room: Dictionary = game.map.interiors[place]
	var at := (room.door as Transform3D).affine_inverse() * game.player.global_position
	return absf(at.x) < room.size.x * 0.5 and at.z > -2.2 and at.z < room.size.z + 1.0 and absf(at.y) < 3.0


## Once a search has ended the constables have a new description, so that a cut is good for one escape.
func _on_heat(level: int) -> void:
	if level > 0 and not _hunted:
		_hunted = true
		if book.feels(&"new_face"):
			game.hud.note("Constabulary", "They are looking for your old hair")
	elif level == 0 and _hunted:
		_hunted = false
		book.forget(&"new_face")
		_feel()


## A card hangs on the machine that is out of order today.
func _hang_notice() -> void:
	if game.map == null or not game.map.interiors.has(&"arcade"):
		return
	var which := _broken_today()
	if _notice == null:
		_notice = Label3D.new()
		_notice.text = "OUT OF ORDER\nsorry. P."
		_notice.font = UiStyle.strong()
		_notice.font_size = 64
		_notice.pixel_size = 0.0014
		_notice.modulate = Color(0.95, 0.86, 0.62)
		_notice.outline_size = 22
		_notice.outline_modulate = Color(0.30, 0.06, 0.05)
		_notice.visibility_range_end = 25.0
		add_child(_notice)
	_notice.visible = which >= 0
	if which >= 0:
		var at: Array = BROKEN[which]
		var side := signf(at[2] - at[0])
		_notice.transform = (game.map.interiors[&"arcade"].door as Transform3D) * Transform3D(Basis(Vector3.UP, -PI * 0.5 * side), Vector3(at[2] - side * 0.42, 1.26, at[1]))


# ---- the bag, from the phone -----------------------------------------------------------------------------------------

## Eats something out of the bag. Returns what to say.
func eat_from_bag(item: StringName) -> String:
	if not Goods.is_food(item) or game.player.health.current >= game.player.health.maximum - 0.5 or not book.take(item):
		return ""
	game.player.health.heal(Goods.ALL[item].heals)
	AudioDirector.play_ui(&"cloth")
	return "Still warm in the middle."
