class_name HomeLife
extends Node3D
## Living somewhere: the furniture in Ines's homes, what she does there, the rent, and what lies below Quayle Cottage.
## Homes has the rules. The furniture hangs on the room's own mesh and shares its paint, so the lamps light it as they do the walls.

const LIVED_IN: Array[StringName] = [&"safehouse", &"landfall_home"]  # the rooms the story gives her
const MEAL := 12
const MEAL_HEALS := 25.0
const HUNGRY_AFTER := 8.0
const FRESH := 6.0
const YEAR := "1951"
const DIAL: Array[int] = [24, 51, 12]
const HOARD := 1500
const LANDING := Vector3(-0.2, 0, 10.9)  # at the foot of the ladder
const PLACES := {&"flat": "the flat", &"cottage": "Quayle Cottage"}

var town: Town
var game: Game
var screen := HomeScreen.new()

var _fitted := {}
var _stand := {}  # home -> {node, key: what it was built from}
var _drawing := {}  # home -> {task, key, parts, room}
var _trying := {}  # home -> slot -> piece she only looks at
var _day := -1
var _wait := 0.0
var _shine := StandardMaterial3D.new()
var _sure := &""  # the home she has said once she would give up

var homes: Homes:
	get: return Homes.of(game.profile)


func _ready() -> void:
	screen.life = self
	add_child(screen)
	screen.closed.connect(town._save)
	town.host.closed.connect(func() -> void: _sure = &"")
	_shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shine.vertex_color_use_as_albedo = true
	_shine.vertex_color_is_srgb = true
	_shine.albedo_color = Color(1.7, 1.7, 1.7)


func _exit_tree() -> void:
	for home: StringName in _drawing:
		WorkerThreadPool.wait_for_task_completion(_drawing[home].task)


# ---- what there is to use --------------------------------------------------------------------------------------------

func fit(rooms: Dictionary) -> void:
	for home in Interiors.HOMES:
		if rooms.has(home):
			_fit_home(home, rooms[home])
	if rooms.has(&"dovecote"):
		town._spot(&"dovecote", [0.0, 5.45, 0.0, 7.5], town._served.bind(&"dovecote", "Talk to Ansel Dovecote"), town._talk.bind(&"ansel"), 1.1)
		var half: float = rooms[&"dovecote"].size.x * 0.5
		town._spot(&"dovecote", [half - 3.0, 3.6, half - 1.5, 3.6], town._always.bind("Look at the model town"), _look_at_model)
		for i in 2:
			town._spot(&"dovecote", [-half + 0.8, 3.0 + i * 1.5, -half, 3.0 + i * 1.5], _card_words.bind(Interiors.HOMES[i]), _read_card.bind(Interiors.HOMES[i]), 0.75)
	if rooms.has(&"lighthouse"):
		town._spot(&"lighthouse", [-0.55, 6.3, -0.55, 7.1], _log_words, _read_log, 0.8)


func _fit_home(home: StringName, room: Dictionary) -> void:
	var half: float = room.size.x * 0.5
	var spec := Interiors.spec_of(home)
	var door: Transform3D = room.door
	var wide: float = 1.2 * spec.bay / 3.0
	town.doors.hang(home, door * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.16)), wide, 2.75 * spec.rise / FacadeKit.H * 0.83, Building.DOORS[1 if home == &"flat" else 2], Vector2.ZERO)
	town.fixtures.add(&"", door * Vector3(0, 0, -0.7), door * Vector3(0, 0, 1.0), _door_words.bind(home), func() -> void: pass, 1.6)
	var flat := home == &"flat"
	var back: float = spec.depth - 0.02 if flat else HomeRooms.CELLAR_Z - 0.1
	var stand := func(x: float) -> float: return -1.95 if flat else x
	town._spot(home, [stand.call(1.95), 1.3, stand.call(1.95), 0.4], _words.bind(home, "Open Dovecote's catalogue"), screen.furnish.bind(home), 0.85)
	_fit_comforts(home, half, back - 0.6, -2.15 if flat else 3.45, back - 1.2, [-0.55, back - 1.15, -0.55, back] if flat else [1.85, back - 1.15, 1.85, back])
	var bed: Array = HomePieces.SPOTS[home][&"bed"]
	town._spot(home, [-half + 1.4, bed[1] - 1.3, -half + 1.2, bed[1]], _bed_words.bind(home), _sleep.bind(home), 0.85)
	var stove: Array = HomePieces.SPOTS[home][&"stove"]
	town._spot(home, [half - 1.2, stove[1], half, stove[1]], func() -> Array: return _cook_words(home) if homes.standing(home).has(&"stove") else [], _cook, 0.95)
	if not flat:
		_fit_cellar(half, float(spec.depth) - 0.02)


## Shower, wardrobe and trunk, which every home has.
func _fit_comforts(home: StringName, half: float, shower_z: float, cupboard_x: float, cupboard_z: float, trunk: Array) -> void:
	town._spot(home, [half - 1.65, shower_z, half, shower_z], _words.bind(home, "Take a shower"), _shower, 0.85)
	town._spot(home, [cupboard_x, cupboard_z, cupboard_x, cupboard_z + 1.0], _words.bind(home, "Change clothes"), _open_wardrobe, 0.85)
	town._spot(home, trunk, _words.bind(home, "Open the trunk"), screen.open_trunk, 0.8)
	town.part(BookShop).fit_home(home, half)
	town.part(RecordShop).fit_home(home, half)


## The rooms of the story: the one on Skelmar arrives later than this node.
func _fit_lived_in() -> void:
	for home in LIVED_IN:
		if _fitted.has(home) or not game.map.interiors.has(home):
			continue
		_fitted[home] = true
		var half: float = game.map.interiors[home].size.x * 0.5
		_fit_comforts(home, half, 5.0, -1.1, 9.4, [-half + 1.15, 3.5, -half, 3.5])
		town._spot(home, [half - 1.2, 8.6, half, 8.6], _cook_words.bind(home), _cook, 0.9)


func _is_free(home: StringName) -> bool:
	return not town.is_busy() and game.director.mission == null and (not Interiors.HOMES.has(home) or homes.is_hers(home))


func _words(home: StringName, words: String) -> Array:
	return [&"interact", words] if _is_free(home) else []


func _door_words(home: StringName) -> Array:
	if not town.doors.is_locked(home):
		return []
	if homes.is_hers(home):
		return [&"", "A new lock. Dovecote Rentals wants %d marks" % homes.owed(home)] if homes.is_locked(home) else []
	if Homes.RENTS.has(home):
		return [&"", "To let. Ask at Dovecote Rentals"]
	return [&"", "For sale. Ask at Dovecote Rentals"]


# ---- what she does there ---------------------------------------------------------------------------------------------

func _bed_words(home: StringName) -> Array:
	if not _is_free(home):
		return []
	if not homes.standing(home).has(&"bed"):
		return [&"", "Bare boards. A bed would help"]
	return [&"interact", "Sleep until %s" % ("evening" if game.counters._wakes() == Counters.EVENING else "morning")]


func _sleep(home: StringName) -> void:
	town._busy = true
	await game.counters._sleep()
	town._busy = false
	town.book.feel(&"rested", homes.rest(home) + (Books.SOUND_SLEEP if Books.knows(town.book, &"sleep") else 0.0) + (town.part(RecordShop) as RecordShop).rest())
	town._feel()
	game.interface.save_game()


func _shower() -> void:
	var here := game.player.global_position
	AudioDirector.play_at(&"shower", here + Vector3.UP * 1.8)
	await town.pass_time(0.4, func() -> void:
		town.book.forget(&"tipsy")
		town.book.feel(&"fresh", FRESH))
	Events.message.emit("Salt, oil and most of the day go down the drain.", 3.5)


func _cook_words(home: StringName) -> Array:
	if not _is_free(home):
		return []
	if town.book.feels(&"fed"):
		return [&"", "Not hungry yet"]
	return [&"interact", "Cook something for %d marks" % MEAL] if game.profile.money >= MEAL else [&"", "Nothing in the cupboard, and no %d marks" % MEAL]


func _cook() -> void:
	if town.book.feels(&"fed"):
		return
	AudioDirector.play_at(&"frying", game.player.global_position + Vector3.UP)
	if not await town.hold(3.4, &"Interact") or not game.profile.spend(MEAL):
		return
	town.book.feel(&"fed", HUNGRY_AFTER)
	game.player.health.heal(MEAL_HEALS + (Books.SUPPER if Books.knows(town.book, &"supper") else 0.0))
	AudioDirector.play_ui(&"bowl_down")
	Events.message.emit(["Eggs. Two of them in one piece.", "Fish, onions, and a window opened just in time.", "Suvi would have said something. It was hot, though."][town.book.add(&"cooked") % 3], 3.5)


func _open_wardrobe() -> void:
	var shop := OwnClothes.new()
	shop.profile = game.profile
	shop.player = game.player
	shop.changed.connect(func() -> void:
		AudioDirector.play_ui(&"cloth")
		town._feel())
	game.interface.shop_screen.show_shop(shop)


## Mira Voss's list, as far as it hangs in the cupboard.
class OwnClothes extends Wardrobe:
	func title() -> String:
		return "Wardrobe"

	func over() -> String:
		return "Yours"

	func items() -> Array[Dictionary]:
		return super().filter(func(entry: Dictionary) -> bool: return entry.state != &"buy")


# ---- the rent --------------------------------------------------------------------------------------------------------

func rows() -> Array:
	var out: Array = []
	var rules := homes
	var money := game.profile.money
	for home in Interiors.HOMES:
		var name: String = Places.title(home)
		if rules.owed(home) > 0:
			out.append(Town._row("Pay what is owed", "%s. Then the key fits again." % name, str(rules.owed(home)), _pay.bind(home), money >= rules.owed(home)))
		if not rules.is_hers(home) and Homes.RENTS.has(home):
			out.append(Town._row("Rent: %s" % name, "By the week, the first one now.", "%d a week" % rules.rent(home), _take.bind(home), money >= rules.rent(home)))
		if rules.how(home) != &"own":
			out.append(Town._row("Buy: %s" % name, "Three rooms' worth of room, above the town." if home == &"flat" else "One floor, white, with a view of the lighthouse. And whatever is under it.",
				UiStyle.grouped(Homes.PRICES[home] + rules.owed(home)), _buy.bind(home), money >= Homes.PRICES[home] + rules.owed(home)))
		if rules.is_hers(home):
			out.append(Town._row("Give up: %s" % name, "The furniture is stored until you want it back.", "Brings %s" % UiStyle.grouped(rules.worth(home)) if rules.how(home) == &"own" else "", _give_up.bind(home)))
	return out


func _take(home: StringName) -> String:
	if not homes.take(home):
		return "The first week in advance. It is not mistrust, it is bookkeeping."
	AudioDirector.play_ui(&"ui_spend")
	town.warm(&"ansel", 2, &"let")
	_show_way(home)
	return "Third hole from the left, there is your key. It is bare, I am afraid. The catalogue lies by the door. I have marked it on your chart."


func _buy(home: StringName) -> String:
	if not homes.buy(home):
		return "I could hold it for you until somebody comes with the money. That is what I say to everybody."
	AudioDirector.play_ui(&"ui_spend")
	town.warm(&"ansel", 4, &"let")
	_show_way(home)
	game.hud.announce.call_deferred("The key is yours", Places.title(home), "Nobody can ask you to leave")
	return "Sign here, and here. Now it is yours, with the roof and everything the roof lets in." if home == &"flat" else \
		"Marit Quayle kept the light for forty years and lived there for all of them. There is a hatch in the floor. Nobody has the figures. I am bound to mention it."


func _pay(home: StringName) -> String:
	if not homes.pay(home):
		return "Not quite. Come back with the rest; I am not going anywhere, and nor is the lock."
	AudioDirector.play_ui(&"ui_spend")
	return "Settled. I never liked that lock anyway."


func _give_up(home: StringName) -> String:
	if _sure != home:
		_sure = home
		return "You want to hand back the key? Say it once more, then I believe you."
	_sure = &""
	var brought := maxi(homes.worth(home) - homes.owed(home), 0)
	homes.give_up(home)
	if brought > 0:
		AudioDirector.play_ui(&"ui_money")
	return "A pity. I had got used to seeing that hole empty."


func _show_way(home: StringName) -> void:
	if game.places.has(home):
		game.interface.set_waypoint(game.places[home].origin)


func _collect_rent() -> void:
	for i in 4:
		var news := homes.collect()
		if news.is_empty():
			return
		var where: String = PLACES[news[1]]
		match news[0]:
			&"paid": game.hud.note("Dovecote Rentals", "%d marks for %s" % [news[2], where])
			&"short":
				AudioDirector.play_ui(&"ui_notify")
				Events.message.emit("Ansel Dovecote: The rent for %s was due, %d marks. You have %s, and I have not said anything." % [where, news[2], "two weeks" if homes.grace() > Homes.GRACE else "a week"], 6.0)
			&"locked":
				AudioDirector.play_ui(&"ui_notify")
				Events.message.emit("Ansel Dovecote: I have had the lock of %s changed. Your things are safe behind it. %d marks, and it opens." % [where, news[2]], 6.0)


# ---- at Dovecote Rentals ---------------------------------------------------------------------------------------------

func _look_at_model() -> void:
	const SEEN := ["Port Maren in limewood, one block to a house. Somebody has painted the safehouse red. Nobody will say who.",
		"The lighthouse is a pepper mill. The white block beside it has a tiny hatch scratched into its floor.",
		"On the model the yard is still marked 'Varga & Varga'. You put a finger on it, and take it away again."]
	Events.message.emit(SEEN[town.book.add(&"model") % 3], 6.0)


func _card_words(home: StringName) -> Array:
	return [] if town.is_busy() else [&"interact", "Read the card: %s" % Places.title(home)]


func _read_card(home: StringName) -> void:
	_show_way(home)
	Events.message.emit("%s It is marked on your chart." % ("'Terraces, ground floor, 12 by 11 metres, shower, morning sun. %d a week or %s for good.'" % [homes.rent(home), UiStyle.grouped(Homes.PRICES[home])] if home == &"flat" else
		"'Quayle Cottage. White, dry, detached. Cellar said to exist. %s marks. No swaps.'" % UiStyle.grouped(Homes.PRICES[home])), 6.0)


# ---- below the cottage -----------------------------------------------------------------------------------------------

func _fit_cellar(half: float, back: float) -> void:
	var spot := func(at: Array, words: Callable, use: Callable, reach := 0.85) -> Fixtures.Fixture: return town._spot(&"cottage", at, words, use, reach)
	spot.call([2.9, 1.2, 2.9, 0.3], _words.bind(&"cottage", "Read the brass plate"), _read_plate, 0.7)
	var ways: Array[Fixtures.Fixture] = [
		spot.call([HomeRooms.HATCH.x, 6.85, HomeRooms.HATCH.x, HomeRooms.HATCH.z], _hatch_words, _use_hatch),
		spot.call([LANDING.x, LANDING.z, LANDING.x, 11.8], func() -> Array: return [] if town.is_busy() else [&"interact", "Climb up"], func() -> void: town.go_below(&"cottage", Vector3(HomeRooms.HATCH.x, 0, 6.75))),
		spot.call([-half + 1.3, back - 1.45, -half + 1.0, back], _bunk_words, _lie_low),
	]
	for one in ways:
		one.hunted = true
	spot.call([-3.1, HomeRooms.CELLAR_Z + 1.25, -3.1, HomeRooms.CELLAR_Z], func() -> Array: return [&"interact", "Open the chest"] if not town.is_busy() and town.book.count(&"hoard") == 0 else [], _open_chest)
	spot.call([2.3, back - 1.15, 2.3, back], town._always.bind("Read her last page"), _read_page)


func _read_plate() -> void:
	town.book.add(&"plate")
	Events.message.emit("'M. Quayle kept the light and this house from %s. What I set aside is below. The figures are where I wrote down everything else.'" % YEAR, 7.0)


func _log_words() -> Array:
	if town.is_busy():
		return []
	return [&"interact", "Look up %s in the logbooks" % YEAR if town.book.count(&"plate") > 0 and town.book.count(&"logbook") == 0 else "Leaf through a logbook"]


func _read_log() -> void:
	if town.book.count(&"plate") == 0:
		Events.message.emit("Forty years of wind and lamp oil, in a hand like a row of masts. One would have to know which year to look for.", 5.0)
		return
	if town.book.count(&"logbook") == 0:
		town.book.add(&"logbook")
		AudioDirector.play_ui(&"ui_notify")
	Events.message.emit("'%s, first night. Lamp turns right %d, then left %d, then right %d, and there it rests. Told nobody.' No lamp was ever built that does that." % [YEAR, DIAL[0], DIAL[1], DIAL[2]], 8.0)


func _hatch_words() -> Array:
	if town.is_busy() or game.director.mission:
		return []
	if town.book.count(&"hatch") > 0:
		return [&"interact", "Climb down"] if game.heat.level == 0 or game.heat.unseen_for > 3.0 else [&"", "They would see you go down"]
	if game.heat.level > 0 or not homes.is_hers(&"cottage"):
		return []
	return [&"interact", "Turn the dial on the hatch"] if town.book.count(&"logbook") > 0 else [&"", "A dial, packed with grease. It tells the ear nothing"]


func _use_hatch() -> void:
	if town.book.count(&"hatch") == 0:
		var dial := SafeDial.new()
		dial.numbers.assign(DIAL)
		town.work.warning = func() -> String: return ""
		if not await town.at_work(func() -> void: town.work.turn("The keeper's hatch: right %d, left %d, right %d" % DIAL, dial), &"Fixing_Kneeling"):
			return
		town.book.add(&"hatch")
		town.book.add(&"secrets")
		game.hud.announce.call_deferred("The keeper's cellar", "Quayle Cottage", "The searches end sooner down there")
	await town.go_below(&"cottage", LANDING)


## Below the hatch, where nobody looks.
func is_hidden(at: Vector3) -> bool:
	return game.map != null and game.map.interior_at(at) == &"cottage" and ((game.map.interiors[&"cottage"].door as Transform3D).affine_inverse() * at).z > HomeRooms.CELLAR_Z


func _bunk_words() -> Array:
	if town.is_busy():
		return []
	if game.heat.level == 0:
		return [&"interact", "Lie down for an hour"]
	return [&"interact", "Lie low for an hour"] if game.heat.unseen_for > 5.0 else [&"", "They are too close. Wait a moment"]


func _lie_low() -> void:
	await town.lie_low()
	Events.message.emit("The light goes round overhead. One can hear it, if one knows how to listen.", 4.0)


func _open_chest() -> void:
	if not await town.hold(1.8, &"Fixing_Kneeling") or town.book.count(&"hoard") > 0:
		return
	town.book.add(&"hoard")
	homes.give(&"cottage", &"clock_lens")
	game.profile.earn(HOARD)
	AudioDirector.play_ui(&"ui_money")
	Events.message.emit("%s marks in oilcloth, and under them the old lens, wrapped in a wedding dress. It would look well by the wall upstairs. It is in the catalogue now, for nothing." % UiStyle.grouped(HOARD), 7.0)


func _read_page() -> void:
	Events.message.emit("'They will put in a lamp that needs nobody. I have kept the glass that needed me. To whoever turns the dial: turn the light on for somebody.' M. Quayle", 8.0)
	if town.book.count(&"quayle") == 0:
		town.book.add(&"quayle")
		town.sway_here(2)


# ---- the furniture ---------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or game.map == null:
		return
	_wait = 0.4
	_fit_lived_in()
	if game.profile.day != _day and game.director.mission == null:
		_day = game.profile.day
		_collect_rent()
	for home in Interiors.HOMES:
		_look_after(home)


## What should stand there now: nothing in a home that is not hers, and for a moment whatever she only looks at.
func _wanted(home: StringName) -> Dictionary:
	var out := homes.standing(home).duplicate() if homes.is_hers(home) else {}
	out.merge(_trying.get(home, {}), true)
	return out


## Shows a piece in its place without buying it. An empty name ends that.
func try_out(home: StringName, slot: StringName, piece: StringName) -> void:
	_trying.erase(home)
	if piece != &"":
		_trying[home] = {slot: piece}
	refresh(home)


## Draws a home anew at once, while the screen is open and the game stands still.
func refresh(home: StringName) -> void:
	if _drawing.has(home):
		WorkerThreadPool.wait_for_task_completion(_drawing[home].task)
		_drawing.erase(home)
	var room := _room(home)
	if room:
		var made := {}
		_draw(home, _wanted(home), _to_mesh(home, room), made)
		_set_up(home, room, made.parts, _wanted(home))


func _room(home: StringName) -> MeshInstance3D:
	for node: MeshInstance3D in get_tree().get_nodes_in_group(&"room_paint"):
		if node.get_meta(&"room") == home and not node.is_queued_for_deletion():
			return node
	return null


func _to_mesh(home: StringName, room: MeshInstance3D) -> Transform3D:
	return room.global_transform.affine_inverse() * (game.map.interiors[home].door as Transform3D)


func _draw(home: StringName, wanted: Dictionary, to_mesh: Transform3D, into: Dictionary) -> void:
	into.parts = HomePieces.furnish_home(home, wanted, game.map.interiors[home].size.x * 0.5, float(Interiors.ROOMS[home].bay) * 1.0, to_mesh)


## On another thread, as the street goes by meanwhile.
func _look_after(home: StringName) -> void:
	if not game.map.interiors.has(home):
		return
	var room := _room(home)
	if _drawing.has(home):
		var work: Dictionary = _drawing[home]
		if not WorkerThreadPool.is_task_completed(work.task):
			return
		WorkerThreadPool.wait_for_task_completion(work.task)
		_drawing.erase(home)
		if room and is_instance_valid(work.room) and work.room == room:
			_set_up(home, room, work.made.parts, work.wanted)
		return
	if room == null:
		return
	var wanted := _wanted(home)
	var now: Dictionary = _stand.get(home, {})
	if is_instance_valid(now.get("node")) and (now.node as Node).get_parent() == room and now.wanted == wanted:
		return
	var made := {}
	_drawing[home] = {"room": room, "wanted": wanted, "made": made, "task": WorkerThreadPool.add_task(_draw.bind(home, wanted, _to_mesh(home, room), made))}


func _set_up(home: StringName, room: MeshInstance3D, parts: CityParts, wanted: Dictionary) -> void:
	var now: Dictionary = _stand.get(home, {})
	if is_instance_valid(now.get("node")):
		(now.node as Node).queue_free()
	var node := Node3D.new()
	room.add_child(node)
	for batch: Array in [[parts.lining, room.material_override], [parts.glow, _shine]]:
		if (batch[0] as MeshBatch).is_empty():
			continue
		var mesh := ArrayMesh.new()
		(batch[0] as MeshBatch).add_to(mesh, batch[1])
		var shown := MeshInstance3D.new()
		shown.mesh = mesh
		shown.layers = Interiors.LAYER
		shown.visibility_range_end = 45.0
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if batch[1] != _shine else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(shown)
	if not parts.boxes.is_empty():
		var body := StaticBody3D.new()
		body.name = "Furniture"
		body.collision_layer = 1
		body.collision_mask = 0
		for box: Array in parts.boxes:
			var shape := CollisionShape3D.new()
			shape.shape = BoxShape3D.new()
			(shape.shape as BoxShape3D).size = box[1]
			shape.transform = box[0]
			body.add_child(shape)
		node.add_child(body)
	_stand[home] = {"node": node, "wanted": wanted}
	_tint(home, room, wanted)


## The lamps take the colour of their shades.
func _tint(home: StringName, room: MeshInstance3D, wanted: Dictionary) -> void:
	var colour: Color = HomePieces.LIGHTS.get(StringName(wanted.get(&"lamp", &"")), Interiors.ROOMS[home].tint)
	var paint: ShaderMaterial = room.material_override
	paint.set_shader_parameter("lamp_colour", colour)
	paint.set_shader_parameter("fill_colour", colour)
	for lamp in get_tree().get_nodes_in_group(&"room_lamps"):
		if lamp is Light3D and lamp.get_meta(&"place") == home:
			(lamp as Light3D).light_color = colour
