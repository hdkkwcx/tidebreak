class_name Helipads
extends Node3D
## Ines's own pads. Whatever flies and comes to rest on one of them with nobody after her is hers for good: it is written into
## `Profile.hangar`, stands there after loading, and even a wreck can be had back for money.
##
## Beside the pad on Long Acre there is a hangar to buy, `AcreHangar`, with room for three. It counts as one more pad here, whose surface is
## the whole old runway; the machine whose entry has `outside` set stands before its doors.
##
## A machine of hers carries its entry in `Profile.hangar` as its `berth` meta. Left far behind, it is fetched back to its pad.

const YARD := &"yard_pad"
const ACRE := &"acre_pad"
const HANGAR := &"acre_hangar"
## What each costs. The first came with the boatyard.
const PRICES: Dictionary[StringName, int] = {YARD: 0, ACRE: 15000, HANGAR: 40000}
const HALF := 8.0  # half a pad's width
const TOP := 0.12  # its surface over the ground beside it
const POST := Vector3(6.9, 0.0, 6.9)  # the box one deals at, in the pad's corner towards the way in
const REACH := 2.0  # from the post
const NEAR := 330.0  # hers stand ready within this distance
const POPS := 170.0  # past this one can appear in plain view without being noticed
const LEFT_BEHIND := 380.0
const SETTLED := 1.2  # seconds at rest before it counts as landed
const MENDING := 0.03  # share of the price for mending everything
const REBUILDING := 0.05

signal kept(entry: Dictionary)

var game: Game
var hangar: AcreHangar  ## Null without the second island.

var _frames: Dictionary[StringName, Transform3D] = {}  # of the pads whose island is there: the middle of the surface, z towards the way in
var _wait := 0.0
var _still := 0.0
var _told := false  # why the one she sits in is not kept, once per landing


## The yard's pad stands on piles off the quay beside the jetty.
static func yard_frame() -> Transform3D:
	var foot := WorldMap.polar(WorldMap.BAY_RADIUS, -64.5)
	var out := (WorldMap.BAY - foot).normalized()
	var at := foot + out * 19.0
	return Transform3D(Basis(Vector3(-out.y, 0, out.x), Vector3.UP, Vector3(-out.x, 0, -out.y)), Vector3(at.x, WorldMap.QUAY_HEIGHT + 0.12, at.y))


## On Long Acre it lies in the grass beyond the old runway.
static func acre_frame(airstrip: Transform3D) -> Transform3D:
	return airstrip * Transform3D(Basis(Vector3.UP, PI), Vector3(20.0, TOP, 62.5))


## Puts a pad into the world. `bed`: how far below its surface the ground or the sea bed lies.
func open(id: StringName, frame: Transform3D, materials: CityMaterials, bed: float) -> void:
	_frames[id] = frame
	game.places[id] = frame
	var solid := MeshBatch.new()
	var glow := MeshBatch.new()
	var boxes: Array[Array] = []
	var concrete := MeshBatch.tint(Color(0.46, 0.47, 0.46), 11)
	var white := MeshBatch.tint(Color(0.88, 0.88, 0.84), 11)
	var steel := MeshBatch.tint(Color(0.30, 0.34, 0.35), 11)
	var amber := MeshBatch.tint(Color(0.86, 0.58, 0.16), 11)
	var own := Transform3D.IDENTITY
	_block(solid, boxes, own, Vector3(-HALF, -0.5, -HALF), Vector3(HALF, 0, HALF), concrete)
	var pieces := 40
	for i in pieces:
		var turn := Transform3D(Basis(Vector3.UP, TAU * i / pieces), Vector3.ZERO)
		solid.box(turn, Vector3(-0.46, 0.0, 5.7), Vector3(0.46, 0.012, 6.1), white, 4)
	for side: float in [-1.0, 1.0]:  # an arrowhead that says which way is in, instead of a letter
		solid.box(Transform3D(Basis(Vector3.UP, side * 0.62), Vector3(side * 1.0, 0, 0.6)), Vector3(-0.28, 0.0, -2.2), Vector3(0.28, 0.014, 2.2), amber, 4)
	for i in 4:
		for side: float in [-1.0, 1.0]:
			var edge := Transform3D(Basis(Vector3.UP, PI * 0.5 * i), Vector3.ZERO)
			solid.box(edge, Vector3(side * 4.0 - 3.6, 0.0, HALF - 0.32), Vector3(side * 4.0 + 3.6, 0.012, HALF - 0.12), amber, 4)
			var from := glow.points.size()
			glow.box(edge, Vector3(side * 5.2 - 0.09, 0.0, HALF - 0.1), Vector3(side * 5.2 + 0.09, 0.1, HALF + 0.08), Color(0.35, 1.0, 0.62))
			for k in range(from, glow.points.size()):
				glow.uvs[k] = Vector2(0.35, 5.0)
	_block(solid, boxes, own, POST + Vector3(-0.3, 0, -0.18), POST + Vector3(0.3, 1.15, 0.18), steel)
	var lit := glow.points.size()
	glow.box(own, POST + Vector3(-0.2, 0.86, -0.2), POST + Vector3(0.2, 1.05, -0.17), Color(0.5, 0.95, 0.85))
	for k in range(lit, glow.points.size()):
		glow.uvs[k] = Vector2(0.5, 2.0)
	if bed > 2.0:  # over the water: piles, a gangway to the quay and a rail beside it
		for x: float in [-6.5, 0.0, 6.5]:
			for z: float in [-6.5, 0.0, 6.5]:
				solid.column(Transform3D(Basis.IDENTITY, Vector3(x, 0, z)), 0.32, 0.32, -bed - 1.5, -0.5, 8, steel, false)
				boxes.append([Transform3D(Basis.IDENTITY, Vector3(x, -bed * 0.5, z)), Vector3(0.6, bed, 0.6)])
		_block(solid, boxes, own, Vector3(-1.5, -0.3, HALF), Vector3(1.5, 0, 19.6), concrete)
		for side: float in [-1.0, 1.0]:
			for y: float in [0.55, 1.05]:
				solid.rod(Vector3(side * 1.42, y, HALF + 0.2), Vector3(side * 1.42, y, 18.6), 0.03, steel, 5)
			for i in 6:
				var z := lerpf(HALF + 0.2, 18.6, i / 5.0)
				solid.rod(Vector3(side * 1.42, 0, z), Vector3(side * 1.42, 1.05, z), 0.03, steel, 5)
			boxes.append([Transform3D(Basis.IDENTITY, Vector3(side * 1.46, 0.55, 13.4)), Vector3(0.08, 1.1, 10.4)])
	var mesh := ArrayMesh.new()
	solid.add_to(mesh, materials.building)
	glow.add_to(mesh, materials.glow)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.visibility_range_end = 900.0
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta(&"underfoot", &"stone")
	for box: Array in boxes:
		var shape := BoxShape3D.new()
		shape.size = box[1]
		City._shape(body, shape, box[0])
	for part: Node3D in [node, body]:
		part.transform = frame
		add_child(part)


## The hangar, which CountrySites has drawn as far as it does not move.
func open_hangar(airstrip: Transform3D, materials: CityMaterials) -> void:
	hangar = AcreHangar.new(self, airstrip, materials)
	add_child(hangar)
	_frames[HANGAR] = AcreHangar.frame(airstrip)
	game.places[HANGAR] = airstrip * Transform3D(Basis.IDENTITY, Vector3(88.0, 0.05, 28.0))


static func _block(solid: MeshBatch, boxes: Array[Array], xf: Transform3D, low: Vector3, high: Vector3, colour: Color) -> void:
	solid.box(xf, low, high, colour, 63, 3.0)
	boxes.append([xf * Transform3D(Basis.IDENTITY, (low + high) * 0.5), high - low])


# --- Whose is what --------------------------------------------------------------------------------------------------

func is_hers(pad: StringName) -> bool:
	return PRICES[pad] == 0 or pad in game.profile.pads


## The open pad a place lies on, or an empty name.
func pad_at(at: Vector3) -> StringName:
	for id in _frames:
		if id == HANGAR:
			continue
		var local := _frames[id].affine_inverse() * at
		if absf(local.x) < HALF and absf(local.z) < HALF and local.y > -1.0 and local.y < 5.0:
			return id
	return HANGAR if hangar and hangar.holds(at) else &""


## What belongs on a pad, as the profile has it, or an empty entry. Of those in the hangar it is the one outside.
func entry_on(pad: StringName) -> Dictionary:
	if pad == HANGAR and hangar:
		return hangar.outside()
	for entry in game.profile.hangar:
		if entry.pad == pad:
			return entry
	return {}


static func entry_of(car: Car) -> Dictionary:
	return car.get_meta(&"berth", {}) if is_instance_valid(car) else {}


## True for one of hers, which nobody would call theft.
func claim(car: Car) -> bool:
	return not entry_of(car).is_empty()


## The machine in the world for an entry, or null.
func craft_of(entry: Dictionary) -> Aircraft:
	if entry.is_empty():
		return null
	for node in get_tree().get_nodes_in_group("aircraft"):
		if node.has_meta(&"berth") and is_same(node.get_meta(&"berth"), entry) and not node.is_queued_for_deletion():
			return node
	return null


static func describe(craft: Aircraft) -> Dictionary:
	return {"type": craft.spec.id, "paint": craft.paint, "health": craft.health / craft.spec.health, "fittings": craft.fittings.duplicate()}.merged({"rounds": craft.arms.rounds, "rockets": craft.arms.rockets} if craft.arms else {})


## Why a machine that stands on a pad of hers is not hers yet, or "" if it can be.
func refusal(craft: Aircraft, pad: StringName) -> String:
	if game.heat.level > 0:
		return "Not with the constables behind you. Lose them, and it is yours."
	if game.director.mission and game.interface._is_job_car(craft):
		return "It belongs to the job. Finish that first."
	if craft.flight().rotor_radius > AcreHangar.WIDEST:
		return "The %s is too large for any place of yours." % craft.spec.display_name
	if pad != HANGAR and craft is Aeroplane:
		return "A plane cannot get away from a pad again. The old runway on Long Acre has a hangar."
	if pad == HANGAR:
		return "The hangar is full. Three is all it takes." if hangar.is_full() else ""
	var there := entry_on(pad)
	if not there.is_empty():
		return "This pad is kept for your %s." % CarSpec.named(there.type).display_name
	return ""


## Makes a machine hers.
func keep(craft: Aircraft, pad: StringName) -> void:
	var entry := describe(craft)
	entry.pad = pad
	if pad == HANGAR:  # in with the others by the time she comes back, unless there are none
		entry.outside = hangar.outside().is_empty()
	game.profile.hangar.append(entry)
	craft.set_meta(&"berth", entry)
	game.hud.note(Places.title(pad), "The %s is yours now. It will be here." % craft.spec.display_name)
	AudioDirector.play_ui(&"ui_notify")
	kept.emit(entry)
	game.interface.save_game()


## Leaves a new machine on a pad of hers, for trying things out.
func keep_new(type: StringName, livery := Livery.PLAIN) -> void:
	for pad in PRICES:
		if pad != HANGAR and type in AircraftSpec.WINGED:
			continue
		if game.profile.hangar.filter(func(entry: Dictionary) -> bool: return entry.pad == pad).size() < (AcreHangar.ROOM if pad == HANGAR else 1):
			if not is_hers(pad):
				game.profile.pads.append(pad)
			var entry := {"type": type, "health": 0.8, "pad": pad}
			if pad == HANGAR:
				entry.outside = entry_on(pad).is_empty()
			Livery.note(entry, livery)
			game.profile.hangar.append(entry)
			return


## Writes down the state of hers. Called before each save.
func note_all() -> void:
	for entry in game.profile.hangar:
		var craft := craft_of(entry)
		if craft:
			entry.merge(describe(craft), true)
			if craft.wrecked:
				entry.health = 0.0


## Puts one of hers on its pad as it was written down.
func bring(entry: Dictionary) -> Aircraft:
	var craft := Car.create(entry.type) as Aircraft
	craft.transform = _frames[entry.pad] * Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0))
	game.add_child(craft)
	craft.fit(entry)
	craft.health = maxf(entry.health, 0.1) * craft.spec.health
	craft.set_meta(&"berth", entry)
	return craft


## Takes one of hers out of the world, wherever it is, and writes down its state.
func put_away(entry: Dictionary) -> void:
	var craft := craft_of(entry)
	if craft == null:
		return
	entry.merge(describe(craft), true)
	craft.remove_meta(&"berth")
	if craft.get_parent():
		craft.get_parent().remove_child(craft)
	craft.queue_free()


## Gives one of hers another place.
func move(entry: Dictionary, pad: StringName) -> void:
	entry.pad = pad
	if pad == HANGAR:
		entry.outside = hangar.outside().is_empty()
	else:
		entry.erase("outside")


## One of hers that stands on a pad where it does not belong, or null.
func visitor_on(pad: StringName) -> Aircraft:
	for node in get_tree().get_nodes_in_group("aircraft"):
		var craft := node as Aircraft
		if claim(craft) and not craft.wrecked and craft.driver == null and entry_of(craft).pad != pad and (pad == HANGAR or not craft is Aeroplane) and pad_at(craft.global_position) == pad:
			return craft
	return null


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.4
	_watch_landing(0.4)
	for entry in game.profile.hangar:
		_tend(entry)


## Counts how long the machine she came in, or has just left, rests on a pad of hers.
func _watch_landing(passed: float) -> void:
	var craft := game.player.car as Aircraft
	if craft == null:
		for node in get_tree().get_nodes_in_group("aircraft"):
			if pad_at(node.global_position) == HANGAR and not node.flown:
				continue
			if (node as Aircraft).driver == null and (node as Node3D).global_position.distance_to(game.player.global_position) < 40.0 and not claim(node) and pad_at(node.global_position) != &"":
				craft = node
				break
	var pad := pad_at(craft.global_position) if craft and not craft.wrecked and craft.grounded_wheels > 0 and craft.linear_velocity.length() < 0.6 else &""
	if pad == &"" or claim(craft) or pad == HANGAR and not craft.flown:  # the club's own machine stands there too
		_still = 0.0
		_told = false
		return
	_still += passed
	if _still < SETTLED:
		return
	var why := refusal(craft, pad) if is_hers(pad) else ("The hangar here is for sale. The box beside its doors takes %s marks." if pad == HANGAR else "This pad is for rent. The box in the corner takes %s marks.") % UiStyle.grouped(PRICES[pad])
	if why == "":
		keep(craft, pad)
	elif not _told:
		_told = true
		Events.message.emit(why, 4.5)


func _tend(entry: Dictionary) -> void:
	if not _frames.has(entry.pad):
		return
	var home := _frames[entry.pad].origin
	var craft := craft_of(entry)
	var away := home.distance_to(Aircraft.below(game.player))
	if entry.pad == HANGAR and not entry.get("outside", false) and craft == null:
		return  # inside, see AcreHangar
	if craft == null:
		if entry.health > 0.0 and away < NEAR and _is_free(home) and (away > POPS or Engine.get_process_frames() < 60 or not game.population._in_view(home)):
			bring(entry)
	elif craft.wrecked:
		entry.health = 0.0
		craft.remove_meta(&"berth")
		game.hud.note(Places.title(entry.pad), "Your %s is a wreck. It can be rebuilt at its pad." % craft.spec.display_name)
	elif craft.driver == null:
		var gone := craft.global_position.distance_to(game.player.global_position)
		if gone > LEFT_BEHIND and not game.population._in_view(craft.global_position):
			entry.merge(describe(craft), true)
			craft.queue_free()


func _is_free(at: Vector3) -> bool:
	for node in get_tree().get_nodes_in_group("vehicles"):
		if (node as Node3D).global_position.distance_to(at) < HALF and not node.is_queued_for_deletion():
			return false
	return game.player.global_position.distance_to(at) > 6.0


# --- What Counters asks ------------------------------------------------------------------------------------------------

func _pad_dealt_at(who: Vector3) -> StringName:
	if hangar and (hangar.transform * AcreHangar.POST).distance_to(who) < REACH:
		return HANGAR
	for id in _frames:
		if id != HANGAR and (_frames[id] * POST).distance_to(who) < REACH:
			return id
	return &""


func is_near(who: Vector3) -> bool:
	return _pad_dealt_at(who) != &""


## What mending or rebuilding an entry costs, 0 if it is sound.
func price_of_repair(entry: Dictionary) -> int:
	if entry.is_empty():
		return 0
	var craft := craft_of(entry)
	var health: float = clampf(craft.health / craft.spec.health, 0.0, 1.0) if craft else entry.health
	var full := float(CarSpec.named(entry.type).price)
	if health <= 0.0:
		return int(full * REBUILDING)
	return maxi(int(snappedf((1.0 - health) * full * MENDING, 10.0)), 50) if health < 0.985 else 0


func prompt() -> Array:
	var pad := _pad_dealt_at(game.player.global_position)
	if pad == &"":
		return []
	if not is_hers(pad):
		return _priced("Take this hangar for good, %s marks" if pad == HANGAR else "Take this pad for good, %s marks", PRICES[pad])
	if pad == HANGAR:
		return [&"", "Not with the constables behind you"] if game.heat.level > 0 else [&"interact", "Your hangar"]
	var entry := entry_on(pad)
	if entry.is_empty() and visitor_on(pad):
		return [&"interact", "Keep your %s here from now on" % visitor_on(pad).spec.display_name]
	if entry.is_empty():
		return [&"", "Your pad. What you land here is yours"]
	var name := CarSpec.named(entry.type).display_name
	var price := price_of_repair(entry)
	if price == 0:
		return [&"", "Not with the constables behind you"] if game.heat.level > 0 else [&"interact", "Paint your %s" % name]
	if entry.health <= 0.0:
		return _priced("Have the " + name + " rebuilt, %s marks", price)
	var craft := craft_of(entry)
	if craft and pad_at(craft.global_position) != pad:
		return [&"", "Your %s is not here" % name]
	return _priced("Have the " + name + " mended, %s marks", price)


func _priced(words: String, price: int) -> Array:
	return [&"interact" if game.profile.money >= price else &"", words % UiStyle.grouped(price)]


## Mended or rebuilt: a new body in the old one's place has no dents and no holes in its glass.
func renew(entry: Dictionary) -> void:
	put_away(entry)
	if entry.health <= 0.0:  # what was in the pods went up with it
		entry.erase("rounds")
		entry.erase("rockets")
	entry.health = 1.0
	if entry.pad != HANGAR or entry.get("outside", false):
		bring(entry)


func shop_for(entry: Dictionary, at := &"") -> AircraftShop:
	var shop := AircraftShop.new()
	shop.at = at if at != &"" else StringName(entry.pad)
	shop.profile = game.profile
	shop.player = game.player
	shop.pads = self
	shop.kept = entry
	note_all()
	return shop


func use() -> void:
	var pad := _pad_dealt_at(game.player.global_position)
	if pad == &"" or prompt()[0] == &"":
		return
	if not is_hers(pad):
		if game.profile.spend(PRICES[pad]):
			game.profile.pads.append(pad)
			game.hud.note(Places.title(pad), "The hangar is yours" if pad == HANGAR else "The pad is yours")
	elif pad == HANGAR:
		AudioDirector.play_ui(&"ui_open")
		var first := hangar.outside()
		if first.is_empty() and not hangar.entries().is_empty():
			first = hangar.entries()[0]
		game.interface.shop_screen.show_shop(shop_for(first, HANGAR))
		return
	else:
		var entry := entry_on(pad)
		if entry.is_empty():
			move(entry_of(visitor_on(pad)), pad)
			AudioDirector.play_ui(&"ui_confirm")
			game.interface.save_game()
			return
		if price_of_repair(entry) == 0:
			AudioDirector.play_ui(&"ui_open")
			game.interface.shop_screen.show_shop(shop_for(entry), &"paint")
			return
		if not game.profile.spend(price_of_repair(entry)):
			return
		renew(entry)
	AudioDirector.play_ui(&"ui_spend")
	game.interface.save_game()
