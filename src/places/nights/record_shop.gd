class_name RecordShop
extends TownPart
## Cinder Street Vinyl: records to buy, to listen to in the shop, and to find about the town, and a record player that
## stands in every home of hers at once, as the trunk does.

const POST := Vector3(-5.35, 1.0, 6.2)  # where the shop's own turntable stands
## Where the player stands in a home: x at a wall (+ is left of the door), z, and which way is into the room.
const STANDS := {&"flat": Vector2(-1.0, 2.55), &"cottage": Vector2(1.0, 4.2), &"safehouse": Vector2(-1.0, 2.1), &"landfall_home": Vector2(-1.0, 2.1)}

var screen := RecordScreen.new()

var _homes: Dictionary[StringName, float] = {}  # half the width of each room, for those without a player yet
var _sleeves: Dictionary[StringName, Node3D] = {}
var _music: AudioStreamPlayer3D
var _playing := &""
var _heard := -1


func _ready() -> void:
	screen.shop = self
	add_child(screen)


func fit(rooms: Dictionary) -> void:
	if rooms.has(&"vinyl"):
		town._spot(&"vinyl", [2.8, 5.55, 2.8, 7.4], town._served.bind(&"vinyl", "Talk to Joss Arkwell"), town._talk.bind(&"joss"), 1.1)
		town._spot(&"vinyl", [-4.35, POST.z, POST.x, POST.z], _post_words, _listen, 0.9)
		town._spot(&"vinyl", [-0.9, 3.9, -2.2, 3.9], town._always.bind("Flick through the bins"), _flick, 0.85)
		town._spot(&"vinyl", [4.35, 2.4, 5.5, 2.4], town._always.bind("Read the wall"), _read_wall, 0.85)
	for id in Records.hidden():
		var at: Array = Records.ALL[id].where
		if not rooms.has(at[0]):
			continue
		town._spot(at[0], at.slice(1), _sleeve_words.bind(id), _take.bind(id), 0.75)
		_sleeves[id] = _sleeve(id, rooms[at[0]].door)


func fit_home(home: StringName, half: float) -> void:
	_homes[home] = half


func is_busy() -> bool:
	return false


func _physics_process(_delta: float) -> void:
	if not _homes.is_empty() and has_player():
		for home in _homes:
			_set_up(home, _homes[home])
		_homes.clear()
	if town.book.count(&"records_found") != _heard:  # also after loading
		_heard = town.book.count(&"records_found")
		for id in _sleeves:
			_sleeves[id].visible = not Records.owns(town.book, id)
	if is_instance_valid(_music) and _music.global_position.distance_to(game.player.global_position) > 22.0:
		stop()


# ---- over the counter -------------------------------------------------------------------------------------------------

func has_player() -> bool:
	return town.book.count(&"record_player") > 0


func price(id: StringName) -> int:
	return roundi(town.dearer(&"vinyl", Records.ALL[id].price) * (0.9 if town.book.rank(&"joss") >= TownBook.FRIEND else 1.0))


func rows(who: StringName) -> Array:
	if who != &"joss":
		return []
	var out: Array = []
	var book := town.book
	if not has_player():
		out.append(Town._row("A record player", "Teal, with a lid. It stands in every home you have, and nobody has ever seen it move.", str(Records.PLAYER_PRICE), _buy_player, game.profile.money >= Records.PLAYER_PRICE))
	for id: StringName in Records.ALL:
		var one: Dictionary = Records.ALL[id]
		if one.has("price"):
			var owned := Records.owns(book, id)
			out.append(Town._row(one.title, "%s. %s" % [one.by, one.detail], "Yours" if owned else str(price(id)), _buy.bind(id), not owned and game.profile.money >= price(id)))
		elif one.has("kept") and book.rank(&"joss") >= TownBook.CLOSE and not Records.owns(book, id):
			out.append(Town._row("What is under the counter?", "A white sleeve, with nothing on it.", "", _hand_over.bind(id)))
	var missing := Records.missing(book)
	if not missing.is_empty():
		out.append(Town._row("Ask after the old pressings", "%d of %d are still about, somewhere in Port Maren." % [missing.size(), Records.hidden().size()], "", _ask))
	return out


func _buy_player() -> String:
	if has_player() or not game.profile.spend(Records.PLAYER_PRICE):
		return ""
	town.book.add(&"record_player")
	AudioDirector.play_ui(&"ui_spend")
	town._save()
	return "Keep it level, keep it dry, and in the evening. It is a different machine in the evening. You will sleep better, too."


func _buy(id: StringName) -> String:
	if Records.owns(town.book, id) or not game.profile.spend(price(id)):
		return ""
	Records.give(town.book, id)
	AudioDirector.play_ui(&"ui_spend")
	town.warm(&"joss", 1, &"record")
	town._save()
	return ["Good. Side one first. I know that is obvious. You would be surprised.", "I would have kept that one. I keep saying that, and look at the shelves.", "By the edges!"][town.book.add(&"records_bought") % 3]


func _hand_over(id: StringName) -> String:
	Records.give(town.book, id)
	AudioDirector.play_ui(&"ui_notify")
	town._save()
	return "Take it. I have listened to it four hundred times and I still turn round at the end to see who came in. Tell me if you find out."


## Joss speaks of one that is still missing, another each time, and marks the house.
func _ask() -> String:
	var missing := Records.missing(town.book)
	if missing.is_empty():
		return "You have them all. I am not jealous. I am looking out of the window."
	var id: StringName = missing[town.book.add(&"pressings_asked") % missing.size()]
	var place: StringName = Records.ALL[id].where[0]
	if game.places.has(place):
		game.interface.set_waypoint(game.places[place].origin)
	return Records.ALL[id].lead


# ---- in the shop -------------------------------------------------------------------------------------------------------

func _post_words() -> Array:
	if town.is_busy() or not town.is_open.call(&"vinyl"):
		return []
	return [&"interact", "Hear something" if _playing == &"" else "Hear something else"]


## Whatever Joss has put on next, of the five that are for sale.
func _listen() -> void:
	var all: Array = Records.ALL.keys().filter(func(id: StringName) -> bool: return Records.ALL[id].has("price"))
	var id: StringName = all[town.book.add(&"listened") % all.size()]
	var door: Transform3D = game.map.interiors[&"vinyl"].door
	play(id, door * (POST + Vector3.UP * 0.1), 16.0)
	Events.message.emit("%s, %s." % [Records.ALL[id].title, Records.ALL[id].by], 4.0)


func _flick() -> void:
	AudioDirector.play_ui(&"cloth")
	Events.message.emit(["Brass, brass, choir, brass. Somebody's whole youth, at three marks each.", "A record of ships' horns, recorded by a man who misses one of them.", "Speeches of the Harbour Trust, volumes one to nine. Never opened.", "'Learn to Whistle.' The booklet is gone. So is the whistling."][town.book.add(&"flicked") % 4], 4.5)


func _read_wall() -> void:
	Events.message.emit(["A card: 'If it skips, dance over it.'", "A photograph of the pressing works. Eleven people, one of them looking at the press.", "'WANTED: Marit's Waltz. Any condition. J. A.' The paper has gone yellow."][town.book.add(&"vinyl_wall") % 3], 4.5)


# ---- finding them -------------------------------------------------------------------------------------------------------

func _sleeve_words(id: StringName) -> Array:
	return [] if town.is_busy() or Records.owns(town.book, id) else [&"interact", "Pick up the record"]


func _take(id: StringName) -> void:
	if not await town.hold(0.9, &"Fixing_Kneeling") or Records.owns(town.book, id):
		return
	Records.give(town.book, id)
	town.book.add(&"records_found")
	var left := Records.missing(town.book).size()
	game.hud.announce(Records.ALL[id].title, Records.ALL[id].by, "%d of %d old pressings found" % [Records.hidden().size() - left, Records.hidden().size()])
	AudioDirector.play_ui(&"ui_notify")
	town.warm(&"joss", 2)
	town._save()


## A sleeve leaning against the wall it looks at, with a band and a ring on it.
func _sleeve(id: StringName, door: Transform3D) -> Node3D:
	var at: Array = Records.ALL[id].where
	var foot := door * Vector3(at[3], 0.0, at[4])
	var back := foot - door * Vector3(at[1], 0.0, at[2])
	back.y = 0.0
	var colour: Color = Records.ALL[id].colour
	var made := MeshBatch.new()
	made.box(Transform3D.IDENTITY, Vector3(-0.16, 0, -0.006), Vector3(0.16, 0.315, 0.006), MeshBatch.tint(colour, 11))
	made.box(Transform3D.IDENTITY, Vector3(-0.16, 0.245, 0.006), Vector3(0.16, 0.285, 0.008), MeshBatch.tint(Color(0.86, 0.80, 0.66), 11))
	made.column(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.125, 0.006)), 0.08, 0.08, 0.0, 0.003, 20, MeshBatch.tint(Color(0.05, 0.05, 0.055), 11), true)
	made.column(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.125, 0.009)), 0.028, 0.028, 0.0, 0.002, 14, MeshBatch.tint(colour.lightened(0.35), 11), true)
	var node := _shown(made, 14.0)
	add_child(node)
	var out := -back.normalized()
	node.global_transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)) * Basis(Vector3.RIGHT, -0.22), foot + out * 0.085)
	return node


static func _shown(batch: MeshBatch, until: float) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.6
	batch.add_to(mesh, paint)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.visibility_range_end = until
	Interiors.light_up(node)
	return node


# ---- at home -------------------------------------------------------------------------------------------------------------

func _set_up(home: StringName, half: float) -> void:
	var stand: Vector2 = STANDS[home]
	var door: Transform3D = game.map.interiors[home].door
	var wall := Vector3(stand.x * (half - 0.03), 0, stand.y)
	var teal := Color(0.16, 0.36, 0.36)
	var wood := Color(0.36, 0.22, 0.13)
	var made := MeshBatch.new()
	var put := func(low: Vector3, high: Vector3, colour: Color) -> void: made.box(Transform3D.IDENTITY, low, high, MeshBatch.tint(colour, 11))
	put.call(Vector3(-0.3, 0.12, 0.0), Vector3(0.3, 0.62, 0.4), wood)
	put.call(Vector3(-0.27, 0.15, 0.4), Vector3(0.27, 0.59, 0.402), wood.darkened(0.55))
	for i in 11:  # sleeves in the cupboard
		put.call(Vector3(-0.25 + i * 0.045, 0.16, 0.06), Vector3(-0.22 + i * 0.045, 0.47, 0.406), (Records.ALL.values()[i].colour as Color))
	for x: float in [-0.27, 0.23]:
		for z: float in [0.03, 0.33]:
			put.call(Vector3(x, 0, z), Vector3(x + 0.04, 0.12, z + 0.04), wood.darkened(0.3))
	put.call(Vector3(-0.24, 0.62, 0.05), Vector3(0.24, 0.76, 0.37), teal)
	put.call(Vector3(-0.24, 0.76, 0.03), Vector3(0.24, 1.08, 0.06), teal.lightened(0.05))
	made.column(Transform3D(Basis.IDENTITY, Vector3(-0.05, 0.76, 0.21)), 0.14, 0.14, 0.0, 0.012, 24, MeshBatch.tint(Color(0.04, 0.04, 0.045), 11), true)
	made.column(Transform3D(Basis.IDENTITY, Vector3(-0.05, 0.772, 0.21)), 0.045, 0.045, 0.0, 0.003, 16, MeshBatch.tint(Color(0.72, 0.36, 0.16), 11), true)
	put.call(Vector3(0.16, 0.775, 0.10), Vector3(0.175, 0.787, 0.30), Color(0.75, 0.75, 0.74))
	var node := _shown(made, 24.0)
	add_child(node)
	node.global_transform = door * Transform3D(Basis(Vector3.UP, -stand.x * PI * 0.5), wall)
	var body := StaticBody3D.new()
	body.name = "RecordPlayer"
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(0.6, 0.8, 0.4)
	shape.position = Vector3(0, 0.4, 0.2)
	body.add_child(shape)
	node.add_child(body)
	town._spot(home, [stand.x * (half - 0.95), stand.y, stand.x * half, stand.y], _player_words.bind(home), _use_player.bind(home), 0.8)


func _player_words(home: StringName) -> Array:
	if town.is_busy() or game.director.mission or Interiors.HOMES.has(home) and not town.life.homes.is_hers(home):
		return []
	if _playing != &"":
		return [&"interact", "Lift the needle"]
	return [&"interact", "Put on a record"] if not Records.hers(town.book).is_empty() else [&"", "Nothing to put on it yet"]


func _use_player(home: StringName) -> void:
	if _playing != &"":
		stop()
		AudioDirector.play_ui(&"cloth")
	elif Records.hers(town.book).size() == 1:
		put_on(home, Records.hers(town.book)[0])
	else:
		screen.choose(home)


func put_on(home: StringName, id: StringName) -> void:
	var stand: Vector2 = STANDS[home]
	var half: float = game.map.interiors[home].size.x * 0.5
	play(id, (game.map.interiors[home].door as Transform3D) * Vector3(stand.x * (half - 0.25), 0.9, stand.y), 20.0)
	if BookShop.is_evening(game.profile.hour):
		town.book.feel(&"music", 6.0)
	Events.message.emit("%s. %s" % [Records.ALL[id].title, Records.ALL[id].detail], 5.0)


## Hours that a night helps for longer.
func rest() -> float:
	return Records.LONGER if town.book.feels(&"music") else 0.0


# ---- sound ----------------------------------------------------------------------------------------------------------------

func playing() -> StringName:
	return _playing


func play(id: StringName, at: Vector3, reach: float) -> void:
	stop()
	_music = AudioDirector.play_record(id, self, reach)
	if _music == null:
		return
	_music.global_position = at
	_playing = id
	_music.finished.connect(stop)


func stop() -> void:
	_playing = &""
	if is_instance_valid(_music):
		_music.queue_free()
	_music = null
