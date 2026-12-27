class_name Happenings
extends TownPart
## Now and then something happens where she is: the lamps go out, two people fight, an inspector writes, a child has lost its
## people, a gentleman makes an offer. One at a time and one a day at most, and never while she has something else in hand.

const DAYS := 0.55  # share of days on which anything happens at all
const SETTLE := 4.0  # seconds she has to be inside first
const DARK_FOR := 100.0  # seconds until the lamps come back without her
const KINDS: Array[StringName] = [&"power", &"brawl", &"inspector", &"child", &"offer"]
## Where each can happen, and where it is in the room: [x, z, looking at x, z]. Whoever it is about stands at the second point.
const SPOTS := {
	&"power": {&"noodles": [-5.4, 9.5, -6.5, 9.5], &"arcade": [9.9, 12.8, 10.9, 12.8], &"laundry": [5.0, 8.3, 5.85, 8.3], &"vinyl": [5.1, 8.4, 5.8, 8.4], &"books": [-6.7, 7.8, -7.55, 7.8], &"barber": [-4.5, 7.4, -5.3, 7.4], &"cinema": [11.0, 5.4, 11.9, 5.4]},
	&"brawl": {&"bar": [-0.2, 3.0, -1.7, 3.0], &"arcade": [1.0, 5.2, 2.5, 5.2]},
	&"inspector": {&"noodles": [-1.4, 3.4, -2.8, 3.4], &"laundry": [-1.4, 5.3, -2.8, 5.3], &"books": [0.4, 3.0, 1.8, 3.0], &"barber": [0.2, 2.6, -1.3, 2.6], &"arcade": [1.0, 5.2, 2.5, 5.2], &"vinyl": [0.6, 5.0, 2.0, 5.0]},
	&"child": {&"arcade": [-5.2, 8.6, -6.2, 7.3], &"cinema": [4.0, 14.3, 4.0, 13.2], &"books": [2.0, 10.4, 2.0, 9.4], &"vinyl": [-2.75, 6.1, -2.75, 4.9], &"laundry": [-2.2, 7.6, -2.2, 8.6]},
	&"offer": {&"penrose": [-1.0, 4.0, 0.4, 4.0], &"vesper": [-1.0, 4.6, 0.5, 4.6], &"dovecote": [-1.0, 3.0, -2.4, 3.0], &"noodles": [-1.4, 3.4, -2.8, 3.4], &"vinyl": [0.6, 5.0, 2.0, 5.0], &"books": [0.4, 3.0, 1.8, 3.0]},
}
const HIDES := {&"arcade": "behind the machines", &"cinema": "under the last row", &"books": "between two shelves", &"vinyl": "under the bins", &"laundry": "among the baskets"}
## What the child says of where it came from, by the place that is meant.
const CLUES := {
	&"laundry": "Auntie went where it goes round and round and smells of Sunday.",
	&"barber": "Grandad is where there are five kinds of scissors and nobody may wriggle.",
	&"noodles": "It goes ding, and ding, and ding, and then you eat. My dad is there.",
	&"vinyl": "My brother is in the shop with the black plates. You may not lick them.",
	&"police_station": "Mum is talking to the man with the very short pencil.",
	&"dovecote": "It is the shop with holes in the wall. I counted up to forty and then I got lost.",
}
const DRINKS := 20
const TEA := 30
const BRIBE := 150
const FIXED := 40

var ask := AskScreen.new()
var kind := &""
var place := &""

var _here := &""
var _inside := 0.0
var _left := 0.0
var _wait := 0.0
var _beat := 0.0
var _people: Array[Pedestrian] = []
var _fixture: Fixtures.Fixture
var _box: MeshInstance3D
var _wrong := 0
var _meant := &""


func _ready() -> void:
	add_child(ask)


static func is_due(day: int) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([day, "happenings"])
	return rng.randf() < DAYS


## The next in turn that suits a room, or an empty name.
static func suited(room: StringName, had: int) -> StringName:
	for i in KINDS.size():
		var one := KINDS[(had + i) % KINDS.size()]
		if SPOTS[one].has(room):
			return one
	return &""


func is_free() -> bool:
	return kind == &"" and game.director.mission == null and game.races.running == &"" and town.drive == null and game.heat.level == 0 and not game.player.health.dead \
		and game.player.car == null and not game.player.is_seated() and not town.is_busy() and Screen.showing.is_empty() and not town.jail.is_held()


func _physics_process(delta: float) -> void:
	if game.map == null:
		return
	if kind == &"brawl":
		_trade_blows(delta)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	var room := game.map.interior_at(game.player.global_position)
	if kind != &"":
		_left -= 0.5
		if game.director.mission or game.heat.level > 0 or room != place and game.player.global_position.distance_to(_fixture.at) > 26.0:
			end()
		elif kind == &"power" and _left <= 0.0:
			Events.message.emit("The lamps come back by themselves. The wiring has thought it over.", 4.0)
			end()
		return
	_inside = _inside + 0.5 if room == _here and room != &"" else 0.0
	_here = room
	if _inside < SETTLE or town.book.done_today(&"happening") or not is_due(game.profile.day) or not is_free() or not town.is_open.call(room):
		return
	var next := suited(room, town.book.count(&"happenings"))
	if next != &"":
		begin(next, room)


func begin(what: StringName, room: StringName) -> void:
	kind = what
	place = room
	_wrong = 0
	_left = DARK_FOR
	town.book.once_today(&"happening")
	town.book.add(&"happenings")
	var at: Array = SPOTS[kind][place]
	match kind:
		&"power":
			_fixture = town._spot(place, at, town._always.bind("Look at the fuse box"), _mend_fuse, 0.8)
			_hang_box(at)
			town.unlit = place
			town._tend_lamps()
			AudioDirector.play_at(&"cabinet_slide", _fixture.toward + Vector3.UP * 1.5)
			Events.message.emit("The lamps go out. Somebody in the dark says: 'Ah.'", 4.0)
		&"brawl":
			_fixture = town._spot(place, at, town._always.bind("Step up to them"), _stop_brawl, 1.1)
			var way := signf(at[2] - at[0])
			_stand(Vector3(at[2], 0, at[3] - 0.55), 0.0 + 180.0, &"dockworker", 311)
			_stand(Vector3(at[2] + 0.1 * way, 0, at[3] + 0.55), 0.0, &"civilian", 312)
			Events.message.emit("'Say that again!' Somebody says it again.", 4.0)
		&"inspector":
			_fixture = town._spot(place, at, town._always.bind("Ask what he is writing"), _meet_inspector, 1.1)
			_face(at, &"office", 321)
			Events.message.emit("A man from the Harbour Office draws a finger along a shelf, looks at it, and writes.", 5.0)
		&"child":
			var all := CLUES.keys().filter(func(one: StringName) -> bool: return one != place)
			_meant = all[posmod(hash([game.profile.day, place]), all.size())]
			_fixture = town._spot(place, at, town._always.bind("Look " + HIDES[place]), _ask_child, 0.9)
			Events.message.emit("Somebody very small is sniffing %s." % HIDES[place], 5.0)
		&"offer":
			_fixture = town._spot(place, at, town._always.bind("Hear what the gentleman wants"), _hear_offer, 1.1)
			_face(at, &"lawyer", 331)
			Events.message.emit("A gentleman in a very good coat has been waiting for you, not for the shop.", 5.0)


func end() -> void:
	if kind == &"":
		return
	kind = &""
	town.fixtures.all.erase(_fixture)
	town.unlit = &""
	if is_instance_valid(_box):
		_box.queue_free()
	for one in _people:
		if is_instance_valid(one):
			_send_off(one)
	_people.clear()


## They finish what they were doing, and are gone once she looks elsewhere or has gone.
func _send_off(one: Pedestrian) -> void:
	one.pose = &"Idle"
	var tree := get_tree()
	for i in 240:
		await tree.create_timer(0.5, false).timeout
		if not is_instance_valid(one):
			return
		var camera := one.get_viewport().get_camera_3d()
		if camera == null or one.global_position.distance_to(camera.global_position) > 26.0 or not camera.is_position_in_frustum(one.global_position + Vector3.UP):
			break
	one.queue_free()


# ---- people --------------------------------------------------------------------------------------------------------------

func _face(at: Array, role: StringName, look: int) -> void:
	var way := Vector2(at[0] - at[2], at[1] - at[3])
	_stand(Vector3(at[2], 0, at[3]), rad_to_deg(atan2(-way.x, -way.y)), role, look)
	_people[0].pose = &"Idle_FoldArms"


func _stand(at: Vector3, turn: float, role: StringName, look: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = look
	var person := Pedestrian.new()
	person.rng.seed = look
	person.pose = &"Idle"
	person.model = CharacterModel.create(CharacterModel.random_look(rng, role))
	person.transform = (game.map.interiors[place].door as Transform3D) * Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at)
	game.add_child(person)
	Interiors.light_up(person)
	_people.append(person)


func _trade_blows(delta: float) -> void:
	_beat -= delta
	if _beat > 0.0 or _people.size() < 2 or not _people.all(func(one: Variant) -> bool: return is_instance_valid(one) and one.pose != &""):  # a pose goes when somebody runs
		return
	_beat = 0.9
	var turn := town.book.add(&"blows") % 2
	_people[turn].pose = &"Punch_Jab" if _people[turn].pose != &"Punch_Jab" else &"Punch_Cross"
	_people[1 - turn].pose = &"Hit_Chest" if _people[1 - turn].pose != &"Hit_Chest" else &"Hit_Head"
	AudioDirector.play_at(&"cloth", _people[turn].global_position + Vector3.UP * 1.3)


func _hang_box(at: Array) -> void:
	var made := MeshBatch.new()
	made.box(Transform3D.IDENTITY, Vector3(-0.2, 1.3, 0.0), Vector3(0.2, 1.85, 0.11), MeshBatch.tint(Color(0.42, 0.44, 0.43), 11))
	made.box(Transform3D.IDENTITY, Vector3(-0.15, 1.36, 0.11), Vector3(0.15, 1.79, 0.12), MeshBatch.tint(Color(0.14, 0.14, 0.15), 11))
	for i in 4:
		made.box(Transform3D.IDENTITY, Vector3(-0.11 + i * 0.06, 1.5, 0.12), Vector3(-0.08 + i * 0.06, 1.66, 0.15), MeshBatch.tint(Color(0.82, 0.78, 0.68), 11))
	_box = RecordShop._shown(made, 30.0)
	add_child(_box)
	var way := signf(at[0] - at[2])
	_box.global_transform = (game.map.interiors[place].door as Transform3D) * Transform3D(Basis(Vector3.UP, PI * 0.5 * way), Vector3(at[2], 0, at[3]))


func host() -> StringName:
	return Town.HOSTS.find_key(place)


func _host_name() -> String:
	return Townsfolk.ALL[host()].name


func _done(warmth: int) -> void:
	if warmth > 0:
		town.warm(host(), warmth)
	elif warmth < 0:
		town.book.grow(host(), warmth)
	end()
	town._save()


# ---- the five of them -------------------------------------------------------------------------------------------------------

## Five wires as at an alarm, and the note says which of them has burnt through.
func _mend_fuse() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([game.profile.day, place, _wrong])
	var box := AlarmBox.make(rng)
	if box.right > 0:
		box.note = "The one that has burnt through sits to the right of the %s one. The rest are live." % box.name_of(box.right - 1)
	else:
		box.note = "The one that has burnt through sits to the left of the %s one. The rest are live." % box.name_of(1)
	var done: bool = await town.at_work(func() -> void: town.work.cut("Fuse box. Inside the lid somebody has written:", box), &"Interact")
	if kind != &"power":
		return
	if not done:
		_wrong += 1
		return
	game.profile.earn(FIXED)
	Events.message.emit("%s: There is light! I had already begun to count the candles. Here, for the wire." % _host_name(), 4.5)
	_done(3)


func _stop_brawl() -> void:
	ask.put_to_her("A difference of opinion", Places.title(place), "Two men are hitting each other, not very well, about a boat that one of them sold to the other in spring. %s has begun to put the glasses away." % _host_name(), [
		{"words": "Step between them", "detail": "One of them will be late to notice.", "act": func() -> String:
			var info := DamageInfo.new()
			info.amount = 12.0
			game.player.health.take_damage(info)
			_done(4)
			return "The one with the cap notices late. He is so sorry that he forgets what it was about. They put the table back together."},
		{"words": "Buy them both a drink", "right": "%d marks" % DRINKS, "live": game.profile.money >= DRINKS, "act": func() -> String:
			game.profile.spend(DRINKS)
			_done(3)
			return "Two glasses arrive between them. One cannot hit anybody with a full glass. It turns out that the boat only leaks when it is in the water."},
		{"words": "Put %d marks on the one who bought the boat" % DRINKS, "right": "%d marks" % DRINKS, "live": game.profile.money >= DRINKS, "act": func() -> String:
			var wins := posmod(hash([game.profile.day, "bout"]), 2) == 0
			game.profile.spend(DRINKS)
			if wins:
				game.profile.earn(DRINKS * 2)
			_done(-1)
			return ("He wins, more or less. " if wins else "He slips on his own hat. ") + "%s looks at you for exactly as long as it takes to feel it." % _host_name()},
	])


func _meet_inspector() -> void:
	var knows := Pasts.knows(town.book, place)
	ask.put_to_her("The Harbour Office", Places.title(place), "'Eleven remarks,' says the man, 'and I have not been behind the counter.' He turns a page. %s looks at the ceiling as if it might help." % _host_name(), [
		{"words": "Tell him what this house used to be", "detail": "He looks like a man who reads plaques." if knows else "You would have to know it first.", "live": knows, "act": func() -> String:
			_done(5)
			return "He listens to all of it. Then he closes the book. 'In a listed house,' he says slowly, 'remarks have to be made in writing, to another office. It has been shut for years.' He tips his hat to the wall."},
		{"words": "Ask him which remark is the worst", "act": func() -> String:
			_done(2)
			return "He thinks. Nobody has ever asked. It is the third one, the shelf, no, the seventh. By the time he has decided it is his dinner hour. Nine remarks remain, and none of them is important."},
		{"words": "Something for the office's tea", "right": "%d marks" % TEA, "live": game.profile.money >= TEA, "act": func() -> String:
			game.profile.spend(TEA)
			_done(1)
			return "The money goes into the book as a twelfth remark, and the page goes into his pocket. 'I did not see that,' says %s. 'And I shall see it every spring from now on.'" % _host_name()},
	])


func _ask_child() -> void:
	var places: Array = CLUES.keys().filter(func(one: StringName) -> bool: return one != place)
	var from := posmod(hash([game.profile.day, "door"]), places.size())
	var shown: Array = []
	for i in places.size():
		shown.append(places[(from + i) % places.size()])
	shown.erase(_meant)
	shown = shown.slice(0, 3)
	shown.insert(posmod(hash([game.profile.day, "slot"]), 4), _meant)
	var text := "Two shoes, and above them a pair of eyes. 'I am not lost,' says the child. 'They are.'\n\n'%s'" % CLUES[_meant]
	if _wrong > 0:
		text = "'No! That is where the dog was,' says the child, and explains it again, louder.\n\n'%s'" % CLUES[_meant]
	var answers: Array = shown.map(func(one: StringName) -> Dictionary: return {"words": "'Then we go to %s.'" % Places.title(one), "act": _take_child.bind(one)})
	answers.append({"words": "'Sergeant Tamm knows everybody.'", "act": func() -> String:
		_done(1)
		return "Tamm gives the child his pencil to hold, which he has never done for anybody. Within ten minutes three people have come in to report a child, and all of them mean this one."})
	ask.put_to_her("Somebody small", Places.title(place), text, answers)


func _take_child(to: StringName) -> String:
	if to != _meant:
		_wrong += 1
		_ask_child()
		return ""
	town.warm(Town.HOSTS.find_key(to), 3)
	_done(3)
	return "You walk, and the child explains the town to you on the way. At %s somebody drops everything they are holding. The child looks up at you: 'See? They were lost.'" % Places.title(to)


func _hear_offer() -> void:
	ask.put_to_her("A very good coat", Places.title(place), "'A small thing,' says the gentleman, and lays a card on the table without a name on it. 'I should like to know in which weeks %s cannot pay the rent. A hundred and fifty marks, and we have never met.'" % _host_name(), [
		{"words": "Take the money and tell him something", "right": "+%d marks" % BRIBE, "act": func() -> String:
			game.profile.earn(BRIBE)
			_done(-6)
			return "You tell him very little, and it is enough. When you turn round, %s is polishing something that was clean already, and does not look up." % _host_name()},
		{"words": "Send him away", "act": func() -> String:
			_done(3)
			return "'We have met,' you say, loudly, 'and I shall know the coat.' It leaves faster than it came. %s says nothing at all, but there is tea." % _host_name()},
		{"words": "Take it, and tell him about a week that does not exist", "detail": "The money goes into the shop's till.", "act": func() -> String:
			_done(5)
			return "He writes down the fifth week of February. You put his money on the counter, all of it, and tell %s when to expect him. It is a long time since anybody has laughed like that in here." % _host_name()},
	])
