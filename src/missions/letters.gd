class_name Letters
extends Node
## Twenty-four letter boxes the Harbour Trust shut thirty-one years ago, each with one letter still in it. Ines opens them
## with her wrench. After eight, sixteen and all of them somebody has something for her.

const NEAR := 170.0  # boxes stand ready within this distance
const FAR := 220.0
const REACH := 1.9
const REACH_AFLOAT := 6.5  # from the helm of a boat, or swimming
const SMELL := 70.0  # metres at which a box still full shows on the small chart
const GIFTS: Array[int] = [8, 16, 24]
const MONEY := 2000
const COAT := &"round"
const LAUNCH := {"type": &"gannet", "paint": Color(0.05, 0.22, 0.21, 0.1), "health": 1.0, "name": "July"}

signal opened(index: int)

var game: Game
var boxes: Dictionary[int, LetterBox] = {}  # those that stand now

var _wait := 0.0
var _here := -1
var _told_to_wait := false


static func spot(index: int) -> Vector2:
	return LettersText.ALL[index].at


static func is_afloat(index: int) -> bool:
	return LettersText.ALL[index].get("afloat", false)


func count() -> int:
	return game.profile.letters.size()


## The box she can open now, or -1.
func offered() -> int:
	return _here if not game.player.health.dead and (game.player.car == null or is_afloat(_here) and game.player.car is Boat and game.player.car.speed < 4.0) else -1


func open(index: int) -> void:
	if index < 0 or game.profile.letters.has(index):
		return
	game.profile.letters.append(index)
	_here = -1
	if boxes.has(index):
		boxes[index].open()
	AudioDirector.play_at(&"door_metal", _place(index).origin + Vector3.UP)
	opened.emit(index)


## Boxes near her that she has not opened, for the small chart.
func near() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in boxes:
		if not game.profile.letters.has(i) and boxes[i].global_position.distance_to(game.player.global_position) < SMELL:
			out.append(boxes[i].global_position)
	return out


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or game.map == null:
		return
	_wait = 0.2
	var here := game.player.global_position
	_here = -1
	for i in LettersText.ALL.size():
		var at := spot(i)
		var away := Vector2(here.x - at.x, here.z - at.y).length()
		var box: LetterBox = boxes.get(i)
		if box == null:
			if away < NEAR and (is_afloat(i) or game.dispatch.is_ready.call(Vector3(at.x, 0, at.y))):
				_stand(i)
		elif away > FAR:
			boxes.erase(i)
			box.queue_free()
		elif not game.profile.letters.has(i) and away < (REACH_AFLOAT if is_afloat(i) else REACH) and absf(box.global_position.y - here.y) < 2.5:
			_here = i
	_give()


func _stand(index: int) -> void:
	var box := LetterBox.new()
	box.number = index + 1
	box.afloat = is_afloat(index)
	box.empty = game.profile.letters.has(index)
	box.transform = _place(index)
	game.add_child(box)
	boxes[index] = box


## On the ground, with its door to the nearest road, or to the harbour when it floats.
func _place(index: int) -> Transform3D:
	var at := spot(index)
	var ground := 0.0 if is_afloat(index) else game.map.height(at.x, at.y)
	var origin := Vector3(at.x, ground, at.y)
	var toward := Vector3(WorldMap.BAY.x, 0, WorldMap.BAY.y)
	if not is_afloat(index):
		toward = Course.nearest_on_road(game.graph, origin).at
	toward.y = ground
	return Transform3D(Basis.looking_at(toward - origin, Vector3.UP), origin)


## Hands over what she has earned. A boat waits until there is a place for it at the yard.
func _give() -> void:
	var profile := game.profile
	if profile.letter_gifts >= GIFTS.size() or count() < GIFTS[profile.letter_gifts] or game.director.mission or not Screen.showing.is_empty() or game.heat.level > 0:
		return
	match profile.letter_gifts:
		0:
			profile.earn(MONEY)
			Events.message.emit("Teodor: You found Hesna's boxes? She left some money with me for whoever did. I had stopped counting on it.", 7.0)
			game.hud.announce("Eight letters", "Return postage", "%s marks" % UiStyle.grouped(MONEY))
		1:
			if not profile.wardrobe.has(COAT):
				profile.wardrobe.append(COAT)
			Events.message.emit("Teodor: There is a coat here that was hers. The postwoman's. It has walked further than the ferry has sailed.", 7.0)
			game.hud.announce("Sixteen letters", "Hesna's coat", "Hanging at Mira Voss Clothing")
		2:
			if profile.boats.size() >= BoatShop.ROOM:
				if not _told_to_wait:
					_told_to_wait = true
					Events.message.emit("Teodor: There is something of yours under the tarpaulin. Make room at the jetty and I will put her in the water.", 7.0)
				return
			var kept := LAUNCH.duplicate()
			profile.boats.append(kept)
			game.moorings.bring_round(kept)
			Events.message.emit("Teodor: I started her the winter you were on the way. I still have the sheer wrong. Your mother would tell you so.", 8.0)
			game.hud.announce("All the letters", "The July", "Your boat, at the boatyard's jetty")
	profile.letter_gifts += 1
	game.interface.save_game()
