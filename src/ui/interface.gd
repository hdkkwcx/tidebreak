class_name Interface
extends Node
## Joins the screens to the game: opens the map, phone and shops, steers the course, fills in the HUD and keeps the profile.

const SHOPS: Array[StringName] = [&"gun_shop", &"clothes_shop", &"garage", &"boatyard", &"landfall_garage"]
const COUNTER_REACH := 2.6
const GARAGE_REACH := 9.0  # for someone who drives up
const CAR_AT_GARAGE := 11.0
const AT_JETTY := 9.0  # for someone who comes to the yard by water

var game: Game
var course := Course.new()
var waypoint := Vector3.INF
var shake := ScreenShake.new()
var shop_screen := ShopScreen.new()
var map_screen := MapScreen.new()
var phone := Phone.new()  # phone.jobs lists side work, see Phone
var letter := LetterScreen.new()
var photo := PhotoMode.new()
## False while the title is up.
var enabled := true
## Where Ines stands to be served: the counter of a room she can enter, or else the pavement outside.
var counter_at := func(place: StringName) -> Vector3:
	var rooms: Variant = game.map.get("interiors") if game.map else null
	return rooms[place].counter.origin if rooms is Dictionary and rooms.has(place) else game.places[place] * Story.STAND

var _scan := 0.0
var _car_near: Car
var _ladder: Ladder  # within reach
var _radio_hint := 0.0
var _mission: Mission
var _rung := {}  # messages already announced
var _quiet := -8.0
var _hud_wanted := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiStyle.pad = false
	course.graph = game.graph
	course.arrived.connect(_on_arrived)
	game.hud.course = course
	shake.game = game
	add_child(shake)
	add_child(shop_screen)
	map_screen.game = game
	add_child(map_screen)
	phone.game = game
	add_child(phone)
	photo.game = game
	add_child(photo)
	letter.game = game
	add_child(letter)
	game.letters.opened.connect(func(index: int) -> void:
		AudioDirector.play_ui(&"cloth")
		letter.read(index))
	letter.closed.connect(func() -> void:
		if not phone.visible and game.director.mission == null:
			save_game())
	phone.wants_camera.connect(func() -> void:
		phone.close()
		photo.open())
	game.hud.patrols = game.dispatch.cars
	game.hud.launches = game.dispatch.launches
	game.menu.can_quit_to_title = get_tree().current_scene is PortMaren
	game.menu.quit_to_title.connect(func() -> void:
		save_game()
		game.menu.close()
		get_tree().reload_current_scene())
	game.menu.wants_phone.connect(func() -> void:
		game.menu.close()
		phone.open())
	game.menu.wants_map.connect(func() -> void:
		game.menu.close()
		map_screen.open())
	restore()
	shop_screen.closed.connect(save_game)
	game.menu.facts = func() -> Array: return [["Marks", UiStyle.grouped(game.profile.money)],
		["Story", "%d of %d" % [game.profile.finished.size(), Story.whole.size()]], ["Played", _played(game.profile.seconds_played)]]
	game.menu.hour = func() -> float: return game.profile.hour
	game.player.entered_car.connect(func(_car: Car) -> void: _radio_hint = 7.0)
	get_viewport().gui_focus_changed.connect(_on_focus)


func _exit_tree() -> void:
	UiStyle.pad = false


static func _played(seconds: float) -> String:
	return "%d h %02d min" % [int(seconds) / 3600, int(seconds) / 60 % 60]


func _on_focus(_control: Control) -> void:
	if not Screen.showing.is_empty() and Screen.showing[-1].visible:
		AudioDirector.play_ui(&"ui_move")


func _input(event: InputEvent) -> void:
	var was := UiStyle.pad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		UiStyle.pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		UiStyle.pad = false
	if was != UiStyle.pad:
		for screen in Screen.showing:
			screen.set_hints(screen.hints)


# ---- profile ---------------------------------------------------------------------------------------------------------

## Gives Ines what her profile says she has. Called at the start and after a game is loaded from the title.
func restore() -> void:
	var profile := game.profile
	var player := game.player
	profile.collect = _collect
	player.weapons.assign([Weapon.make(&"fists")])
	player.held = 0
	for id in profile.weapons:
		if id == &"fists":
			continue
		var weapon := Weapon.make(id)
		weapon.loaded = profile.weapons[id].loaded
		weapon.reserve = profile.weapons[id].reserve
		player.weapons.append(weapon)
	player.health.armour = profile.armour
	var outfit := Wardrobe.worn(profile)
	Wardrobe.hair = TownBook.of(profile).hair()
	var looks := [outfit, Wardrobe.hair]
	if looks != [&"yard", {}] or player.get_meta(&"looks", looks) != looks:
		player.dress(Wardrobe.look(outfit))
	player.set_meta(&"looks", looks)
	game.hud.money = profile.money
	game.hud._shown_money = profile.money
	clear_waypoint()


func _collect() -> void:
	var profile := game.profile
	profile.weapons.clear()
	for weapon in game.player.weapons:
		if weapon.id != &"fists":
			profile.weapons[weapon.id] = {"loaded": weapon.loaded, "reserve": weapon.reserve}
	profile.armour = game.player.health.armour
	game.delivery.note_all()
	game.moorings.note_all()
	game.helipads.note_all()
	game.jobs.note()
	for part in game.town.parts:
		part.note()


## Saves money, belongings and place. Not in the middle of a job or a chase, so neither can be escaped by quitting.
func save_game() -> bool:
	if game.player.health.dead:
		return false
	if game.heat.level == 0 and game.director.mission == null:
		game.profile.position = _where_to_wake()
	var error := game.profile.save(game.director.save_path)
	if error != OK:
		push_error("Could not save: %s" % error_string(error))
	return error == OK


## Where a saved game puts her: here, on the ground below if she flies, or on the nearest jetty if here is at sea.
func _where_to_wake() -> Vector3:
	var here := Aircraft.below(game.player)
	var craft := game.player.car as Aircraft
	if not game.player.car is Boat and not game.player.swimming and game.player.on_deck == null and not (craft and craft.over_water):
		return here
	var best := Berths.landing(Berths.YARD)
	for id in Berths.JETTIES:
		if Berths.landing(id).distance_to(here) < best.distance_to(here):
			best = Berths.landing(id)
	return best


# ---- shops -----------------------------------------------------------------------------------------------------------

## The shop Ines could be served in now, or an empty name.
func shop_here() -> StringName:
	var player := game.player
	if player.health.dead or game.heat.level > 0 or _is_job_car(player.car):
		return &""
	for place in SHOPS:
		if not game.places.has(place):
			continue
		if place == &"boatyard" and _at_yard_jetty() and not _wanted_by_story():
			return place
		var reach := GARAGE_REACH if Interiors.kind(place) == &"garage" and player.car else COUNTER_REACH
		if player.car and Interiors.kind(place) != &"garage":
			continue
		var away: float = counter_at.call(place).distance_to(player.global_position)
		if player.car:  # by car, the kerb outside will do
			away = minf(away, (game.places[place] * Story.STAND).distance_to(player.global_position))
		if away < reach and not _wanted_by_story():
			return place
	return &""


## Lying at the yard's jetty, or standing on its planks.
func _at_yard_jetty() -> bool:
	var player := game.player
	if player.car:
		return player.car is Boat and absf(player.car.speed) < 3.0 and Berths.landing(Berths.YARD).distance_to(player.global_position) < AT_JETTY * 1.8
	return player.global_position.y < Berths.DECK + 0.6 and player.is_on_floor() and Berths.landing(Berths.YARD).distance_to(player.global_position) < AT_JETTY


## A car she is bringing back for a side job is not hers to store or respray, and neither is one lent to her for a shift.
func _is_job_car(car: Car) -> bool:
	return car != null and (is_instance_valid(game.jobs._target) and car == game.jobs._target or car.has_meta(&"on_duty") or car.has_meta(DriveShift.LENT))


## Interact belongs to the story wherever a job is offered, or asks for something to be done on the spot.
func _wanted_by_story() -> bool:
	var director := game.director
	if director._failed_for >= 0.0 or not Hud.split_goal(game.hud.goal).prompts.is_empty():
		return true
	var step := director.mission.current() if director.mission else {}
	return step.get("kind", "") == "use" and step.at.distance_to(game.player.global_position) < step.radius + 1.0


func make_shop(place: StringName) -> Shop:
	var shop: Shop
	match place:
		&"gun_shop": shop = ArmsShop.new()
		&"clothes_shop": shop = Wardrobe.new()
		&"boatyard":
			var yard := BoatShop.new()
			yard.moorings = game.moorings
			yard.player = game.player
			yard.profile = game.profile
			yard.pick_first()
			shop = yard
		_:
			var garage := CarShop.new()
			garage.garage_at = game.places[place]
			garage.graph = game.graph
			garage.car = game.player.car
			var nearest := CAR_AT_GARAGE
			for node in get_tree().get_nodes_in_group("cars"):
				var at := (node as Node3D).global_position
				var away: float = minf(at.distance_to(counter_at.call(place)), at.distance_to(game.places[place] * Story.STAND))
				if garage.car == null and not node is Boat and away < nearest and not _is_job_car(node as Car) and (node as Car).driver == null and not (node as Car).engine_on:
					nearest = away
					garage.car = node
			shop = garage
	shop.profile = game.profile
	shop.player = game.player
	return shop


## Opens a screen by name, for captures and tests. map:lighthouse:0.5 sets a waypoint and the zoom first.
func show_screen(what: String) -> void:
	var parts := what.split(":")
	match parts[0]:
		"waypoint": set_waypoint(game.places[StringName(parts[1])].origin)
		"pause": game.menu.open()
		"settings", "keys":
			game.menu.open()
			game.menu.call("show_" + parts[0])
		"letters": game.profile.letters.assign(range(int(parts[1])))
		"masts":  # masts:5 lets the first five work
			game.profile.masts.assign(range(int(parts[1])))
			game.masts.refresh()
		"wear": game.player.dress(Wardrobe.look(StringName(parts[1])))
		"phone":
			phone.open()
			if parts.size() > 1:
				phone.callv("show_" + parts[1], [StringName(parts[2])] if parts.size() > 2 else [])
		"room":  # room:noodles:2:4:180 stands her in a room at x and z, turned so many degrees; room:noodles at the counter
			var door: Transform3D = game.map.interiors[StringName(parts[1])].door
			game.prepare_ground.call(door.origin)
			var spot: Transform3D = game.map.interiors[StringName(parts[1])].counter
			if parts.size() > 4:
				spot = door * Transform3D(Basis(Vector3.UP, deg_to_rad(float(parts[4]))), Vector3(float(parts[2]), 0.0, float(parts[3])))
			game.player.place(spot.translated(Vector3.UP * 0.05))
			game.player.rig.yaw = game.player.rotation.y
		"host":
			game.town._talk(StringName(parts[1]))
		"dealer": (game.town.part(CarDealer) as CarDealer).show_for_picture(parts[1])  # dealer:2 or dealer:next
		"bank": game.town.part(Bank).screen.show_page(StringName(parts[1]))  # bank:account, bank:loan or bank:box
		"court":  # court:counter, court:theft for a hearing, court:filing
			var courts := game.town.part(Courts) as Courts
			for kind: StringName in [&"theft", &"assault"]:
				Record.add(game.town.book, kind)
			match parts[1]:
				"counter": courts.screen.show_counter()
				"filing": courts.table.begin(Filing.make(courts.rng))
				_: courts.screen.hear(StringName(parts[1]))
		"market":  # market:board, market:skelmar or market:maren
			var hall := game.town.part(MarketHall) as MarketHall
			if parts[1] == "board":
				hall.screen.show_board()
			else:
				hall.screen.show_counter(StringName(parts[1]))
		"library":  # library:list, or library:keeper for one paper
			var library := game.town.part(Library) as Library
			if parts[1] == "list":
				library.screen.show_list()
			else:
				library.read(StringName(parts[1]))
		"guest":  # guest:casimir, or guest:casimir:2 after two visits; after the third nobody is there to talk to
			var guests := game.town.part(Guests) as Guests
			if parts.size() > 2:
				game.town.book.guests()[StringName(parts[1])] = {"stage": int(parts[2])}
			if not guests.is_over(StringName(parts[1])):
				guests.meet(StringName(parts[1]))
		"day": game.profile.day = int(parts[1])
		"arcade": game.town.arcade.play(StringName(parts[1]), 640)
		"darts": game.town.darts.play(StringName(parts[1]), 30, 0.1)
		"piano": game.town.piano.play(false)
		"tide":  # the card table: dealt, after the change, or at the end of a hand
			var cards := (game.town.part(BasaltRoom) as BasaltRoom).screen
			cards.play(60)
			cards.table.rng.seed = 5
			cards.table.deal(60)
			for i in ["dealt", "change", "show"].find(parts[1]) if parts.size() > 1 else 0:
				cards.choose([3, 1][i])
		"business", "ledger", "offer":  # business:laundry makes it hers, ledger:laundry opens the books, ledger:laundry:staff or :question a page of them
			var own := game.town.part(Businesses) as Businesses
			var trade := own.trade(StringName(parts[1]))
			if parts[0] == "offer":
				own.screen.show_offer(trade.place)
				return
			if not trade.is_hers():
				game.town.book.grow(trade.what.who, 40)
				game.profile.earn(trade.what.price)
				trade.buy()
				trade.hire(trade.what.staff.keys()[2])
				trade.page().merge({"till": trade.what.price * 0.06, "open": 30.0, "ask": 1, "stock": 1.7, "visit": game.profile.day - 2}, true)
			if parts[0] == "ledger":
				own.screen.show_ledger(trade.place)
				if parts.size() > 2:
					own.screen.call("_show_" + parts[2])
		"evening": (game.town.part(Evenings) as Evenings).visit(StringName(parts[1]), int(parts[2]) if parts.size() > 2 else 0)
		"evening_talk":
			var out := game.town.part(Evenings) as Evenings
			var friend: Pedestrian = out.people[StringName(parts[1])]
			out._talk(friend.get_meta(&"place"), friend.get_meta(&"seat"))
		"evening_seat":
			var beside: Pedestrian = (game.town.part(Evenings) as Evenings).people[StringName(parts[1])]
			(game.town.part(Evenings) as Evenings).sit_beside(beside.get_meta(&"place"), beside.get_meta(&"seat"))
		"barber":
			var barber := BarberShop.new()
			barber.profile = game.profile
			barber.player = game.player
			shop_screen.show_shop(barber)
			if parts.size() > 1:
				shop_screen._preview(StringName(parts[1]))
		"shift": game.town.begin_shift(StringName(parts[1]))
		"cab":  # cab:ride or cab:back, as if she had driven that far
			(game.town.part(CabOffice) as CabOffice).show_part(StringName(parts[1]) if parts.size() > 1 else &"pick")
		"parcels": (game.town.part(ParcelDesk) as ParcelDesk).show_round()
		"work":  # work:lock, work:dial, work:wires or work:clock
			var work := game.town.work
			var fixed := RandomNumberGenerator.new()
			fixed.seed = 5
			match parts[1]:
				"lock":
					work.pick("Vesper Jewellers, the street door", PinLock.make(3, fixed))
					work.pins.at = 2
					work.pins.lift = work.pins.pins[2] - 0.05
				"dial": work.turn("Vesper's safe", SafeDial.make(fixed))
				"wires": work.cut("Alarm. Fitter's note:", AlarmBox.make(fixed))
				"clock": work.set_clock("Tall clock, maker unknown", 3.2, Curios.WANTED)
		"goods": game.town.book.put(StringName(parts[1]), int(parts[2]) if parts.size() > 2 else 1)
		"hour": game.town.set_hour.call(float(parts[1]))
		"cabinet": game.town.curios._swing_it()
		"break_in":
			game.town.doors.forced[StringName(parts[1])] = true
			game.town.burglary._begin(StringName(parts[1]))
		"jail":
			Record.add(game.town.book, &"burglary")
			Record.add(game.town.book, &"assault")
			game.town.jail.take_in()
		"home":  # home:flat gives it to her bare, home:flat:2 with the third piece of every kind, or the last there is
			var rules := game.town.life.homes
			game.town.book.home(StringName(parts[1])).clear()
			game.town.book.home(StringName(parts[1])).how = &"own"
			for kind: StringName in (HomePieces.SPOTS[StringName(parts[1])] if parts.size() > 2 else {}):
				var pieces := HomePieces.of_kind(kind)
				var piece := pieces[mini(int(parts[2]), pieces.size() - 1)]
				rules.give(StringName(parts[1]), piece)
				rules.put(StringName(parts[1]), kind, piece)
		"furnish":  # furnish:flat:bed
			game.town.life.screen.furnish(StringName(parts[1]))
			if parts.size() > 2:
				game.town.life.screen._show_pieces(StringName(parts[2]))
		"trunk": game.town.life.screen.open_trunk()
		"photo": photo.open()
		"letter":  # letter:7 opens one to read, letter:7:box stands her before the box
			var index := int(parts[1]) - 1
			if parts.size() < 3:
				game.profile.letters.assign(range(index + 1))
				letter.read(index)
				return
			var box := game.letters._place(index)
			game.prepare_ground.call(box.origin)
			game.player.place(box * Transform3D(Basis(Vector3.UP, PI - 0.5), Vector3(-0.7, 0.2, -1.9)))
			game.player.rig.yaw = game.player.rotation.y
		"race":  # race:quay_dash:sports puts her on the grid, race:quay_dash only at the start line
			var id := StringName(parts[1])
			var start := game.races.line_of(id).start
			game.prepare_ground.call(start.origin)
			if parts.size() < 3:
				game.player.place(start * Transform3D(Basis.IDENTITY, Vector3(3.0, 0.3, 6.0)))
				return
			var car := Car.create(StringName(parts[2]))
			car.transform = start.translated(Vector3.UP * (0.3 if not car is Boat else -0.4))
			game.add_child(car)
			game.player.enter_car(car)
			game.player.rig.yaw = car.rotation.y
			if parts.size() < 4:
				game.races.enter.call_deferred(id)
		"own":  # own:coupe leaves a car in the garage, own:auk a boat at the yard
			if CarSpec.BOATS.has(StringName(parts[1])):
				game.profile.boats.append({"type": StringName(parts[1]), "paint": CarSpec.named(StringName(parts[1])).paints[game.profile.boats.size()], "health": 0.92})
				game.moorings.bring_round(game.profile.boats[-1])
				return
			if StringName(parts[1]) in AircraftSpec.KINDS + AircraftSpec.WINGED:
				game.helipads.keep_new(StringName(parts[1]), StringName(parts[2]) if parts.size() > 2 else Livery.PLAIN)  # own:dipper:wasp for its paint
				return
			game.profile.garage.append({"type": StringName(parts[1]), "paint": CarSpec.named(StringName(parts[1])).paints[0], "health": 0.92, "tyres": &"cobble"})
		"done": game.profile.finish(StoryThree.ORDER[-1])  # the story is over, and Sollen has its open days
		"fly":  # fly:whinchat:80 puts her at its controls so many metres up, under way
			game.profile.finish(Story.ORDER[-1])  # or the wind over the closed bridge has it
			var plane := Car.create(StringName(parts[1])) as Aircraft
			plane.transform = Transform3D(Basis(Vector3.UP, game.player.rig.yaw), game.player.global_position + Vector3.UP * float(parts[2]))
			game.add_child(plane)
			game.player.enter_car(plane)
			plane.spool = 1.0
			if parts.size() > 3:  # fly:dipper:60:armed
				plane.fit({"paint": plane.paint, "fittings": {CraftArms.SLOT: CraftArms.FITTED}, "rounds": CraftArms.ROUNDS, "rockets": CraftArms.ROCKETS})
			if plane is Aeroplane:
				(plane as Aeroplane).power = 0.8
				plane.linear_velocity = -plane.global_basis.z * plane.flight().top_speed * 0.75
		"launch": (game.player.car as Aircraft).launches = true  # after fly:dipper:60:armed
		"hangar":  # hangar:dipper:lifeboat puts one into the hangar on Long Acre, the first of them before its doors; hangar alone opens its page
			if parts.size() < 2:
				shop_screen.show_shop(game.helipads.shop_for(game.helipads.hangar.outside(), Helipads.HANGAR))
				return
			if not game.helipads.is_hers(Helipads.HANGAR):
				game.profile.pads.append(Helipads.HANGAR)
			var parked := {"type": StringName(parts[1]), "health": 0.9, "pad": Helipads.HANGAR, "outside": game.helipads.entry_on(Helipads.HANGAR).is_empty()}
			Livery.note(parked, StringName(parts[2]) if parts.size() > 2 else Livery.PLAIN)
			if parts.size() > 3:  # hangar:dipper:wasp:armed
				parked.fittings[CraftArms.SLOT] = CraftArms.FITTED
				parked.merge({"rounds": CraftArms.ROUNDS, "rockets": CraftArms.ROCKETS})
			game.profile.hangar.append(parked)
		"aircraft":  # aircraft:lifeboat, after own:dipper, opens the paint page for the last of hers at that scheme
			var kept := game.profile.hangar[-1]
			shop_screen.show_shop(game.helipads.shop_for(kept), &"paint")
			if parts.size() > 1:
				shop_screen._list(StringName(parts[1]))
		"deliver":  # has the first of them driven to her
			print("Delivery: ", game.delivery.order(game.profile.garage[0]))
		"hire":  # hire:rocket_truck has it driven to her
			game.profile.earn(CarDelivery.CALL_PRICE)
			print("Hire: ", game.delivery.call_out(StringName(parts[1])))
		"job":  # job:dead_reckoning:3 stands her at that step
			game.director.save_path = "user://capture.save"
			game.director.start(StringName(parts[1]))
			game.director.mission.begin(int(parts[2]))
			var step := game.director.mission.current()
			game.prepare_ground.call(step.at)
			game.player.place(Transform3D(game.player.global_basis, step.at + Vector3.UP * 0.1))
		"map":
			if parts.size() > 1:
				set_waypoint(game.places[StringName(parts[1])].origin)
			map_screen.open()
			map_screen._zoom = float(parts[2]) if parts.size() > 2 else map_screen._zoom
		"shop":
			open_shop(StringName(parts[1]))
			if parts.size() > 2:
				shop_screen._list(StringName(parts[2]))
			if parts.size() > 2 and parts[2] == "tuning":  # a page, not a row
				shop_screen._to_group(&"tuning")
		_: push_error("No screen called " + what)


func open_shop(place: StringName) -> void:
	if game.player.car:
		game.player.car.linear_velocity = Vector3.ZERO
	shop_screen.show_shop(make_shop(place))


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or not Screen.showing.is_empty():
		return
	if event.is_action_pressed("map"):
		get_viewport().set_input_as_handled()
		AudioDirector.play_ui(&"ui_open")
		map_screen.open()
	elif event.is_action_pressed("phone") and game.director._failed_for < 0.0:  # after a failure this button gives up the job
		get_viewport().set_input_as_handled()
		AudioDirector.play_ui(&"ui_open")
		phone.open()
	elif event.is_action_pressed("interact"):
		var place := shop_here()
		if place != &"":
			get_viewport().set_input_as_handled()
			AudioDirector.play_ui(&"ui_open")
			open_shop(place)
			return
		var race := game.races.offered()
		if race != &"" and game.races.refusal(race) == "":
			get_viewport().set_input_as_handled()
			game.races.enter(race)
			return
		var counter := game.counters.offered()
		if counter != &"":
			get_viewport().set_input_as_handled()
			game.counters.use(counter)
			return
		var box := game.letters.offered()
		if box >= 0:
			get_viewport().set_input_as_handled()
			game.letters.open(box)
			return
		var mast := game.masts.offered()
		if mast >= 0:
			get_viewport().set_input_as_handled()
			game.masts.switch_on(mast)
			return
		if game.buses and game.buses.seat_offered() >= 0:
			get_viewport().set_input_as_handled()
			game.buses.sit_down()
			return
		if game.yard and game.yard.offered() != &"":
			get_viewport().set_input_as_handled()
			game.yard.use()
			return
		if _ladder:
			get_viewport().set_input_as_handled()
			game.player.take_ladder(_ladder)
			_ladder = null


# ---- waypoint --------------------------------------------------------------------------------------------------------

## Marks a place to go to and plots a course there along the roads.
func set_waypoint(at: Vector3) -> void:
	waypoint = at
	AudioDirector.play_ui(&"ui_waypoint")
	_steer()


func clear_waypoint() -> void:
	waypoint = Vector3.INF
	_steer()


## The course leads to the waypoint if there is one, and otherwise to the objective.
func _steer() -> void:
	game.hud.waypoint = waypoint
	var way := game.races.way_ahead()
	if not way.is_empty():
		if not course.is_set() or course.target != way[-1]:
			course.tint = UiStyle.TEAL
			course.follow(way)
		return
	var wanted := waypoint
	if not wanted.is_finite() and Hud.split_goal(game.hud.goal).text != "":
		wanted = game.hud.goal_at
	if not wanted.is_finite():
		if course.is_set():
			course.clear()
	elif not course.is_set() or course.target.distance_to(wanted) > 12.0:
		if Course._flat(wanted, game.player.global_position) > Course.ARRIVAL:
			course.tint = UiStyle.BUFF if waypoint.is_finite() else UiStyle.TEAL
			course.set_target(wanted, game.player.global_position)
		elif waypoint.is_finite():
			_on_arrived()


func _on_arrived() -> void:
	if waypoint.is_finite():
		waypoint = Vector3.INF
		game.hud.waypoint = waypoint
		game.hud.note("Waypoint", "You have arrived")
		AudioDirector.play_ui(&"ui_notify")


# ---- each frame ------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var hidden := not enabled or Screen.showing.any(func(screen: Screen) -> bool: return screen.hides_hud)
	game.hud.visible = _hud_wanted and not hidden
	if get_tree().paused:
		return
	var hud := game.hud
	hud.hour = game.profile.hour
	hud.delivery = game.delivery.coming
	hud.kicker = game.director.mission.title if game.director.mission else ""
	_follow_mission()
	_steer()
	course.advance(delta, game.player.global_position)
	_radio_hint -= delta
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.15
		hud.finds = game.letters.near()
		hud.masts = game.masts.near(false)
		hud.masts_lit = game.masts.near(true)
		_ladder = Ladder.near(game.player.global_position) if game.player.car == null and game.player.ladder == null and not game.player.health.dead else null
		_car_near = game.player.nearest_car() if game.player.car == null and not game.player.health.dead else null
	hud.prompts.clear()
	_prompt(hud)
	_ring(delta)


## Tells her about messages as they arrive, once things have gone quiet.
func _ring(delta: float) -> void:
	_quiet = 0.0 if game.hud._card_left > 0.0 or game.heat.level > 0 or game.director.mission else _quiet + delta
	if _quiet < 4.0:
		return
	for entry in Messages.unread(game.profile):
		if not _rung.has(entry.id):
			_rung[entry.id] = true
			_quiet = -4.0
			game.hud.note("Message from %s" % Messages.CONTACTS[entry.with].name, entry.lines[0][1])
			AudioDirector.play_ui(&"ui_notify")
			return


func _prompt(hud: Hud) -> void:
	var shop := shop_here()
	if shop != &"":
		hud.prompts.append([&"interact", "Shop at %s" % Places.title(shop) if Interiors.kind(shop) not in [&"garage", &"boatyard"] else Places.title(shop)])
	var race := game.races.offered() if shop == &"" else &""
	if race != &"":
		var why := game.races.refusal(race)
		var title: String = Races.course(race).title
		if why == "":
			hud.prompts.append([&"interact", "Race the %s for %s marks" % [title.trim_prefix("The "), UiStyle.grouped(Races.course(race).fee)]])
		else:
			hud.prompts.append([&"", "%s: %s" % [title, why.left(1).to_lower() + why.substr(1)]])
	if game.player.is_seated():
		hud.prompts.append([&"jump", "Get up"])
	elif game.buses and game.buses.seat_offered() >= 0:
		hud.prompts.append([&"interact", "Sit down"])
	var counter := game.counters.offered()
	if counter != &"":
		hud.prompts.append(game.counters.prompt(counter))
	var hitch: Array = game.yard.words() if game.yard and shop == &"" and race == &"" and counter == &"" else []
	if not hitch.is_empty():
		hud.prompts.append(hitch)
	if game.fleet:
		hud.prompts.append_array(game.fleet.words())
	if game.letters.offered() >= 0:
		hud.prompts.append([&"interact", "Open the old letter box"])
	if game.masts.offered() >= 0:
		hud.prompts.append([&"interact", "Throw the switch"])
	elif _ladder:
		hud.prompts.append([&"interact", "Climb down" if _ladder.from_top(game.player.global_position) else "Climb the ladder"])
	if game.player.cover and not game.player.aiming:
		hud.prompts.append([&"cover", "Leave cover"])
	elif is_instance_valid(_car_near) and game.player.car == null:
		hud.prompts.append([&"enter_vehicle", "Get on" if _car_near is Bike else "Take the wheel" if _car_near is Trawler else "Get aboard" if _car_near is Boat or _car_near is Aircraft else "Get in"])
	elif game.player.car is Aircraft and _flight_hint(game.player.car as Aircraft) != []:
		hud.prompts.append(_flight_hint(game.player.car as Aircraft))
	elif game.player.car and _radio_hint > 0.0:
		hud.prompts.append([&"radio_next", "Radio"])
	if game.player.nozzle:
		hud.prompts.append([&"aim", "Aim"])
		hud.prompts.append([&"fire", "Water"])
	if not game.director.guards.is_empty() and game.player.car == null and game.player.weapon().is_melee():
		hud.prompts.append([&"fire", "Swing"])


## The one thing a pilot needs to know next, as long as it is on the ground or about to be.
func _flight_hint(craft: Aircraft) -> Array:
	if craft.wrecked or craft.flooded > 1.0:
		return []
	var plane := craft as Aeroplane
	if plane == null:
		if craft.arms and craft.is_airborne() and _radio_hint > 0.0:
			return [&"craft_rocket", "Rocket"]
		return [&"fly_rise", "Up"] if craft.grounded_wheels > 0 and craft.is_ready() and _radio_hint > 0.0 else []
	if plane.stalled:
		return [&"fly_sink", "Nose down"]
	if plane.grounded_wheels > 0:
		if plane.speed > plane.flight().stall * 1.08 and plane.power > 0.5:
			return [&"fly_rise", "Lift off"]
		if plane.power < 0.05:
			return [&"move_back", "Brake"] if plane.speed > 6.0 else [&"move_forward", "Engine up"]
		return []
	if plane.power < 0.3 and plane.near_stall > 0.5:
		return [&"move_forward", "Engine up"]
	if plane.clearance < 40.0 and plane.power > 0.1 and plane.rise < 0.0:
		return [&"move_back", "Engine down"]
	return []


## Announces the end of a mission, which otherwise only shows as money.
func _follow_mission() -> void:
	if game.director.mission == _mission:
		return
	_mission = game.director.mission
	if _mission:
		var title := _mission.title
		var done := _mission
		_mission.succeeded.connect(func(_id: StringName, reward: int) -> void:
			game.hud.announce.callv(done.get_meta(&"closing", ["Job done", title, "%s marks" % UiStyle.grouped(reward)])))
