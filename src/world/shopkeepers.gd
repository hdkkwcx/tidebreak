class_name Shopkeepers
extends Node
## Someone behind each counter while Ines is near. They greet her, watch her, and run if things turn ugly.

const APPEAR := 75.0
const LEAVE := 105.0
const GREET := 5.0
const BEHIND_GLASS := 13.0  # metres from which the guests of the new rooms are drawn simply
const ACROSS_THE_ROOM := 8.0  # the same at Dovecote's and Greywater's, for whoever serves there too
const GREETINGS := {
	&"gun_shop": ["Keel Street Arms", "Hands where I can see them, wallet where I can reach it."],
	&"clothes_shop": ["Mira Voss", "Salt ruins everything. Lucky for me."],
	&"boatyard": ["Teodor", "Tea is on the stove. Boats are on the water. Prices are on my conscience."],
	&"hospital": ["Imre", "St. Elmo. Bleeding on the left, visiting on the right."],
	&"lighthouse": ["Agda", "Mind the lens. It is older than both of us and it has better manners."],
	&"bar": ["Halina", "Sit where you like. The stove side is warmer, the other side has the gossip."],
	&"garage": ["Coldwell", "If it still rolls, I can fix it. If it doesn't, I can fix it slower."],
	&"ferry_terminal": ["Corin Bray", "Tickets are the left window. Freight is me. So is the left window."],
}

## Those on Skelmar.
const OVER_THERE := {
	&"landfall_garage": ["Dray", "Salt from the sound, grit from the hills. Your car has had both. Bring it in."],
	&"skelmar_hospital": ["Sister Lunt", "Southside Infirmary. If you can stand, you can wait. If you can't, you go first."],
	&"law_courts": ["Clerk of the court", "Hats off, voices down. What is your business with the court?"],
	&"library": ["Osmund", "Whisper, please. The books are used to it."],
	&"market_hall": ["Bettine", "Coffee, or advice? The coffee is better."],
	&"bank": ["Ottoline Lowe", "Harrier & Lowe. There has been no Harrier since my grandfather's day. We keep him on the door."],
	&"fire_station": ["Watch officer", "Mind the yellow lines. When that bell goes, nobody brakes for visitors."],
	&"tarrow_terminal": ["Ticket clerk", "Tarrowmouth Terminal. One way, or both?"],
	&"tarrow_cafe": ["Wilma Thorne", "The Slack Water. Sit by the window. The sea costs nothing."],
	&"tarrow_control": ["Harbour guard", "Port Control. Take the lift, touch nothing that blinks."],
	&"tarrow_customs": ["Inspector Gudrun Hale", "House of Customs. Anything to declare? Think before you answer."],
	&"tarrow_bar": ["Selwyn Crake", "The Eighth Bell. Your watch is over. Sit."],
	&"tarrow_fish": ["Alba Finch", "Hot from the pan. If you want it cold, it is lying over there."],
}
## Those in rooms to spend an evening in. Townsfolk knows them better.
const EVENINGS := {
	&"noodles": ["Suvi", "Sit, sit. The first bell has rung already."],
	&"arcade": ["Pim", "Welcome to the Sundry. If it smokes, stop playing."],
	&"barber": ["Cass", "Next. That is you."],
	&"vesper": ["Odile Vesper", "Good day. The glass is clean. I should like it to stay so."],
	&"penrose": ["Aurel Penrose", "Come in, come in. Touch what you like. Everybody else has."],
	&"police_station": ["Sergeant Tamm", "Constabulary. Lost, stolen, or yourself?"],
	&"dovecote": ["Ansel Dovecote", "Every key on that wall is somebody's evening. Which one is yours?"],
	&"laundry": ["Wenna Sorrel", "Pockets first. You would not believe what goes round with the shirts."],
	&"cab_office": ["Rafe Tolliver", "Kestrel Cabs. Hold the line. No, not you, you can sit."],
	&"fire_house": ["Captain Coyle", "Hands off the brass, please. We have only just finished it."],
	&"car_dealer": ["Lotte Amsel", "Look as long as you like. They cannot drive off without you."],
	&"cinema": ["Nadia Ferrant", "Two minutes to the lamp. Coats on the left, regrets on the right."],
	&"vinyl": ["Joss Arkwell", "By the edges, please. Always by the edges."],
	&"books": ["Maud Ellery", "If you are looking for something, do not tell me. I would only find it."],
	&"basalt": ["Isaura Quent", "Good evening. Somebody has spoken for you. Try not to embarrass them."],
}
## How those behind a counter dress, unless they are shopkeepers.
const DRESS := {&"garage": &"dockworker", &"landfall_garage": &"dockworker", &"skelmar_hospital": &"nurse", &"law_courts": &"lawyer", &"library": &"office", &"ferry_terminal": &"dockworker", &"fire_station": &"firefighter", &"tarrow_terminal": &"office", &"tarrow_control": &"office", &"tarrow_customs": &"office"}

## Hours a place is served, from and to. The others never close.
const HOURS := {&"bar": Vector2(17.0, 5.0), &"law_courts": Vector2(8.0, 18.0), &"library": Vector2(9.0, 20.0), &"bank": Vector2(9.0, 16.5), &"market_hall": Vector2(6.0, 14.5), &"ferry_terminal": Vector2(6.0, 21.0),
	&"noodles": Vector2(11.0, 23.5), &"arcade": Vector2(12.0, 1.0), &"barber": Vector2(9.0, 21.0),
	&"vesper": Vector2(9.0, 19.0), &"penrose": Vector2(10.0, 21.5),
	&"dovecote": Vector2(9.0, 18.0), &"laundry": Vector2(7.0, 22.0), &"car_dealer": Vector2(9.0, 19.0),
	&"cinema": Vector2(13.0, 0.5), &"vinyl": Vector2(11.0, 20.0), &"books": Vector2(10.0, 19.0), &"basalt": Vector2(21.0, 4.0),
	&"tarrow_cafe": Vector2(6.0, 22.5), &"tarrow_customs": Vector2(7.0, 19.0), &"tarrow_bar": Vector2(15.0, 4.0), &"tarrow_fish": Vector2(4.5, 15.0)}
const FACES := {&"boatyard": &"teodor", &"hospital": &"imre", &"lighthouse": &"agda", &"bar": &"halina", &"noodles": &"suvi", &"arcade": &"pim", &"barber": &"cass",
	&"vesper": &"vesper", &"penrose": &"penrose", &"police_station": &"tamm", &"dovecote": &"ansel", &"laundry": &"wenna",
	&"cab_office": &"rafe", &"fire_house": &"coyle", &"car_dealer": &"lotte", &"cinema": &"nadia", &"vinyl": &"joss", &"books": &"maud", &"basalt": &"isaura", &"bank": &"lowe", &"market_hall": &"bettine"}
## People who are only there, in room space: [x, height, z, turn in degrees (0 looks out at the street), clip, role, seed].
const COMPANY := {
	&"hospital": [[5.3, 0.0, 2.5, 180.0, &"Sitting_Idle", &"civilian", 11], [-5.6, 0.0, 4.8, 180.0, &"Sitting_Talking", &"office", 23], [-6.2, 0.0, 4.8, 180.0, &"Sitting_Idle", &"civilian", 37],
		[5.0, 0.0, 10.4, 25.0, &"Idle_FoldArms", &"office", 41]],
	&"bar": [[1.2, 0.33, 6.45, 180.0, &"Sitting_Idle", &"dockworker", 5], [-5.6, 0.0, 1.24, 180.0, &"Sitting_Talking", &"dockworker", 8], [-5.3, 0.0, 2.76, 0.0, &"Sitting_Idle", &"civilian", 13],
		[4.9, 0.0, 3.25, 180.0, &"Sitting_Talking", &"office", 29], [-3.2, 0.0, 8.4, 215.0, &"Idle_Talking", &"gang", 31]],
	&"noodles": [[-0.6, 0.33, 5.85, 180.0, &"Sitting_Idle", &"dockworker", 6], [5.8, 0.33, 5.85, 180.0, &"Sitting_Idle", &"dockworker", 17], [-5.6, 0.0, 1.42, 180.0, &"Sitting_Talking", &"office", 26],
		[-5.3, 0.0, 5.48, 0.0, &"Sitting_Idle", &"civilian", 44], [3.2, 0.0, 2.86, 180.0, &"Sitting_Talking", &"dockworker", 52], [5.6, 0.33, 1.55, 0.0, &"Sitting_Idle", &"civilian", 63]],
	&"arcade": [[-9.35, 0.0, 6.0, 90.0, &"Idle_Rail", &"civilian", 12], [-9.35, 0.0, 10.4, 90.0, &"Idle_Rail", &"dockworker", 24], [9.35, 0.0, 6.0, 270.0, &"Idle_Rail", &"office", 35],
		[-4.0, 0.0, 4.4, 90.0, &"Idle_Rail", &"civilian", 47], [-3.2, 0.0, 5.3, 60.0, &"Idle_FoldArms", &"civilian", 58], [6.2, 0.0, 6.0, 0.0, &"Idle_Rail", &"dockworker", 66]],
	&"barber": [[3.6, 0.06, 3.95, 270.0, &"Sitting_Idle", &"office", 19], [-4.95, 0.0, 4.4, 270.0, &"Sitting_Idle", &"civilian", 38]],
	&"vesper": [[-4.7, 0.0, 4.4, 180.0, &"Idle_FoldArms", &"office", 73], [3.0, 0.0, 5.95, 200.0, &"Idle_Talking", &"office", 81]],
	&"penrose": [[4.2, 0.0, 6.2, 265.0, &"Idle_FoldArms", &"civilian", 92], [-2.2, 0.0, 2.8, 90.0, &"Idle_Rail", &"office", 95]],
	&"police_station": [[-5.9, 0.0, 2.14, 180.0, &"Sitting_Idle", &"civilian", 102], [4.7, 0.0, 4.14, 180.0, &"Sitting_Talking", &"dockworker", 107], [5.6, 0.0, 4.14, 180.0, &"Sitting_Idle", &"civilian", 111],
		[9.36, 0.06, 13.6, 270.0, &"Sitting_Idle", &"dockworker", 118]],
	&"fire_house": [[6.6, 0.0, 14.1, 0.0, &"Sitting_Talking", &"firefighter", 141], [9.4, 0.0, 14.1, 0.0, &"Sitting_Idle", &"firefighter", 147], [-9.4, 0.0, 6.6, 90.0, &"Idle_FoldArms", &"firefighter", 152]],
	&"dovecote": [[-4.2, 0.0, 3.8, 90.0, &"Idle_FoldArms", &"civilian", 121]],
	&"laundry": [[-4.2, 0.0, 5.75, 90.0, &"Idle_FoldArms", &"dockworker", 133]],
	&"basalt": [[1.15, 0.0, 8.9, 90.0, &"Sitting_Idle", &"civilian", 14], [0.0, 0.0, 10.05, 0.0, &"Sitting_Talking", &"lawyer", 9], [-1.15, 0.0, 8.9, 270.0, &"Sitting_Idle", &"civilian", 163],
		[5.9, 0.0, 12.1, 90.0, &"Sitting_Idle", &"office", 169]],
	&"cinema": [[-2.7, 0.0, 10.38, 180.0, &"Sitting_Idle", &"civilian", 181], [2.7, 0.0, 13.38, 180.0, &"Sitting_Idle", &"civilian", 186], [4.1, 0.0, 10.38, 180.0, &"Sitting_Idle", &"civilian", 189]],
	&"vinyl": [[-3.55, 0.0, 4.75, 270.0, &"Idle_Rail", &"civilian", 174], [-5.4, 0.0, 8.6, 270.0, &"Sitting_Idle", &"civilian", 177]],
	&"books": [[-3.3, 0.0, 3.55, 0.0, &"Idle_Rail", &"civilian", 141], [5.9, 0.0, 8.4, 200.0, &"Idle_FoldArms", &"office", 146]],
	&"car_dealer": [[10.15, 0.0, 6.1, 0.0, &"Sitting_Idle", &"office", 141], [-3.9, 0.0, 8.0, 285.0, &"Idle_FoldArms", &"dockworker", 146]],
	&"cab_office": [[7.5, 0.0, 3.62, 0.0, &"Sitting_Talking", &"dockworker", 141], [7.5, 0.0, 1.4, 180.0, &"Sitting_Idle", &"civilian", 146], [-5.0, 0.0, 3.4, 90.0, &"Idle_FoldArms", &"dockworker", 152]],
}

var game: Game
var greetings := GREETINGS.merged(OVER_THERE).merged(EVENINGS)
var map: WorldMap
var is_ready := func(_at: Vector3) -> bool: return true
var is_closed := func(_place: StringName) -> bool: return false  # for a reason of its own, such as a break-in

const NOT_IN := {&"boatyard": [&"ground_swell"], &"lighthouse": [&"lee_shore"], &"ferry_terminal": [&"shift_change", &"tidebreak"]}  # jobs during which nobody stands there

var keepers: Dictionary[StringName, Pedestrian] = {}
var company: Dictionary[StringName, Array] = {}  # place -> those who are only there

var _wait := 0.0
var _wireless: Node3D
var _greeted := {}
var _rng := RandomNumberGenerator.new()


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.25
	var here := game.player.global_position
	for place: StringName in greetings:
		if not map.interiors.has(place):
			continue
		var spot: Transform3D = map.interiors[place].clerk
		var away := spot.origin.distance_to(here)
		var keeper: Pedestrian = keepers.get(place) if is_instance_valid(keepers.get(place)) else null
		if keeper == null:
			if _is_shut(place):
				_leave(place)
				continue
			if away < APPEAR and away > 9.0 and is_ready.call(spot.origin) and game.heat.level == 0:
				_open(place, spot)
			continue
		if away > LEAVE or _is_shut(place) and (away > 20.0 or not HOURS.has(place)):
			keepers.erase(place)
			_greeted.erase(place)
			keeper.queue_free()
			_leave(place)
		elif keeper.mood != Pedestrian.Mood.DOWN and keeper.model:
			if keeper.global_position.distance_to(here) < 7.0:
				keeper.model.look_toward(here + Vector3.UP * 1.55)
				if away < GREET and not _greeted.has(place) and game.heat.level == 0:
					_greeted[place] = true
					Events.message.emit("%s: %s" % greetings[place], 3.5)
			else:
				keeper.model.stop_looking()


## Brings someone to a counter at once, although she stands close by.
func call_in(place: StringName) -> void:
	if greetings.has(place) and map.interiors.has(place) and not is_instance_valid(keepers.get(place)):
		_greeted[place] = true
		_open(place, map.interiors[place].clerk)


## True if someone is there to serve her.
func is_open(place: StringName) -> bool:
	if not greetings.has(place):
		return true  # her own rooms
	var keeper: Variant = keepers.get(place)
	return is_instance_valid(keeper) and keeper.mood != Pedestrian.Mood.DOWN and keeper.mood != Pedestrian.Mood.FLEE


## Out of hours. Unlike the story's reasons, this is what locks a door.
func is_shut(place: StringName) -> bool:
	return HOURS.has(place) and _is_shut(place)


## By the clock alone, whatever else may be the matter there.
static func keeps_open(place: StringName, hour: float) -> bool:
	var hours: Vector2 = HOURS.get(place, Vector2(0.0, 24.0))
	return hour >= hours.x and hour <= hours.y if hours.x < hours.y else hour >= hours.x or hour <= hours.y


## Hours a day for which it is open.
static func hours_open(place: StringName) -> float:
	var hours: Vector2 = HOURS.get(place, Vector2(0.0, 24.0))
	return hours.y - hours.x if hours.x < hours.y else hours.y + 24.0 - hours.x


## All those indoors, for what they might see.
func everyone() -> Array:
	var out: Array = keepers.values()
	for place in company:
		out.append_array(company[place])
	return out


func _open(place: StringName, spot: Transform3D) -> void:
	var keeper := Pedestrian.new()
	_rng.seed = hash(place)  # the same face every day
	keeper.rng.seed = _rng.randi()
	keeper.model = Cast.create(FACES[place]) if FACES.has(place) else CharacterModel.create(CharacterModel.random_look(_rng, DRESS.get(place, &"shopkeeper")))
	if place in Interiors.THRIFTY:
		keeper.model.simple_from = ACROSS_THE_ROOM
	keeper.transform = spot.translated(Vector3.UP * 0.05)
	game.add_child(keeper)
	keepers[place] = keeper
	Interiors.light_up(keeper)
	_leave(place)
	if place == &"bar":  # the set stands behind the bar, and stays there when Halina runs
		_wireless = Node3D.new()
		_wireless.position = spot.origin + Vector3.UP * 1.4
		game.add_child(_wireless)
		AudioDirector.play_station(&"lamp_room", _wireless)
	var room: Transform3D = map.interiors[place].door
	for who: Array in COMPANY.get(place, []):
		var person := Pedestrian.new()
		_rng.seed = who[6]
		person.rng.seed = who[6]
		person.pose = who[4]
		person.model = CharacterModel.create(CharacterModel.random_look(_rng, who[5]))
		if Interiors.spec_of(place).has("shadow_reach"):
			person.model.simple_from = ACROSS_THE_ROOM if place in Interiors.THRIFTY else BEHIND_GLASS
		person.transform = room * Transform3D(Basis(Vector3.UP, deg_to_rad(who[3])), Vector3(who[0], who[1], who[2]))
		game.add_child(person)
		company.get_or_add(place, []).append(person)
		Interiors.light_up(person)


func _leave(place: StringName) -> void:
	for person: Variant in company.get(place, []):
		if is_instance_valid(person):
			person.queue_free()
	company.erase(place)
	if place == &"bar" and is_instance_valid(_wireless):
		_wireless.queue_free()


## Out of hours, or busy elsewhere because the story says so.
func _is_shut(place: StringName) -> bool:
	if game.director.mission and game.director.mission.id in NOT_IN.get(place, []):
		return true
	if is_closed.call(place):
		return true
	return not keeps_open(place, game.profile.hour)
