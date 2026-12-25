class_name Masts
extends Node
## The twelve masts of Skelmar Long Wave. Each switch she throws lights a lamp at the top of its mast and puts one more
## programme on the air. They exist from the moment the second island does.

signal lit(index: int)

const BOX_NEAR := 130.0  # the box at the top is there within this distance
const REACH := 1.25
const FOUND := 70.0  # from the foot: after this a mast is on her chart
const SMELL := 260.0  # and within this on the small one
const PAY := 150
const GIFTS: Array[int] = [4, 8, 12]
const MONEY := {4: 500, 8: 1000, 12: 3000}
const CLOTHES := &"rigger"
const STATION := &"long_wave"

var game: Game
var all: Array[MastSites.Mast] = []
var boxes: Dictionary[int, MastBox] = {}
var lamps: Array[MastLamp] = []

var _wait := 0.0
var _here := -1


func _ready() -> void:
	refresh()


func count() -> int:
	return game.profile.masts.size()


func is_lit(index: int) -> bool:
	return game.profile.masts.has(index)


## The second island is there.
func open_up(masts: Array[MastSites.Mast]) -> void:
	all = masts
	for mast in all:
		Ladder.all.append_array(mast.ladders)
		var lamp := MastLamp.new()
		lamp.index = mast.index
		lamp.position = mast.tip
		add_child(lamp)
		lamps.append(lamp)
	refresh()


## After a profile was loaded: the lamps and the station as it left them.
func refresh() -> void:
	if game == null:  # the island can be there before the game has begun
		return
	AudioDirector.set_masts(game.profile.masts)
	for lamp in lamps:
		lamp.lit = is_lit(lamp.index)
	for index: int in boxes:
		boxes[index].queue_free()
	boxes.clear()


func _exit_tree() -> void:
	for mast in all:
		for ladder in mast.ladders:
			Ladder.all.erase(ladder)
	AudioDirector.set_masts([])


## The switch she can throw now, or -1.
func offered() -> int:
	return _here if game.player.car == null and game.player.ladder == null and not game.player.health.dead else -1


func switch_on(index: int) -> void:
	if index < 0 or is_lit(index) or index >= all.size():
		return
	var profile := game.profile
	profile.masts.append(index)
	if not profile.masts_found.has(index):
		profile.masts_found.append(index)
	_here = -1
	lamps[index].lit = true
	AudioDirector.set_masts(profile.masts)
	AudioDirector.cue_programme(index)
	AudioDirector.play_at(&"door_metal", all[index].box.origin + Vector3.UP * 1.3, -4.0, 1.4)
	if boxes.has(index):
		boxes[index].throw_switch()
	profile.earn(PAY)
	var programme := AudioDirector.programme_of(index)
	game.hud.announce("Mast %d of %d is on the air" % [count(), all.size()], programme.get("title", ""), programme.get("by", ""))
	if count() == 1:
		Events.message.emit(MastsText.FIRST, 8.0)
	lit.emit(index)
	game.interface.save_game()


## Masts near her that still are silent, for the small chart, and those that work.
func near(working: bool) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for mast in all:
		if is_lit(mast.index) == working and _flat(mast.front.origin, game.player.global_position) < SMELL:
			out.append(mast.front.origin)
	return out


## Those she has been to: [index, place].
func found() -> Array[Array]:
	var out: Array[Array] = []
	for mast in all:
		if is_lit(mast.index) or game.profile.masts_found.has(mast.index):
			out.append([mast.index, mast.front.origin])
	return out


static func title(index: int) -> String:
	return "Mast %d, %s" % [index + 1, MastSites.TABLE[index].name]


## The silent mast closest to her, or -1.
func next() -> int:
	var best := -1
	var least := INF
	for mast in all:
		var away := _flat(mast.front.origin, game.player.global_position)
		if not is_lit(mast.index) and away < least:
			least = away
			best = mast.index
	return best


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or all.is_empty():
		return
	_wait = 0.2
	var here := game.player.global_position
	_here = -1
	for mast in all:
		var away := here.distance_to(mast.box.origin)
		if away < BOX_NEAR and not boxes.has(mast.index):
			var box := MastBox.new()
			box.index = mast.index
			box.on = is_lit(mast.index)
			box.transform = mast.box
			add_child(box)
			boxes[mast.index] = box
		elif away > BOX_NEAR + 40.0 and boxes.has(mast.index):
			boxes[mast.index].queue_free()
			boxes.erase(mast.index)
		if not is_lit(mast.index):
			if (mast.box * Vector3(0, 0, -0.8)).distance_to(here) < REACH:
				_here = mast.index
			if not game.profile.masts_found.has(mast.index) and _flat(mast.front.origin, here) < FOUND and here.y > mast.front.origin.y - 25.0:
				game.profile.masts_found.append(mast.index)
	_give()


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## What four, eight and all twelve bring her, once nothing else is going on.
func _give() -> void:
	var profile := game.profile
	if profile.mast_gifts >= GIFTS.size() or count() < GIFTS[profile.mast_gifts] or game.director.mission or not Screen.showing.is_empty() or game.heat.level > 0 or game.hud._card_left > 0.0:
		return
	var many := GIFTS[profile.mast_gifts]
	profile.mast_gifts += 1
	profile.earn(MONEY[many])
	Events.message.emit(MastsText.GIFTS[many], 8.0)
	match many:
		4: game.hud.announce("Four masts", "Mast red", "A new paint at the garage, and %s marks" % UiStyle.grouped(MONEY[many]))
		8:
			if not profile.wardrobe.has(CLOTHES):
				profile.wardrobe.append(CLOTHES)
			game.hud.announce("Eight masts", "The rigger's things", "Hanging at Mira Voss Clothing, and %s marks" % UiStyle.grouped(MONEY[many]))
		12: game.hud.announce("Skelmar Long Wave", "All Twelve", "One more programme, and %s marks" % UiStyle.grouped(MONEY[many]))
	game.interface.save_game()
